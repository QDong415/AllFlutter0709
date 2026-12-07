import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// 金币照片的公开图：缩到列表同级尺寸后轻度模糊。
///
/// 旧版本只展示 pictures 里的 filename，所以公开对象必须是这张，不能是原图。
/// 长边过小再放大，画面会糊成色块。
abstract final class CoinPhotoBlur {
  static const int _longEdge = 360;
  static const double _blurSigma = 14;
  static const int _jpegQuality = 55;

  /// 写出模糊 JPEG。失败时抛出异常，避免把清晰原图当成公开图上传。
  static Future<File> writeJpeg({
    required File source,
    required File dest,
  }) async {
    final bytes = await source.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('金币图片无法生成模糊图');
    }
    final codec = await ui.instantiateImageCodec(bytes);
    ui.Image? sourceImage;
    ui.Image? blurred;
    try {
      final frame = await codec.getNextFrame();
      sourceImage = frame.image;
      final srcWidth = sourceImage.width;
      final srcHeight = sourceImage.height;
      if (srcWidth <= 0 || srcHeight <= 0) {
        throw Exception('金币图片无法生成模糊图');
      }
      final longEdge = srcWidth > srcHeight ? srcWidth : srcHeight;
      final scale = _longEdge / longEdge;
      final dstWidth = (srcWidth * scale).round().clamp(1, _longEdge);
      final dstHeight = (srcHeight * scale).round().clamp(1, _longEdge);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final dst = Rect.fromLTWH(0, 0, dstWidth.toDouble(), dstHeight.toDouble());
      canvas.saveLayer(
        dst,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: _blurSigma,
            sigmaY: _blurSigma,
          ),
      );
      canvas.drawImageRect(
        sourceImage,
        Rect.fromLTWH(0, 0, srcWidth.toDouble(), srcHeight.toDouble()),
        dst,
        Paint(),
      );
      canvas.restore();
      final picture = recorder.endRecording();
      try {
        blurred = await picture.toImage(dstWidth, dstHeight);
      } finally {
        picture.dispose();
      }
      final png = await blurred.toByteData(format: ui.ImageByteFormat.png);
      if (png == null || png.lengthInBytes <= 0) {
        throw Exception('金币图片无法生成模糊图');
      }
      final jpeg = await FlutterImageCompress.compressWithList(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        quality: _jpegQuality,
        minWidth: dstWidth,
        minHeight: dstHeight,
        format: CompressFormat.jpeg,
      );
      if (jpeg.isEmpty) {
        throw Exception('金币图片无法生成模糊图');
      }
      await dest.writeAsBytes(jpeg, flush: true);
      return dest;
    } finally {
      codec.dispose();
      sourceImage?.dispose();
      blurred?.dispose();
    }
  }
}
