import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_wave_painter.dart';
import 'package:flutter/material.dart';

/// 漂流瓶海水层。前后景都按同一条浪线裁剪，海平面会跟着视频一起起伏。
class BottleSeaLayer extends StatelessWidget {
  const BottleSeaLayer({
    super.key,
    required this.seaAsset,
    required this.seconds,
    required this.front,
  });

  /// 当前天气对应的海水图。
  final String seaAsset;

  /// 场景已运行秒数，用来推动海浪。
  final double seconds;

  /// 为 true 时绘制前景海水，叠在瓶子和捞网上方。
  final bool front;

  static const double horizonFactor = 0.62;
  static const double amplitudeFactor = 0.0068;
  static const double waveCount = 1.25;
  static const double periodSeconds = 2.4;
  static const double phase = 2.1;

  /// 当前屏幕上的海平面纵坐标。
  static double horizonOf(Size size) => size.height * horizonFactor;

  /// 海浪振幅，随屏幕高度缩放，对照参考视频。
  static double amplitudeOf(Size size) {
    return size.height * amplitudeFactor;
  }

  /// 海浪进度，单位为圈。大约 2.4 秒走完一个起伏。
  static double progressOf(double seconds) {
    return seconds / periodSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final horizon = horizonOf(size);
    final amplitude = amplitudeOf(size);
    final progress = progressOf(seconds);
    final seaImage = Positioned(
      left: 0,
      right: 0,
      top: horizon - amplitude - 2,
      bottom: 0,
      child: Opacity(
        opacity: front ? 0.88 : 1,
        child: Image.asset(
          seaAsset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
    );

    return ClipPath(
      clipper: BottleWaveClipper(
        horizon: horizon,
        progress: progress,
        amplitude: amplitude,
        waveCount: waveCount,
        phase: phase,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          seaImage,
          if (!front)
            Positioned.fill(
              child: CustomPaint(
                painter: _BottleHorizonPainter(
                  horizon: horizon,
                  progress: progress,
                  amplitude: amplitude,
                  waveCount: waveCount,
                  phase: phase,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 海平面亮线，让天空和海水交界更清楚。
class _BottleHorizonPainter extends CustomPainter {
  const _BottleHorizonPainter({
    required this.horizon,
    required this.progress,
    required this.amplitude,
    required this.waveCount,
    required this.phase,
  });

  final double horizon;
  final double progress;
  final double amplitude;
  final double waveCount;
  final double phase;
  static const Color color = Color(0x33FFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(0, horizon - amplitude);
    BottleWavePainter(
      progress: progress,
      color: color,
      amplitude: amplitude,
      waveCount: waveCount,
      phase: phase,
      strokeOnly: true,
    ).paint(canvas, Size(size.width, amplitude * 2 + 4));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BottleHorizonPainter oldDelegate) {
    return oldDelegate.horizon != horizon ||
        oldDelegate.progress != progress ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.waveCount != waveCount ||
        oldDelegate.phase != phase;
  }
}
