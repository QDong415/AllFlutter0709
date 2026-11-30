import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 长按弹射顶部同款液晶字：DovDigital + 蓝描边 + 黄芯。
class FeelingLcdText extends StatelessWidget {
  const FeelingLcdText({
    super.key,
    required this.label,
    this.fontSize = 72,
  });

  final String label;
  final double fontSize;

  static const _textHeight = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
  );

  @override
  Widget build(BuildContext context) {
    final outline = fontSize * 3.2 / 72;
    final metrics = _measureLabel(label, fontSize);
    final pad = outline + 1;
    return SizedBox(
      width: metrics.width + pad * 2,
      height: metrics.height + pad * 2,
      child: CustomPaint(
        painter: _FeelingLcdTextPainter(
          label: label,
          fontSize: fontSize,
          pad: pad,
          metrics: metrics,
        ),
      ),
    );
  }

  static ({double width, double height}) _measureLabel(
    String label,
    double fontSize,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'DovDigital',
          fontSize: fontSize,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      textHeightBehavior: _textHeight,
    )..layout();
    return (width: painter.width, height: painter.height);
  }
}

class _FeelingLcdTextPainter extends CustomPainter {
  const _FeelingLcdTextPainter({
    required this.label,
    required this.fontSize,
    required this.pad,
    required this.metrics,
  });

  final String label;
  final double fontSize;
  final double pad;
  final ({double width, double height}) metrics;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = fontSize * 3.2 / 72;
    final blur = fontSize * 0.45 / 72;
    final origin = Offset(pad, pad);
    final blueStyle = TextStyle(
      fontFamily: 'DovDigital',
      fontSize: fontSize,
      height: 1,
      color: const Color(0xFF2F6BFF),
    );
    final blue = TextPainter(
      text: TextSpan(text: label, style: blueStyle),
      textDirection: TextDirection.ltr,
      textHeightBehavior: FeelingLcdText._textHeight,
    )..layout(maxWidth: metrics.width);
    final yellow = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'DovDigital',
          fontSize: fontSize,
          height: 1,
          color: const Color(0xFFFFD84A),
        ),
      ),
      textDirection: TextDirection.ltr,
      textHeightBehavior: FeelingLcdText._textHeight,
    )..layout(maxWidth: metrics.width);

    final clip = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.save();
    canvas.clipRect(clip);

    // Android 上 saveLayer+blur 易在字模下方留出黄条，描边环改回直接绘制。
    if (defaultTargetPlatform != TargetPlatform.android) {
      canvas.saveLayer(
        clip,
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      );
    }
    const samples = 20;
    for (var index = 0; index < samples; index++) {
      final angle = index * math.pi * 2 / samples;
      blue.paint(
        canvas,
        origin + Offset(math.cos(angle) * outline, math.sin(angle) * outline),
      );
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      canvas.restore();
    }
    yellow.paint(canvas, origin);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FeelingLcdTextPainter oldDelegate) {
    return oldDelegate.label != label ||
        oldDelegate.fontSize != fontSize ||
        oldDelegate.pad != pad;
  }
}