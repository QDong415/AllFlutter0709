import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:all_flutter0709/core/cloud_storage/cloud_storage_service.dart';
import 'package:all_flutter0709/core/cloud_storage/cloud_storage_upload_result.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/core/media/live_photo_export.dart';
import 'package:all_flutter0709/core/media/video_upload_prepare.dart';
import 'package:all_flutter0709/core/qiniu/qiniu_upload_service.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_submit_media_model.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/coin_photo_blur.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:qiniu_flutter_sdk/qiniu_flutter_sdk.dart';
import 'package:video_player/video_player.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 发布动态全局控制器。
final topicPublishControllerProvider = Provider<TopicPublishController>((ref) {
  final controller = TopicPublishController(
    cloudStorageService: ref.watch(cloudStorageServiceProvider),
    topicRepository: const TopicRepository(),
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// 发布流程阶段。
enum TopicPublishPhase { idle, uploading, failed }

/// 对齐 Android `HomeManager`：提交页立刻关闭，列表顶栏展示上传 / 失败重试。
class TopicPublishController extends ChangeNotifier {
  TopicPublishController({
    required CloudStorageService cloudStorageService,
    required TopicRepository topicRepository,
  }) : _cloudStorageService = cloudStorageService,
       _topicRepository = topicRepository;

  /// 媒体全部传完后的进度上限；`/topic/submit` 成功才到 1。
  static const Duration _successHideDelay = Duration(milliseconds: 400);

  final CloudStorageService _cloudStorageService;
  final TopicRepository _topicRepository;
  final Random _random = Random();
  final _TopicUploadProgress _uploadProgress = _TopicUploadProgress();
  final List<PutController> _putControllerList = <PutController>[];
  final List<CancelToken> _s3CancelTokens = <CancelToken>[];

  TopicPublishPhase _phase = TopicPublishPhase.idle;
  double _progress = 0;
  String _statusText = '';
  File? _coverFile;
  bool _coverIsVideo = false;
  AssetEntity? _coverAsset;
  bool _shouldRefreshList = false;
  bool _cancelled = false;
  bool _disposed = false;
  bool _compressing = false;
  Map<String, dynamic>? _lastParamsMap;
  List<TopicSubmitMediaModel>? _lastMediaList;
  File? _audioFile;
  int _audioSeconds = 0;

  TopicPublishPhase get phase => _phase;

  /// 0~1，上传阶段最高 [_TopicUploadProgress.progressCap]。
  double get progress => _progress;

  String get statusText => _statusText;

  File? get coverFile => _coverFile;

  bool get coverIsVideo => _coverIsVideo;

  /// 上传条封面用的相册资源。
  AssetEntity? get coverAsset => _coverAsset;

  bool get isVisible => _phase != TopicPublishPhase.idle;

  bool get isBusy => _phase == TopicPublishPhase.uploading;

  /// 正在把视频压成 720p。这段进度条走不确定动画，不写入 [progress]。
  bool get isCompressing => _compressing;

  bool get isFailed => _phase == TopicPublishPhase.failed;

  bool get canRetry => isFailed;

  bool get shouldRefreshList => _shouldRefreshList;

  /// 开始发布；调用方应随即关闭提交页。
  Future<void> publish({
    required String content,
    required String atUserIds,
    required List<TopicSubmitMediaModel> mediaList,
    File? audioFile,
    int audioSeconds = 0,
    bool? showCoinBuyer,
  }) async {
    _audioFile = audioFile;
    _audioSeconds = audioSeconds;
    late final List<TopicSubmitMediaModel> persistedList;
    try {
      persistedList = _persistMediaSync(mediaList);
    } catch (error) {
      _phase = TopicPublishPhase.failed;
      _statusText = _formatError(error);
      _notify();
      return;
    }
    final paramsMap = _buildSubmitParams(
      content: content,
      atUserIds: atUserIds,
      showCoinBuyer: showCoinBuyer,
    );
    _lastParamsMap = Map<String, dynamic>.from(paramsMap);
    _lastMediaList = persistedList;
    await _runPublish(paramsMap, persistedList);
  }

  /// 失败后按上次文案 / 媒体重试（会重新上传）。
  Future<bool> retry() async {
    if (!canRetry) {
      return false;
    }
    final paramsMap = _lastParamsMap;
    final mediaList = _lastMediaList;
    if (paramsMap == null) {
      hide();
      return false;
    }
    await _runPublish(
      Map<String, dynamic>.from(paramsMap),
      mediaList == null
          ? const <TopicSubmitMediaModel>[]
          : List<TopicSubmitMediaModel>.from(mediaList),
    );
    return true;
  }

  void cancel() {
    _cancelled = true;
    _uploadProgress.stop();
    _cancelUploads();
    unawaited(VideoUploadPrepare.cancel(this));
    hide();
  }

  void markListRefreshed() {
    _shouldRefreshList = false;
  }

  void hide() {
    _uploadProgress.stop();
    _compressing = false;
    _phase = TopicPublishPhase.idle;
    _progress = 0;
    _statusText = '';
    _coverFile = null;
    _coverIsVideo = false;
    _coverAsset = null;
    _notify();
  }

  Future<void> _runPublish(
    Map<String, dynamic> paramsMap,
    List<TopicSubmitMediaModel> mediaList,
  ) async {
    _cancelled = false;
    _cancelUploads();
    _phase = TopicPublishPhase.uploading;
    _progress = 0;
    _statusText = mediaList.isEmpty && _audioFile == null ? '正在发布' : '正在上传';
    _coverFile = mediaList.isEmpty ? null : mediaList.first.file;
    _coverIsVideo = mediaList.isNotEmpty && mediaList.first.isVideo;
    _coverAsset = mediaList.isEmpty ? null : mediaList.first.asset;
    _shouldRefreshList = false;
    _notify();

    try {
      if (mediaList.isNotEmpty && mediaList.first.isVideo) {
        await _uploadVideo(paramsMap, mediaList.first);
      } else if (mediaList.isNotEmpty) {
        await _uploadImages(paramsMap, mediaList);
      }
      if (_cancelled) {
        return;
      }
      if (mediaList.isNotEmpty && !_hasUploadedMedia(paramsMap)) {
        throw Exception('媒体上传未完成，已取消发布');
      }
      if (_audioFile != null) {
        await _uploadAudio(paramsMap);
        if (_cancelled) {
          return;
        }
        if (_isBlank(paramsMap['audio'])) {
          throw Exception('语音上传未完成，已取消发布');
        }
      }

      _uploadProgress.stop();
      _statusText = '正在发布';
      _progress = _progress < _TopicUploadProgress.progressCap
          ? _TopicUploadProgress.progressCap
          : _progress;
      _notify();

      final topicId = await _topicRepository.submitTopic(params: paramsMap);
      if (_cancelled) {
        return;
      }
      debugPrint('[TopicPublish] 发布成功 tid=$topicId');

      _lastParamsMap = null;
      _lastMediaList = null;
      _audioFile = null;
      _audioSeconds = 0;
      _progress = 1;
      _statusText = '上传成功';
      _shouldRefreshList = true;
      _notify();
      await Future<void>.delayed(_successHideDelay);
      if (_cancelled || _disposed) {
        return;
      }
      hide();
    } catch (error, stackTrace) {
      debugPrint('[TopicPublish] 发布失败: $error');
      debugPrint('$stackTrace');
      _uploadProgress.stop();
      if (error is CloudStorageUploadCancelled || _cancelled || _disposed) {
        return;
      }
      _phase = TopicPublishPhase.failed;
      _statusText = _formatError(error);
      _notify();
    }
  }

  Future<void> _uploadVideo(
    Map<String, dynamic> paramsMap,
    TopicSubmitMediaModel mediaModel,
  ) async {
    debugPrint('[TopicPublish] 开始处理视频 ${mediaModel.file.path}');
    final uploadFile = await _prepareVideoFile(mediaModel);
    if (_cancelled || uploadFile == null) {
      return;
    }
    debugPrint('[TopicPublish] 开始上传视频 ${uploadFile.path}');
    final useS3 = AppConfig.instance.cloudStorage == CloudStorage.s3;
    String? token;
    if (!useS3) {
      token = await _cloudStorageService.fetchQiniuUploadToken(
        api: QiniuUploadService.topicVideoTokenApi,
        queryParameters: const <String, dynamic>{
          'callback': 'videotopiccompress',
        },
      );
      if (_cancelled) {
        return;
      }
    }

    // S3 没有七牛截封面回调，先传本地抽的封面；七牛仍靠 videotopiccompress。
    CloudStorageUploadResult? coverResult;
    var slotTotal = 1;
    var videoSlotIndex = 0;
    if (useS3) {
      final coverFile = await _buildVideoCoverFile(mediaModel);
      if (_cancelled) {
        return;
      }
      if (coverFile != null) {
        slotTotal = 2;
        coverResult = await _uploadInSlot(
          file: coverFile,
          token: null,
          keyIndex: 0,
          slotIndex: 0,
          slotTotal: slotTotal,
        );
        if (_cancelled) {
          return;
        }
        videoSlotIndex = 1;
      }
    }

    final result = await _uploadInSlot(
      file: uploadFile,
      token: token,
      keyIndex: videoSlotIndex,
      slotIndex: videoSlotIndex,
      slotTotal: slotTotal,
    );
    if (_cancelled) {
      return;
    }

    var rawWidth = result.widthText;
    var rawHeight = result.heightText;
    if (useS3 || !result.hasSize) {
      final localSize = await _readVideoSize(uploadFile);
      if (localSize != null) {
        rawWidth = '${localSize.$1}';
        rawHeight = '${localSize.$2}';
      }
    }
    final rotate = result.rawData['rotate']?.toString() ?? '';
    final isRotate = !useS3 && (rotate == '90' || rotate == '270');
    final width = isRotate ? rawHeight : rawWidth;
    final height = isRotate ? rawWidth : rawHeight;
    paramsMap['videourl'] = result.key;
    paramsMap['width'] = width;
    paramsMap['height'] = height;
    if (coverResult != null) {
      // 列表用 pictures[0] 当封面；宽高用视频尺寸，避免正方形黑底。
      paramsMap['photoarray'] = jsonEncode(<Map<String, String>>[
        <String, String>{
          'filename': coverResult.key,
          'width': width,
          'height': height,
        },
      ]);
    } else {
      paramsMap.remove('photoarray');
    }
    debugPrint(
      '[TopicPublish] 视频上传完成 key=${result.key} '
      'cover=${coverResult?.key} w=$width h=$height',
    );
  }

  /// 长边超过 1280 时先压成 720p。取消时返回 null。
  Future<File?> _prepareVideoFile(TopicSubmitMediaModel mediaModel) async {
    final edges = await _videoEdges(mediaModel);
    if (_cancelled) {
      return null;
    }
    if (!VideoUploadPrepare.needsCompress(width: edges.$1, height: edges.$2)) {
      debugPrint(
        '[TopicPublish] 视频无需压缩 ${edges.$1}x${edges.$2} '
        '${mediaModel.file.path}',
      );
      return mediaModel.file;
    }

    _compressing = true;
    _statusText = '正在压缩';
    _progress = 0;
    _notify();
    try {
      final prepared = await VideoUploadPrepare.prepare(
        source: mediaModel.file,
        width: edges.$1,
        height: edges.$2,
        owner: this,
        isCancelled: () => _cancelled,
      );
      if (_cancelled) {
        return null;
      }
      if (prepared.path == mediaModel.file.path) {
        return mediaModel.file;
      }
      return _adoptCompressed(mediaModel.file, prepared);
    } on VideoPrepareCancelled {
      return null;
    } finally {
      final wasCompressing = _compressing;
      _compressing = false;
      if (wasCompressing &&
          !_cancelled &&
          !_disposed &&
          _phase == TopicPublishPhase.uploading) {
        _statusText = '正在上传';
        _notify();
      }
    }
  }

  /// 优先用相册里已经转正的宽高，读不到再打开本地文件。
  Future<(int, int)> _videoEdges(TopicSubmitMediaModel mediaModel) async {
    final asset = mediaModel.asset;
    if (asset != null) {
      final size = asset.orientatedSize;
      final width = size.width.round();
      final height = size.height.round();
      if (width > 0 && height > 0) {
        return (width, height);
      }
    }
    final read = await _readVideoSize(mediaModel.file);
    if (read != null) {
      return read;
    }
    return (0, 0);
  }

  /// 压缩结果挪到本次发布的临时目录，避免插件缓存被清掉。
  Future<File> _adoptCompressed(File source, File compressed) async {
    final dest = File('${source.parent.path}/video.mp4');
    if (dest.path == compressed.path) {
      return dest;
    }
    await dest.parent.create(recursive: true);
    if (await dest.exists()) {
      await dest.delete();
    }
    try {
      return await compressed.rename(dest.path);
    } on FileSystemException {
      final copied = await compressed.copy(dest.path);
      try {
        await compressed.delete();
      } catch (_) {}
      return copied;
    }
  }

  /// S3 发视频：从相册资源抽 JPEG 封面；失败则返回 null，不阻断发帖。
  Future<File?> _buildVideoCoverFile(TopicSubmitMediaModel mediaModel) async {
    try {
      final asset = mediaModel.asset;
      List<int>? bytes;
      if (asset != null) {
        final edge = _coverThumbnailEdge(asset);
        bytes = await asset.thumbnailDataWithSize(
          ThumbnailSize(edge, edge),
          quality: 85,
        );
        bytes ??= await asset.thumbnailData;
      }
      if (bytes == null || bytes.isEmpty) {
        debugPrint('[TopicPublish] 视频封面抽取失败，继续只传视频');
        return null;
      }
      final coverFile = File(
        '${mediaModel.file.parent.path}/cover_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await coverFile.writeAsBytes(bytes, flush: true);
      debugPrint(
        '[TopicPublish] 视频封面已生成 ${coverFile.path} size=${coverFile.lengthSync()}',
      );
      return coverFile;
    } catch (error) {
      debugPrint('[TopicPublish] 视频封面抽取异常: $error');
      return null;
    }
  }

  int _coverThumbnailEdge(AssetEntity asset) {
    final longest = asset.width > asset.height ? asset.width : asset.height;
    if (longest <= 0) {
      return 720;
    }
    return longest.clamp(360, 1280);
  }

  Future<void> _uploadAudio(Map<String, dynamic> paramsMap) async {
    final file = _audioFile;
    if (file == null) {
      return;
    }
    debugPrint('[TopicPublish] 开始上传语音 ${file.path}');
    String? token;
    if (AppConfig.instance.cloudStorage != CloudStorage.s3) {
      token = await _cloudStorageService.fetchQiniuUploadToken();
      if (_cancelled) {
        return;
      }
    }
    final result = await _uploadInSlot(
      file: file,
      token: token,
      keyIndex: 90,
      slotIndex: 0,
      slotTotal: 1,
    );
    paramsMap['audio'] = result.key;
    paramsMap['duration'] = '$_audioSeconds';
    debugPrint('[TopicPublish] 语音上传完成 key=${result.key}');
  }

  Future<void> _uploadImages(
    Map<String, dynamic> paramsMap,
    List<TopicSubmitMediaModel> mediaList,
  ) async {
    debugPrint('[TopicPublish] 开始上传图片 count=${mediaList.length}');
    String? token;
    if (AppConfig.instance.cloudStorage != CloudStorage.s3) {
      token = await _cloudStorageService.fetchQiniuUploadToken();
      if (_cancelled) {
        return;
      }
    }

    try {
      final photoJsonList = <Map<String, String>>[];
      final slotTotal = mediaList.fold<int>(
        0,
        (sum, mediaModel) =>
            sum + (mediaModel.isLive ? 2 : 1) + (mediaModel.isCoinPhoto ? 1 : 0),
      );
      var keyIndex = 0;
      var slotIndex = 0;
      for (final mediaModel in mediaList) {
        if (_cancelled) {
          return;
        }
        if (mediaModel.isCoinPhoto) {
          final photoJson = await _uploadCoinPhoto(
            mediaModel: mediaModel,
            token: token,
            keyIndex: keyIndex,
            slotIndex: slotIndex,
            slotTotal: slotTotal,
          );
          keyIndex += 2;
          slotIndex += 2;
          if (_cancelled || photoJson == null) {
            return;
          }
          photoJsonList.add(photoJson);
          continue;
        }
        final result = await _uploadInSlot(
          file: mediaModel.file,
          token: token,
          keyIndex: keyIndex,
          slotIndex: slotIndex,
          slotTotal: slotTotal,
        );
        keyIndex++;
        slotIndex++;
        if (_cancelled) {
          return;
        }

        (int, int)? fallbackSize;
        if (!result.hasSize) {
          fallbackSize = await _readImageSize(mediaModel.file);
        }
        final photoJson = result.toTopicPhotoJson(fallbackSize: fallbackSize);
        if (mediaModel.isLive) {
          final videoKey = await _uploadLiveVideo(
            mediaModel: mediaModel,
            token: token,
            keyIndex: keyIndex,
            slotIndex: slotIndex,
            slotTotal: slotTotal,
          );
          keyIndex++;
          slotIndex++;
          if (_cancelled) {
            return;
          }
          if (videoKey != null && videoKey.isNotEmpty) {
            photoJson['videourl'] = videoKey;
          }
        }
        photoJsonList.add(photoJson);
      }
      paramsMap['photoarray'] = jsonEncode(photoJsonList);
      paramsMap.remove('videourl');
      debugPrint(
        '[TopicPublish] 图片上传完成 count=${photoJsonList.length} '
        'photoarray=${paramsMap['photoarray']}',
      );
    } catch (_) {
      _uploadProgress.stop();
      _cancelUploads();
      unawaited(VideoUploadPrepare.cancel(this));
      rethrow;
    }
  }

  /// 先传原图对象，再传几 KB 模糊图。filename 用模糊图，原图键和金币写进图片 JSON。
  Future<Map<String, String>?> _uploadCoinPhoto({
    required TopicSubmitMediaModel mediaModel,
    required String? token,
    required int keyIndex,
    required int slotIndex,
    required int slotTotal,
  }) async {
    final fallbackSize = await _readImageSize(mediaModel.file);
    if (_cancelled) {
      return null;
    }
    final blurFile = File(
      '${mediaModel.file.parent.path}/coin_blur_$keyIndex.jpg',
    );
    await CoinPhotoBlur.writeJpeg(source: mediaModel.file, dest: blurFile);
    if (_cancelled) {
      return null;
    }
    final originResult = await _uploadInSlot(
      file: mediaModel.file,
      token: token,
      keyIndex: keyIndex,
      slotIndex: slotIndex,
      slotTotal: slotTotal,
    );
    if (_cancelled) {
      return null;
    }
    final blurResult = await _uploadInSlot(
      file: blurFile,
      token: token,
      keyIndex: keyIndex + 1,
      slotIndex: slotIndex + 1,
      slotTotal: slotTotal,
    );
    if (_cancelled) {
      return null;
    }
    final sized = originResult.toTopicPhotoJson(fallbackSize: fallbackSize);
    return <String, String>{
      'filename': blurResult.key,
      'width': sized['width'] ?? '',
      'height': sized['height'] ?? '',
      'coin_origin': originResult.key,
      'coin': '${mediaModel.coin}',
    };
  }

  /// 静图已经上传。再压配对视频，用图片凭证上传，不走七牛视频转码回调。
  Future<String?> _uploadLiveVideo({
    required TopicSubmitMediaModel mediaModel,
    required String? token,
    required int keyIndex,
    required int slotIndex,
    required int slotTotal,
  }) async {
    final asset = mediaModel.asset;
    if (asset == null || !asset.isLivePhoto) {
      throw Exception('实况视频读取失败');
    }
    _compressing = true;
    _statusText = '正在压缩';
    _notify();
    File? videoFile;
    try {
      videoFile = await LivePhotoExport.compressedPairedVideo(
        asset: asset,
        owner: this,
        isCancelled: () => _cancelled,
      );
    } on VideoPrepareCancelled {
      return null;
    } finally {
      final wasCompressing = _compressing;
      _compressing = false;
      if (wasCompressing &&
          !_cancelled &&
          !_disposed &&
          _phase == TopicPublishPhase.uploading) {
        _statusText = '正在上传';
        _notify();
      }
    }
    if (_cancelled) {
      return null;
    }
    if (videoFile == null) {
      debugPrint('[TopicPublish] Live 转码失败，按静态图片发布');
      return null;
    }
    final result = await _uploadInSlot(
      file: videoFile,
      token: token,
      keyIndex: keyIndex,
      slotIndex: slotIndex,
      slotTotal: slotTotal,
    );
    return result.key;
  }

  Future<CloudStorageUploadResult> _uploadInSlot({
    required File file,
    String? token,
    required int keyIndex,
    required int slotIndex,
    required int slotTotal,
  }) async {
    final fileLength = file.lengthSync();
    if (fileLength <= 0) {
      throw Exception('上传文件无效: ${file.path}');
    }
    _uploadProgress.startSlot(
      index: slotIndex,
      total: slotTotal,
      fileBytes: fileLength,
      onProgress: _onSlotProgress,
    );
    try {
      final result = await _uploadSingle(
        file: file,
        token: token,
        keyIndex: keyIndex,
      );
      _uploadProgress.finishSlot(onProgress: _onSlotProgress);
      return result;
    } catch (_) {
      _uploadProgress.stop();
      rethrow;
    }
  }

  void _onSlotProgress(double value) {
    if (_cancelled || _disposed) {
      return;
    }
    if (value + 0.0001 < _progress) {
      return;
    }
    _progress = value;
    _notify();
  }

  Map<String, dynamic> _buildSubmitParams({
    required String content,
    required String atUserIds,
    bool? showCoinBuyer,
  }) {
    return <String, dynamic>{
      'content': content,
      if (AppConfig.instance.cloudStorage != CloudStorage.s3)
        'callback': 'videotopiccompress',
      if (atUserIds.isNotEmpty) 'atuserids': atUserIds,
      if (showCoinBuyer != null) 'coin_show_buyer': showCoinBuyer ? '1' : '0',
    };
  }

  bool _hasUploadedMedia(Map<String, dynamic> paramsMap) {
    return !_isBlank(paramsMap['photoarray']) ||
        !_isBlank(paramsMap['videourl']);
  }

  bool _isBlank(Object? value) {
    return value == null || value.toString().trim().isEmpty;
  }

  String _formatError(Object error) {
    return error.toString().replaceFirst(RegExp(r'^Exception: '), '');
  }

  Future<CloudStorageUploadResult> _uploadSingle({
    required File file,
    String? token,
    required int keyIndex,
  }) {
    final useS3 = AppConfig.instance.cloudStorage == CloudStorage.s3;
    PutController? putController;
    CancelToken? cancelToken;
    if (useS3) {
      cancelToken = CancelToken();
      _s3CancelTokens.add(cancelToken);
    } else {
      putController = PutController();
      _putControllerList.add(putController);
    }
    return _cloudStorageService.uploadFileResult(
      file: file,
      key: _buildObjectKey(file.path, keyIndex),
      token: token,
      putController: putController,
      cancelToken: cancelToken,
      onProgress: useS3
          ? (percent) =>
                _uploadProgress.updateFilePercent(percent, _onSlotProgress)
          : null,
    );
  }

  void _cancelUploads() {
    for (final controller in _putControllerList) {
      controller.cancel();
    }
    _putControllerList.clear();
    for (final token in _s3CancelTokens) {
      if (!token.isCancelled) {
        token.cancel('cancelled');
      }
    }
    _s3CancelTokens.clear();
  }

  /// 提交页马上关闭，先把相册临时文件拷到本地，避免上传时路径失效。
  List<TopicSubmitMediaModel> _persistMediaSync(
    List<TopicSubmitMediaModel> mediaList,
  ) {
    if (mediaList.isEmpty) {
      return const <TopicSubmitMediaModel>[];
    }
    final dir = Directory(
      '${Directory.systemTemp.path}/topic_upload_${DateTime.now().millisecondsSinceEpoch}',
    );
    dir.createSync(recursive: true);
    return [
      for (var i = 0; i < mediaList.length; i++)
        _copyMediaSync(dir: dir, index: i, mediaModel: mediaList[i]),
    ];
  }

  TopicSubmitMediaModel _copyMediaSync({
    required Directory dir,
    required int index,
    required TopicSubmitMediaModel mediaModel,
  }) {
    final source = mediaModel.file;
    if (!source.existsSync() || source.lengthSync() <= 0) {
      throw Exception('选择的文件无效，请重新选择');
    }
    var ext = p.extension(source.path);
    if (ext.isEmpty) {
      ext = mediaModel.isVideo ? '.mp4' : '.jpg';
    }
    final dest = File('${dir.path}/$index$ext');
    source.copySync(dest.path);
    debugPrint(
      '[TopicPublish] 已缓存文件 ${source.path} -> ${dest.path} '
      'size=${dest.lengthSync()}',
    );
    return TopicSubmitMediaModel(
      file: dest,
      isVideo: mediaModel.isVideo,
      isLive: mediaModel.isLive,
      duration: mediaModel.duration,
      asset: mediaModel.asset,
      coin: mediaModel.coin,
    );
  }

  Future<(int, int)?> _readVideoSize(File file) async {
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
      final size = controller.value.size;
      if (size.width <= 0 || size.height <= 0) {
        return null;
      }
      return (size.width.round(), size.height.round());
    } catch (_) {
      return null;
    } finally {
      await controller.dispose();
    }
  }

  Future<(int, int)?> _readImageSize(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final size = (image.width, image.height);
      image.dispose();
      codec.dispose();
      return size;
    } catch (_) {
      return null;
    }
  }

  String _buildObjectKey(String path, int index) {
    final time = DateFormat('yyyyMMddHHmmss').format(DateTime.now());
    var ext = p.extension(path);
    if (ext.isEmpty) {
      ext = '.png';
    }
    return 'topic-$time-$index-${_random.nextInt(10000)}$ext';
  }

  void _notify() {
    if (_disposed) {
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelled = true;
    _uploadProgress.stop();
    _cancelUploads();
    unawaited(VideoUploadPrepare.cancel(this));
    super.dispose();
  }
}

/// 列表顶栏上传进度。
///
/// Flutter 七牛 SDK 走 Dio 表单直传时，`onSendProgress` 会在缓冲写满时直接报 1.0，
/// 不能当 Android `UpProgressHandler` 用。这里按「文件格」估算：
/// `progress = (index + filePercent) / total * 0.95`，文件真正传完再填满这一格。
class _TopicUploadProgress {
  static const double progressCap = 0.95;
  static const Duration _tickInterval = Duration(milliseconds: 100);
  static const int _assumedBytesPerSecond = 160 * 1024;
  static const double _minSeconds = 0.8;
  static const double _maxSeconds = 90;
  static const double _inFlightCap = 0.9;

  Timer? _timer;
  int _index = 0;
  int _total = 1;
  int _fileBytes = 0;
  DateTime? _startedAt;

  void startSlot({
    required int index,
    required int total,
    required int fileBytes,
    required void Function(double progress) onProgress,
  }) {
    stop();
    _index = index;
    _total = total <= 0 ? 1 : total;
    _fileBytes = fileBytes;
    _startedAt = DateTime.now();
    onProgress(_slotProgress(0));
    debugPrint('[TopicPublish] 开始上传 ${_index + 1}/$_total size=$_fileBytes');
    _timer = Timer.periodic(_tickInterval, (_) {
      onProgress(_slotProgress(_estimatedFilePercent()));
    });
  }

  void finishSlot({required void Function(double progress) onProgress}) {
    stop();
    onProgress(_slotProgress(1));
    debugPrint('[TopicPublish] 完成上传 ${_index + 1}/$_total');
  }

  void updateFilePercent(
    double filePercent,
    void Function(double progress) onProgress,
  ) {
    onProgress(_slotProgress(filePercent.clamp(0.0, _inFlightCap)));
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _startedAt = null;
  }

  double _estimatedFilePercent() {
    final startedAt = _startedAt;
    if (startedAt == null || _fileBytes <= 0) {
      return 0;
    }
    final elapsedSeconds =
        DateTime.now().difference(startedAt).inMilliseconds / 1000.0;
    final estimatedSeconds = (_fileBytes / _assumedBytesPerSecond).clamp(
      _minSeconds,
      _maxSeconds,
    );
    return (elapsedSeconds / estimatedSeconds).clamp(0.0, _inFlightCap);
  }

  double _slotProgress(double filePercent) {
    final oneCell = progressCap / _total;
    return ((oneCell * _index) + (filePercent.clamp(0.0, 1.0) * oneCell)).clamp(
      0.0,
      progressCap,
    );
  }
}
