import 'dart:io';

import 'package:all_flutter0709/core/cloud_storage/cloud_storage_service.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_repository.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_throw_media_model.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_send_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_video_prepare.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// 扔瓶提交：先上传附件，再调发出接口。不改弹框 UI。
class BottleThrowSubmitHelper {
  BottleThrowSubmitHelper({
    BottleRepository? bottleRepository,
    CloudStorageService? cloudStorageService,
  }) : _bottleRepository = bottleRepository ?? const BottleRepository(),
       _cloudStorageService = cloudStorageService ?? CloudStorageService();

  final BottleRepository _bottleRepository;
  final CloudStorageService _cloudStorageService;
  final ChatSendHelper _chatSendHelper = const ChatSendHelper();

  /// 上传附件（如有）并写入瓶子。成功返回 bid。
  Future<int> submit({
    required String userId,
    required String content,
    required bool anonymous,
    required int fid,
    BottleThrowMediaModel? mediaModel,
  }) async {
    final trimmedContent = content.trim();
    if (mediaModel == null) {
      return _bottleRepository.submit(
        subtype: ConversationMessageType.text.subtype,
        content: trimmedContent,
        filename: '',
        extend: '',
        anonymous: anonymous,
        fid: fid,
      );
    }
    switch (mediaModel.kind) {
      case BottleThrowMediaKind.image:
        return _submitImage(
          userId: userId,
          content: trimmedContent,
          anonymous: anonymous,
          fid: fid,
          mediaModel: mediaModel,
        );
      case BottleThrowMediaKind.video:
        return _submitVideo(
          userId: userId,
          content: trimmedContent,
          anonymous: anonymous,
          fid: fid,
          mediaModel: mediaModel,
        );
      case BottleThrowMediaKind.voice:
        return _submitVoice(
          content: trimmedContent,
          anonymous: anonymous,
          fid: fid,
          mediaModel: mediaModel,
        );
    }
  }

  Future<int> _submitImage({
    required String userId,
    required String content,
    required bool anonymous,
    required int fid,
    required BottleThrowMediaModel mediaModel,
  }) async {
    final imageFile = mediaModel.file;
    if (imageFile == null) {
      throw Exception('图片读取失败');
    }
    final imageSize = await _chatSendHelper.readImageSize(imageFile);
    final extension = path.extension(imageFile.path);
    final suffix = extension.isEmpty ? '.jpg' : extension;
    final filename =
        'bottle-$userId-${DateTime.now().millisecondsSinceEpoch}$suffix';
    final uploadedKey = await _cloudStorageService.uploadFile(
      file: imageFile,
      key: filename,
    );
    return _bottleRepository.submit(
      subtype: ConversationMessageType.image.subtype,
      content: content,
      filename: uploadedKey,
      extend: ConversationMessage.imageExtendJson(
        width: imageSize.width.round(),
        height: imageSize.height.round(),
      ),
      anonymous: anonymous,
      fid: fid,
    );
  }

  Future<int> _submitVideo({
    required String userId,
    required String content,
    required bool anonymous,
    required int fid,
    required BottleThrowMediaModel mediaModel,
  }) async {
    final asset = mediaModel.videoAsset;
    if (asset == null) {
      throw Exception('视频读取失败');
    }
    final randomPart = DateTime.now().millisecondsSinceEpoch;
    final videoFilename = 'bottle-$userId-$randomPart.mp4';
    final coverFilename = 'bottle-$userId-$randomPart.jpg';
    final directory = await getTemporaryDirectory();
    final destination = File(
      '${directory.path}${Platform.pathSeparator}$videoFilename',
    );
    final preparedFile = await ChatVideoPrepare.prepare(
      asset: asset,
      destination: destination,
    );
    var coverKey = '';
    try {
      final coverFile = await ChatVideoPrepare.tempCoverFile(asset);
      coverKey = await _cloudStorageService.uploadFile(
        file: coverFile,
        key: coverFilename,
      );
    } catch (_) {
      coverKey = '';
    }
    final uploadedVideoKey = await _cloudStorageService.uploadFile(
      file: preparedFile,
      key: path.basename(preparedFile.path).endsWith('.mp4')
          ? videoFilename
          : 'bottle-$userId-$randomPart${path.extension(preparedFile.path)}',
    );
    final oriented = asset.orientatedSize;
    return _bottleRepository.submit(
      subtype: ConversationMessageType.video.subtype,
      content: content,
      filename: uploadedVideoKey,
      extend: ConversationMessage.videoExtendJson(
        cover: coverKey,
        width: oriented.width.round(),
        height: oriented.height.round(),
        durationSeconds: asset.duration,
      ),
      anonymous: anonymous,
      fid: fid,
    );
  }

  Future<int> _submitVoice({
    required String content,
    required bool anonymous,
    required int fid,
    required BottleThrowMediaModel mediaModel,
  }) async {
    final audioFile = mediaModel.file;
    final filename = mediaModel.filename.trim();
    if (audioFile == null || filename.isEmpty) {
      throw Exception('语音读取失败');
    }
    final uploadedKey = await _cloudStorageService.uploadFile(
      file: audioFile,
      key: filename,
    );
    return _bottleRepository.submit(
      subtype: ConversationMessageType.voice.subtype,
      content: content,
      filename: uploadedKey,
      extend: ConversationMessage.voiceExtendJson(
        durationSeconds: mediaModel.durationSeconds,
        hadPlay: false,
      ),
      anonymous: anonymous,
      fid: fid,
    );
  }
}
