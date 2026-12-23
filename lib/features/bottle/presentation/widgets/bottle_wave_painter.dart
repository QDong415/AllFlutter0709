import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 海平面正弦波浪。progress 持续增大时，波峰会横向移动。
class BottleWavePainter extends CustomPainter {
  const BottleWavePainter({
    required this.progress,
    required this.color,
    required this.amplitude,
    required this.waveCount,
    required this.phase,
    this.strokeOnly = false,
  });

  /// 动画进度，单位为圈，1 表示走完一个完整周期。
  final double progress;

  /// 波浪填充色或描边色。
  final Color color;

  /// 波峰振幅。
  final double amplitude;

  /// 屏幕宽度内的波数。
  final double waveCount;

  /// 额外相位，用来错开前后两层浪。
  final double phase;

  /// 为 true 时只描海平面亮线，不填充水体。
  final bool strokeOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, waveYAt(0, size.width));
    const step = 4.0;
    for (var x = step; x <= size.width; x += step) {
      path.lineTo(x, waveYAt(x, size.width));
    }
    path.lineTo(size.width, waveYAt(size.width, size.width));
    if (strokeOnly) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..isAntiAlias = true,
      );
      return;
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  double waveYAt(double x, double width) {
    return waveY(
      x: x,
      width: width,
      progress: progress,
      amplitude: amplitude,
      waveCount: waveCount,
      phase: phase,
    );
  }

  /// 计算某一横坐标上的浪高，供瓶子跟随海面起伏。
  static double waveY({
    required double x,
    required double width,
    required double progress,
    required double amplitude,
    required double waveCount,
    required double phase,
  }) {
    final t =
        (x / width) * waveCount * math.pi * 2 + progress * math.pi * 2 + phase;
    return amplitude + math.sin(t) * amplitude;
  }

  @override
  bool shouldRepaint(covariant BottleWavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.waveCount != waveCount ||
        oldDelegate.phase != phase ||
        oldDelegate.strokeOnly != strokeOnly;
  }
}

/// 按前景浪线裁剪。默认保留海面以下，用来盖住瓶子下半截。
/// [keepAbove] 为 true 时反过来只保留浪线以上，用来裁掉捞网入水部分。
class BottleWaveClipper extends CustomClipper<Path> {
  const BottleWaveClipper({
    required this.horizon,
    required this.progress,
    required this.amplitude,
    required this.waveCount,
    required this.phase,
    this.keepAbove = false,
  });

  /// 海平面在父布局中的纵坐标。
  final double horizon;

  /// 动画进度，单位为圈。
  final double progress;

  /// 波峰振幅。
  final double amplitude;

  /// 屏幕宽度内的波数。
  final double waveCount;

  /// 额外相位。
  final double phase;

  /// 为 true 时保留浪线以上区域。
  final bool keepAbove;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(
        0,
        horizon -
            amplitude +
            BottleWavePainter.waveY(
              x: 0,
              width: size.width,
              progress: progress,
              amplitude: amplitude,
              waveCount: waveCount,
              phase: phase,
            ),
      );
    const step = 4.0;
    for (var x = step; x <= size.width; x += step) {
      path.lineTo(
        x,
        horizon -
            amplitude +
            BottleWavePainter.waveY(
              x: x,
              width: size.width,
              progress: progress,
              amplitude: amplitude,
              waveCount: waveCount,
              phase: phase,
            ),
      );
    }
    if (keepAbove) {
      path
        ..lineTo(size.width, 0)
        ..lineTo(0, 0)
        ..close();
    } else {
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
    }
    return path;
  }

  @override
  bool shouldReclip(covariant BottleWaveClipper oldClipper) {
    return oldClipper.horizon != horizon ||
        oldClipper.progress != progress ||
        oldClipper.amplitude != amplitude ||
        oldClipper.waveCount != waveCount ||
        oldClipper.phase != phase ||
        oldClipper.keepAbove != keepAbove;
  }
}
