import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _maxConcurrentDownloads = 2;
const _maxCacheBytes = 100 * 1024 * 1024;

/// 一份可校验、缓存并交给 VAP 播放器的动效资源。
class GiftVapEffectResource {
  const GiftVapEffectResource({
    required this.effectFile,
    required this.name,
    required this.bytes,
    required this.md5,
  });

  final String effectFile;
  final String name;
  final int bytes;
  final String md5;

  /// 动效播放地址。前缀跟服务端 `gift_effect_http`，缺省是七牛。
  String get url {
    final value = effectFile.trim();
    if (value.startsWith('http')) {
      return value;
    }
    final path = value.startsWith('/') ? value.substring(1) : value;
    return '${AppConfig.instance.giftEffectHttp}$path';
  }

  /// 下载中的同一资源共用一个 Future。
  String get cacheKey => effectFile;
}

/// 缓存检查结果：已经就绪，或已经进入共享下载任务。
class GiftVapPrepareResult {
  const GiftVapPrepareResult.ready(this.file) : downloadFuture = null;

  const GiftVapPrepareResult.downloading(this.downloadFuture) : file = null;

  final File? file;
  final Future<File>? downloadFuture;
}

/// 已下载完成、等待根播放层消费的一次播放请求。
class GiftVapPlaybackRequest {
  const GiftVapPlaybackRequest({
    required this.token,
    required this.resource,
    required this.file,
    this.onStarted,
    this.onCompleted,
    this.onFailed,
  });

  final int token;
  final GiftVapEffectResource resource;
  final File file;
  final ValueChanged<Duration>? onStarted;
  final VoidCallback? onCompleted;
  final VoidCallback? onFailed;
}

/// 全局 VAP 调度器：共用缓存下载，并把唯一播放请求交给根播放层。
class GiftVapEffectHelper {
  GiftVapEffectHelper._();

  static final GiftVapEffectHelper instance = GiftVapEffectHelper._();

  final _GiftVapCache _cache = _GiftVapCache();
  final ValueNotifier<GiftVapPlaybackRequest?> _playbackRequestNotifier =
      ValueNotifier<GiftVapPlaybackRequest?>(null);

  int _nextPlaybackToken = 0;

  ValueListenable<GiftVapPlaybackRequest?> get playbackRequestListenable =>
      _playbackRequestNotifier;

  GiftVapPlaybackRequest? get currentRequest => _playbackRequestNotifier.value;

  /// 检查缓存；缺失时返回共享下载任务，最多同时下载两份。
  Future<GiftVapPrepareResult> prepare(GiftVapEffectResource resource) {
    return _cache.prepare(resource);
  }

  /// 播放一条正式飘窗动效；已有动效在播时返回 false。
  bool playNotify({
    required GiftVapEffectResource resource,
    required File file,
    required ValueChanged<Duration> onStarted,
    required VoidCallback onCompleted,
    required VoidCallback onFailed,
  }) {
    if (_playbackRequestNotifier.value != null) {
      return false;
    }
    _playbackRequestNotifier.value = GiftVapPlaybackRequest(
      token: ++_nextPlaybackToken,
      resource: resource,
      file: file,
      onStarted: onStarted,
      onCompleted: onCompleted,
      onFailed: onFailed,
    );
    return true;
  }

  /// 根播放层确认原生 VAP 已开始。
  void started(int token, Duration duration) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return;
    }
    request.onStarted?.call(duration);
  }

  /// 根播放层确认播放完成。
  void complete(int token) {
    _takeRequest(token)?.onCompleted?.call();
  }

  /// 根播放层确认初始化或播放失败。
  void fail(int token) {
    _takeRequest(token)?.onFailed?.call();
  }

  /// App 进入后台时只结束播放器；下载缓存任务继续。
  void cancelPlayback() {
    _playbackRequestNotifier.value = null;
  }

  GiftVapPlaybackRequest? _takeRequest(int token) {
    final request = _playbackRequestNotifier.value;
    if (request == null || request.token != token) {
      return null;
    }
    _playbackRequestNotifier.value = null;
    return request;
  }
}

