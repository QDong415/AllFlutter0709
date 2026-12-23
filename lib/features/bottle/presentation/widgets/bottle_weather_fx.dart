import 'dart:math' as math;

import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:flutter/material.dart';

/// 雨丝或雪花预览层。只服务当前天气，不做天气之间的过渡。
class BottleWeatherFx extends StatelessWidget {
  const BottleWeatherFx({
    super.key,
    required this.theme,
    required this.seconds,
  });

  /// 当前天气。
  final BottleWeatherTheme theme;

  /// 场景已运行秒数。
  final double seconds;

  @override
  Widget build(BuildContext context) {
    if (!theme.showRain && !theme.showSnow) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: CustomPaint(
        painter: _BottleWeatherFxPainter(
          seconds: seconds,
          rain: theme.showRain,
        ),
      ),
    );
  }
}

class _BottleWeatherFxPainter extends CustomPainter {
  const _BottleWeatherFxPainter({required this.seconds, required this.rain});

  final double seconds;
  final bool rain;

  @override
  void paint(Canvas canvas, Size size) {
    if (rain) {
      _paintRain(canvas, size);
      return;
    }
    _paintSnow(canvas, size);
  }

  void _paintRain(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x99E8F4FF)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 42; i++) {
      final seed = i * 37.0;
      final x = (seed * 13 + seconds * 40) % (size.width + 40) - 20;
      final y = (seed * 19 + seconds * 280) % (size.height + 40) - 20;
      canvas.drawLine(Offset(x, y), Offset(x - 6, y + 16), paint);
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xCCFFFFFF);
    for (var i = 0; i < 36; i++) {
      final seed = i * 29.0;
      final drift = math.sin(seconds * 0.8 + i) * 12;
      final x = (seed * 17 + drift) % size.width;
      final y = (seed * 23 + seconds * 36) % (size.height + 20) - 10;
      canvas.drawCircle(Offset(x, y), 1.6 + (i % 3) * 0.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BottleWeatherFxPainter oldDelegate) {
    return oldDelegate.seconds != seconds || oldDelegate.rain != rain;
  }
}
