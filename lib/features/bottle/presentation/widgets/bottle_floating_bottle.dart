import 'dart:math' as math;

import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_wave_painter.dart';
import 'package:flutter/material.dart';

/// 海面上循环漂过的一只瓶子，跟随前景浪起伏并轻微摇摆。
class BottleFloatingBottle extends StatelessWidget {
  const BottleFloatingBottle({
    super.key,
    required this.seconds,
    this.phaseSeconds = 0,
  });

  /// 场景已运行秒数。
  final double seconds;

  /// 循环相位偏移，用来让第二只瓶子错开位置。
  final double phaseSeconds;

  static const double bottleWidth = 32;
  static const double bottleHeight = 75;
  static const double loopSeconds = 10;

  /// 让瓶子出现在指定 left 时，循环动画应处的相位秒数。
  static double phaseSecondsForLeft({
    required double left,
    required double width,
  }) {
    final travel = width + bottleWidth * 2;
    final progress = ((left + bottleWidth) / travel).clamp(0.0, 0.999);
    return progress * loopSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final horizon = BottleSeaLayer.horizonOf(size);
    final travel = size.width + bottleWidth * 2;
    final progress = ((seconds + phaseSeconds) % loopSeconds) / loopSeconds;
    final left = -bottleWidth + travel * progress;
    final waveY = BottleWavePainter.waveY(
      x: left + bottleWidth / 2,
      width: size.width,
      progress: BottleSeaLayer.progressOf(seconds),
      amplitude: BottleSeaLayer.amplitudeOf(size),
      waveCount: BottleSeaLayer.waveCount,
      phase: BottleSeaLayer.phase,
    );
    final bob = math.sin(seconds * 2.2) * 3.2;
    final tilt = math.sin(seconds * 1.7) * 0.16 - 0.28;
    return Positioned(
      left: left,
      top: horizon - bottleHeight * 0.56 + waveY + bob,
      width: bottleWidth,
      height: bottleHeight,
      child: Transform.rotate(
        angle: tilt,
        child: Image.asset('assets/bottle/bottle.png', fit: BoxFit.contain),
      ),
    );
  }
}