/// VAP 缓存：放在 Application Support，合并相同资源，限制下载并发，校验后原子替换。
class _GiftVapCache {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 60),
      followRedirects: true,
    ),
  );
  final Map<String, Future<File>> _inFlightFutureMap = <String, Future<File>>{};
  final Queue<_GiftVapDownloadJob> _downloadJobQueue =
      Queue<_GiftVapDownloadJob>();
  int _activeDownloadCount = 0;

  Future<GiftVapPrepareResult> prepare(GiftVapEffectResource resource) async {
    final existingFuture = _inFlightFutureMap[resource.cacheKey];
    if (existingFuture != null) {
      return GiftVapPrepareResult.downloading(existingFuture);
    }

    final target = await _targetFor(resource);
    if (await _isValid(target.file, resource)) {
      await target.file.setLastModified(DateTime.now());
      return GiftVapPrepareResult.ready(target.file);
    }
    if (await target.file.exists()) {
      await target.file.delete();
    }

    // 两个调用可能同时做缓存校验；入下载队列前再检查一次，确保只创建一份任务。
    final sharedFuture = _inFlightFutureMap[resource.cacheKey];
    if (sharedFuture != null) {
      return GiftVapPrepareResult.downloading(sharedFuture);
    }

    final future = _enqueueDownload(resource, target.cacheDir, target.file);
    _inFlightFutureMap[resource.cacheKey] = future;
    future.then<void>(
      (_) => _removeInFlight(resource, future),
      onError: (Object _, StackTrace _) => _removeInFlight(resource, future),
    );
    return GiftVapPrepareResult.downloading(future);
  }

  void _removeInFlight(GiftVapEffectResource resource, Future<File> future) {
    if (identical(_inFlightFutureMap[resource.cacheKey], future)) {
      _inFlightFutureMap.remove(resource.cacheKey);
    }
  }

  Future<({Directory cacheDir, File file})> _targetFor(
    GiftVapEffectResource resource,
  ) async {
    final supportDir = await getApplicationSupportDirectory();
    final cacheDir = Directory(p.join(supportDir.path, 'gift_vap'));
    await cacheDir.create(recursive: true);
    final effectId = p.basenameWithoutExtension(resource.effectFile);
    final safeEffectId = effectId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      p.join(cacheDir.path, '$safeEffectId-${resource.md5}.mp4'),
    );
    return (cacheDir: cacheDir, file: file);
  }

  Future<File> _enqueueDownload(
    GiftVapEffectResource resource,
    Directory cacheDir,
    File file,
  ) {
    final completer = Completer<File>();
    _downloadJobQueue.add(
      _GiftVapDownloadJob(
        resource: resource,
        cacheDir: cacheDir,
        file: file,
        completer: completer,
      ),
    );
    _pumpDownloads();
    return completer.future;
  }

  void _pumpDownloads() {
    while (_activeDownloadCount < _maxConcurrentDownloads &&
        _downloadJobQueue.isNotEmpty) {
      final job = _downloadJobQueue.removeFirst();
      _activeDownloadCount++;
      unawaited(_runDownload(job));
    }
  }

  Future<void> _runDownload(_GiftVapDownloadJob job) async {
    final partFile = File('${job.file.path}.part');
    try {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      await _dio.download(job.resource.url, partFile.path, deleteOnError: true);
      if (!await _isValid(partFile, job.resource)) {
        throw const FormatException('VAP 文件大小或 MD5 校验失败');
      }
      final cachedFile = await partFile.rename(job.file.path);
      await _trimCache(job.cacheDir, keepFile: cachedFile);
      job.completer.complete(cachedFile);
    } catch (error, stackTrace) {
      if (await partFile.exists()) {
        await partFile.delete();
      }
      job.completer.completeError(error, stackTrace);
    } finally {
      _activeDownloadCount--;
      _pumpDownloads();
    }
  }

  Future<bool> _isValid(File file, GiftVapEffectResource resource) async {
    if (!await file.exists() || await file.length() != resource.bytes) {
      return false;
    }
    final digest = await md5.bind(file.openRead()).first;
    return digest.toString() == resource.md5;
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
    } catch (_) {}
  }
}

/// 一项等待并发下载器执行的任务。
class _GiftVapDownloadJob {
  const _GiftVapDownloadJob({
    required this.resource,
    required this.cacheDir,
    required this.file,
    required this.completer,
  });

  final GiftVapEffectResource resource;
  final Directory cacheDir;
  final File file;
  final Completer<File> completer;
}
