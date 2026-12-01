import 'dart:async';
import 'dart:io';

import 'package:all_flutter0709/core/network/app_env.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _maxPendingCount = 5;
const _maxCacheBytes = 100 * 1024 * 1024;

/// 一条可从七牛下载并播放的 VAP 礼物资源。
class GiftVapEffectItem {
  const GiftVapEffectItem({
    required this.id,
    required this.name,
    required this.bytes,
    required this.md5,
  });

  final int id;
  final String name;

  /// 七牛对象的字节数，用于拒绝不完整的缓存文件。
  final int bytes;

  /// 七牛对象的 MD5，用于拒绝内容错误的缓存文件。
  final String md5;

  /// 七牛上的资源地址。
  String get url => '${AppEnv.qiniuBaseUrl}gift/vap/$id.mp4';
}

/// 已上传到七牛的 9 个钻石礼物，供「我的」页临时按钮测试。
const List<GiftVapEffectItem> giftVapTestItemList = [
  GiftVapEffectItem(
    id: 5149,
    name: '邮轮',
    bytes: 1871284,
    md5: 'fe6c6028ffe1f8657251586c08f0766b',
  ),
  GiftVapEffectItem(
    id: 5148,
    name: '飞机',
    bytes: 1703490,
    md5: 'bdc63f8335c23e20f6d607e659b5c953',
  ),
  GiftVapEffectItem(
    id: 5147,
    name: '跑车',
    bytes: 1814229,
    md5: '4d192a88e0b813702e931c8b6606652d',
  ),
  GiftVapEffectItem(
    id: 5146,
    name: '热气球',
    bytes: 1177339,
    md5: 'c63107a628118b89547b29287e0cd293',
  ),
  GiftVapEffectItem(
    id: 5145,
    name: '秘境',
    bytes: 5050880,
    md5: '86f9ff52790010b3b7b533a59bb7f13b',
  ),
  GiftVapEffectItem(
    id: 5144,
    name: '嘉年华',
    bytes: 4923396,
    md5: '4b555cf76336b79872bcdbae09c061ae',
  ),
  GiftVapEffectItem(
    id: 5143,
    name: '火箭',
    bytes: 2580370,
    md5: 'a9dfa88fef3f289170542585e7d51884',
  ),
  GiftVapEffectItem(
    id: 5142,
    name: '飞艇',
    bytes: 5136655,
    md5: 'e9bdf1af81e42b0822ccfb870bf2e739',
  ),
  GiftVapEffectItem(
    id: 5141,
    name: '兔兔',
    bytes: 1448727,
    md5: '4281f2c74a5be91b75c20e33274a7640',
  ),
];

/// 名称对得上现有礼物、并且已经传到七牛的特效。
const List<GiftVapEffectItem> giftVapMatchedTestItemList = [
  GiftVapEffectItem(
    id: 5187,
    name: '金火箭',
    bytes: 3669773,
    md5: '00c088aae47627c40db4c9cc1af2eaea',
  ),
  GiftVapEffectItem(
    id: 3971,
    name: '豪华邮轮',
    bytes: 2031225,
    md5: '5c8ff353b13fef64d03597a20b8ef352',
  ),
  GiftVapEffectItem(
    id: 3996,
    name: '金色邮轮',
    bytes: 2255555,
    md5: 'a93c9ce33ff233126f19e6c511634963',
  ),
  GiftVapEffectItem(
    id: 6879,
    name: '七夕邮轮',
    bytes: 4164073,
    md5: '96561e51e787ca72426e63d9e6215829',
  ),
  GiftVapEffectItem(
    id: 9255,
    name: '毛绒邮轮',
    bytes: 5522212,
    md5: 'f152148f7cdc4e70eed50ed3f99f5086',
  ),
  GiftVapEffectItem(
    id: 3908,
    name: '玫瑰小熊',
    bytes: 284663,
    md5: 'ebc5aca59dfa9898e8f15f5d33875f15',
  ),
  GiftVapEffectItem(
    id: 9046,
    name: '天降熊熊',
    bytes: 619344,
    md5: 'cbbfd45c527677b3d937852ab17ba506',
  ),
  GiftVapEffectItem(
    id: 3680,
    name: '真爱玫瑰',
    bytes: 636824,
    md5: '013a11cdcef0150c59f01e1c0e046dff',
  ),
  GiftVapEffectItem(
    id: 5428,
    name: '鎏金玫瑰',
    bytes: 3624823,
    md5: 'e20374ec5bf3caf702c89a46f19000ad',
  ),
  GiftVapEffectItem(
    id: 6633,
    name: '星光玫瑰',
    bytes: 3665983,
    md5: '3ce7b986a257e073c86018152398d841',
  ),
  GiftVapEffectItem(
    id: 5847,
    name: '白天鹅蛋糕',
    bytes: 189174,
    md5: '7b5ff063ff9d54e3867d0c3dc23097bf',
  ),
  GiftVapEffectItem(
    id: 1002295,
    name: '水晶戒指',
    bytes: 1324122,
    md5: '4ce1bf9e51c198dfa9055a006b26c942',
  ),
];

