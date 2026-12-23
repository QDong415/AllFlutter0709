import 'dart:io';
import 'dart:typed_data';

import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 扔瓶附件类型。一只瓶子只带一种附件，和聊天 subtype 对齐。
enum BottleThrowMediaKind { image, video, voice }

/// 扔瓶弹框里已选中、尚未上传的附件。
class BottleThrowMediaModel {
  const BottleThrowMediaModel({
    required this.kind,
    this.file,
    this.videoAsset,
    this.previewBytes,
    this.filename = '',
    this.durationSeconds = 0,
  });

  /// 图片附件。
  factory BottleThrowMediaModel.image(File file) {
    return BottleThrowMediaModel(kind: BottleThrowMediaKind.image, file: file);
  }

  /// 视频附件。封面字节用于弹框预览。
  factory BottleThrowMediaModel.video({
    required AssetEntity asset,
    Uint8List? previewBytes,
  }) {
    return BottleThrowMediaModel(
      kind: BottleThrowMediaKind.video,
      videoAsset: asset,
      previewBytes: previewBytes,
      durationSeconds: asset.duration,
    );
  }

  /// 语音附件。
  factory BottleThrowMediaModel.voice({
    required File file,
    required String filename,
    required int durationSeconds,
  }) {
    return BottleThrowMediaModel(
      kind: BottleThrowMediaKind.voice,
      file: file,
      filename: filename,
      durationSeconds: durationSeconds,
    );
  }

  final BottleThrowMediaKind kind;
  final File? file;
  final AssetEntity? videoAsset;
  final Uint8List? previewBytes;
  final String filename;
  final int durationSeconds;

  bool get isImage => kind == BottleThrowMediaKind.image;
  bool get isVideo => kind == BottleThrowMediaKind.video;
  bool get isVoice => kind == BottleThrowMediaKind.voice;
}
