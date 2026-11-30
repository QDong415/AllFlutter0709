import 'dart:io';

import 'package:all_flutter0709/core/media/video_upload_prepare.dart';
import 'package:flutter/foundation.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 从 iOS Live 图导出配对短视频，并压成 Android 能播的 MP4。
class LivePhotoExport {
  LivePhotoExport._();

  /// 导出配对视频原文件。不是 Live，或系统没有配对视频时返回 null。
  static Future<File?> pairedVideoFile(AssetEntity asset) async {
    if (!asset.isLivePhoto) {
      return null;
    }
    try {
      final file = await asset.loadFile(
        isOrigin: true,
        withSubtype: true,
        // 保留 Live Photo 配对视频的 QuickTime 轨道变换和 clean aperture，
        // 避免在正式压缩前先经过一次 MOV -> MP4 导出。
        darwinFileType: PMDarwinAVFileType.mov,
      );
      if (file == null || !await file.exists()) {
        return null;
      }
      final length = await file.length();
      if (length <= 0) {
        return null;
      }
      return file;
    } catch (error) {
      debugPrint('[LivePhoto] 导出配对视频失败: $error');
      return null;
    }
  }

  /// 导出配对视频并在同一次压缩中规范化画布，生成 720p H.264。
  ///
  /// 读不到或转码失败时返回 null，由调用方把 Live 降级为普通静态图。
  /// 主动取消仍抛出 [VideoPrepareCancelled]。
  static Future<File?> compressedPairedVideo({
    required AssetEntity asset,
    Object? owner,
    bool Function()? isCancelled,
  }) async {
    final paired = await pairedVideoFile(asset);
    if (isCancelled?.call() == true) {
      throw const VideoPrepareCancelled();
    }
    if (paired == null) {
      return null;
    }
    final oriented = asset.orientatedSize;
    try {
      return await VideoUploadPrepare.prepare(
        source: paired,
        width: oriented.width.round(),
        height: oriented.height.round(),
        owner: owner,
        isCancelled: isCancelled,
        force: true,
        allowOriginalFallback: false,
        normalizeVideoTransform: true,
      );
    } on VideoPrepareCancelled {
      rethrow;
    } catch (error) {
      debugPrint('[LivePhoto] 转码失败，降级静态图: $error');
      return null;
    }
  }
}