/// 花海、瀑布、明珠、城堡、烟花、游艇这一组已经传到七牛的特效。
const List<GiftVapEffectItem> giftVapSceneryTestItemList = [
  GiftVapEffectItem(
    id: 1001040,
    name: '爱意花海',
    bytes: 507074,
    md5: 'd5ce5b2d7d1c8219ca1045b9304e8a2e',
  ),
  GiftVapEffectItem(
    id: 9328,
    name: '月光花海',
    bytes: 4897809,
    md5: 'e4048003c48c83d66d4a02c70b55298f',
  ),
  GiftVapEffectItem(
    id: 8970,
    name: '七夕烟花',
    bytes: 3690921,
    md5: '0de62cef0b8499d6bfce3a6c0e587e24',
  ),
  GiftVapEffectItem(
    id: 8544,
    name: '城堡告白',
    bytes: 4906146,
    md5: '712d0d5b52509601c5a4ad8a953fee7c',
  ),
  GiftVapEffectItem(
    id: 8072,
    name: '浪漫花海',
    bytes: 5019610,
    md5: 'c037808fd659ba4927d56a257b058134',
  ),
  GiftVapEffectItem(
    id: 7746,
    name: '冰雪城堡',
    bytes: 3751412,
    md5: 'd7cdc5b8fc3073bedf9e8ab0d362d101',
  ),
  GiftVapEffectItem(
    id: 7279,
    name: '暮光瀑布',
    bytes: 4296805,
    md5: 'a94e660a2731ce5405ffb631f5b1ca29',
  ),
  GiftVapEffectItem(
    id: 7278,
    name: '暮光花海',
    bytes: 5228100,
    md5: 'a6df29b4295885f507053cb9b0a81855',
  ),
  GiftVapEffectItem(
    id: 7276,
    name: '暮光明珠',
    bytes: 5155075,
    md5: '2499af6be374d4e243aae6c47879df7f',
  ),
  GiftVapEffectItem(
    id: 6275,
    name: '星光明珠',
    bytes: 2216463,
    md5: 'd502ee323eb0f79aee8ba0f3c6862922',
  ),
  GiftVapEffectItem(
    id: 6270,
    name: '星光瀑布',
    bytes: 3896971,
    md5: '37aa48aa1270f995c164482837443fab',
  ),
  GiftVapEffectItem(
    id: 6010,
    name: '地区烟花秀',
    bytes: 3972006,
    md5: 'd589aec6e2638768a6bfa3c2e7e19ba0',
  ),
  GiftVapEffectItem(
    id: 4463,
    name: '烟花棒',
    bytes: 2472202,
    md5: 'ee202dfd0770bc9a04c63293bc2a1aea',
  ),
  GiftVapEffectItem(
    id: 3584,
    name: '花海泛舟蓝紫',
    bytes: 3118763,
    md5: 'c96d04c8ff155869078b99aead9777d8',
  ),
  GiftVapEffectItem(
    id: 3512,
    name: '花海泛舟',
    bytes: 1981041,
    md5: 'f1ce0881b6f52d23a88ca6b8aba45119',
  ),
  GiftVapEffectItem(
    id: 3511,
    name: '烟花星夜',
    bytes: 1346948,
    md5: '386c8d8acbf19144243268e1a6686281',
  ),
  GiftVapEffectItem(
    id: 3296,
    name: '满天星',
    bytes: 1181990,
    md5: '0056a47cdd3a037d1ec001d9eb583cef',
  ),
  GiftVapEffectItem(
    id: 3269,
    name: '情人节烟花',
    bytes: 2078139,
    md5: '974d5d23ee5bb2a8a3d015de8d568e94',
  ),
  GiftVapEffectItem(
    id: 1918,
    name: '月下瀑布',
    bytes: 4076787,
    md5: '68f803de866b753b3a21e599a6f79133',
  ),
  GiftVapEffectItem(
    id: 1458,
    name: '旭日明珠',
    bytes: 1105575,
    md5: '89f904470622daa385c04508967ba61b',
  ),
  GiftVapEffectItem(
    id: 1457,
    name: '挚爱明珠',
    bytes: 1092918,
    md5: 'c4d6da46443e21a6865f73b3760e51cc',
  ),
  GiftVapEffectItem(
    id: 1456,
    name: '深海明珠',
    bytes: 1089681,
    md5: '62ca14c8bbbc5e7d6dedf4845c863ba1',
  ),
  GiftVapEffectItem(
    id: 1423,
    name: '掌上明珠',
    bytes: 1098824,
    md5: 'ec50a1518760e4b7d7c2158e4d85837c',
  ),
  GiftVapEffectItem(
    id: 1322,
    name: '梦幻城堡',
    bytes: 2478827,
    md5: '161005fa215b33c1a38cc02a00633029',
  ),
  GiftVapEffectItem(
    id: 1050,
    name: '游艇派对',
    bytes: 5103793,
    md5: '4c641afd4c08407d7a829cce92a12f01',
  ),
];

