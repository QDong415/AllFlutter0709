import 'dart:io';

import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 发布动态时选中的本地图片或视频。
class TopicSubmitMediaModel {
  const TopicSubmitMediaModel({
    required this.file,
    required this.isVideo,
    this.isLive = false,
    this.duration,
    this.asset,
    this.coin = 0,
  });

  final File file;
  final bool isVideo;

  /// 相册里的 Live 图。静图走 [file]，发布时再导出配对视频。
  final bool isLive;
  final Duration? duration;

  /// 相册原资源。视频封面用它取缩略图，对齐 Android `Glide.load(LocalMedia)`。
  final AssetEntity? asset;

  /// 大于 0 时，这张静图按金币照片上传：公开图是模糊小图，原图对象名另存。
  final int coin;

  /// 视频不能标成金币照片。Live 只上传静图，不带配对视频。
  bool get isCoinPhoto => coin > 0 && !isVideo;

  /// 视频时长展示文案，如 `00:12`。
  String get durationLabel {
    final totalSeconds = duration?.inSeconds ?? 0;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