/// 已下载完成、等待根播放层消费的一次播放请求。
class GiftVapPlaybackRequest {
  const GiftVapPlaybackRequest({
    required this.token,
    required this.item,
    required this.file,
  });

  final int token;
  final GiftVapEffectItem item;
  final File file;
}

/// 全局 VAP 礼物调度器：串行下载、缓存并把播放请求交给根播放层。
///
/// 下载期间不会挂载任何全屏 Widget；同一时间只准备或播放一条，队列最多保留
/// 5 条，避免连续礼物同时创建解码器。
class GiftVapEffectHelper {
  GiftVapEffectHelper._();

  static final GiftVapEffectHelper instance = GiftVapEffectHelper._();

  final _GiftVapCache _cache = _GiftVapCache();
  final List<GiftVapEffectItem> _pendingItemList = [];
  final ValueNotifier<GiftVapPlaybackRequest?> _playbackRequestNotifier =
      ValueNotifier<GiftVapPlaybackRequest?>(null);

  GiftVapEffectItem? _activeItem;
  CancelToken? _downloadCancelToken;
  bool _preparing = false;
  int _operationToken = 0;

  ValueListenable<GiftVapPlaybackRequest?> get playbackRequestListenable =>
      _playbackRequestNotifier;

  GiftVapPlaybackRequest? get currentRequest => _playbackRequestNotifier.value;

  /// 静默准备并播放礼物。同一礼物已在准备、播放或排队时忽略重复请求。
  void play(GiftVapEffectItem item) {
    if (_activeItem?.id == item.id ||
        _pendingItemList.any((pendingItem) => pendingItem.id == item.id)) {
      return;
    }
    if (_pendingItemList.length >= _maxPendingCount) {
      debugPrint('[GiftVap] 队列已满，丢弃 ${item.id} ${item.name}');
      return;
    }
    _pendingItemList.add(item);
    unawaited(_pump());
  }

  /// 根播放层在完成、失败或超时后调用，随后继续下一条。
  void complete(int token) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return;
    }
    _playbackRequestNotifier.value = null;
    _activeItem = null;
    scheduleMicrotask(() => unawaited(_pump()));
  }

  /// 取消下载、清空队列和当前请求。App 进入后台时调用。
  void cancelAll() {
    _operationToken++;
    _downloadCancelToken?.cancel('app inactive');
    _downloadCancelToken = null;
    _pendingItemList.clear();
    _preparing = false;
    _activeItem = null;
    _playbackRequestNotifier.value = null;
  }

  Future<void> _pump() async {
    if (_preparing ||
        _playbackRequestNotifier.value != null ||
        _pendingItemList.isEmpty) {
      return;
    }
    final item = _pendingItemList.removeAt(0);
    final operationToken = ++_operationToken;
    final cancelToken = CancelToken();
    _activeItem = item;
    _preparing = true;
    _downloadCancelToken = cancelToken;
    try {
      final file = await _cache.ensureCached(item, cancelToken: cancelToken);
      if (operationToken != _operationToken) {
        return;
      }
      _playbackRequestNotifier.value = GiftVapPlaybackRequest(
        token: operationToken,
        item: item,
        file: file,
      );
    } catch (error) {
      if (error is! DioException || !CancelToken.isCancel(error)) {
        debugPrint('[GiftVap] 下载失败 ${item.id} ${item.name}: $error');
      }
    } finally {
      if (operationToken == _operationToken) {
        _preparing = false;
        _downloadCancelToken = null;
        if (_playbackRequestNotifier.value == null) {
          _activeItem = null;
          scheduleMicrotask(() => unawaited(_pump()));
        }
      }
    }
  }
}

/// VAP 临时缓存：校验完整性、原子替换并限制总容量。
class _GiftVapCache {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      followRedirects: true,
    ),
  );

  Future<File> ensureCached(
    GiftVapEffectItem item, {
    required CancelToken cancelToken,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final cacheDir = Directory(p.join(tempDir.path, 'gift_vap'));
    await cacheDir.create(recursive: true);
    final file = File(p.join(cacheDir.path, '${item.id}-${item.md5}.mp4'));
    if (await _isValid(file, item)) {
      await file.setLastModified(DateTime.now());
      return file;
    }
    if (await file.exists()) {
      await file.delete();
    }

    final partFile = File('${file.path}.part');
    if (await partFile.exists()) {
      await partFile.delete();
    }
    try {
      await _dio.download(
        item.url,
        partFile.path,
        cancelToken: cancelToken,
        deleteOnError: true,
      );
      if (!await _isValid(partFile, item)) {
        throw const FormatException('VAP 文件大小或 MD5 校验失败');
      }
      final cachedFile = await partFile.rename(file.path);
      await _trimCache(cacheDir, keepFile: cachedFile);
      return cachedFile;
    } catch (_) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    }
  }

  Future<bool> _isValid(File file, GiftVapEffectItem item) async {
    if (!await file.exists() || await file.length() != item.bytes) {
      return false;
    }
    final digest = await md5.bind(file.openRead()).first;
    return digest.toString() == item.md5;
  }

  Future<void> _trimCache(Directory cacheDir, {required File keepFile}) async {
    try {
      final fileList = await cacheDir
          .list()
          .where((entity) => entity is File && entity.path.endsWith('.mp4'))
          .cast<File>()
          .toList();
      final entryList = <({File file, int bytes, DateTime modified})>[];
      var totalBytes = 0;
      for (final file in fileList) {
        final stat = await file.stat();
        totalBytes += stat.size;
        entryList.add((file: file, bytes: stat.size, modified: stat.modified));
      }
      entryList.sort((left, right) => left.modified.compareTo(right.modified));
      for (final entry in entryList) {
        if (totalBytes <= _maxCacheBytes || entry.file.path == keepFile.path) {
          continue;
        }
        await entry.file.delete();
        totalBytes -= entry.bytes;
      }
    } catch (error) {
      debugPrint('[GiftVap] 清理缓存失败: $error');
    }
  }
}
