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
    this.leadingTimes = false,
  });

  final String label;
  final double fontSize;

  /// 字库没有 x，为 true 时在数字前画一个同笔画、同配色的乘号。
  final bool leadingTimes;

  /// 含描边留白后的宽度，给气泡按字宽拉伸用。
  static double widthOf(
    String label,
    double fontSize, {
    bool leadingTimes = false,
  }) {
    final outline = fontSize * 3.2 / 72;
    final pad = outline + 1;
    return _contentWidth(label, fontSize, leadingTimes: leadingTimes) + pad * 2;
  }

  static double _contentWidth(
    String label,
    double fontSize, {
    required bool leadingTimes,
  }) {
    final text = _measureLabel(label, fontSize).width;
    if (!leadingTimes) {
      return text;
    }
    return _timesSlot(fontSize) + fontSize * 0.2 + text;
  }

  static const _textHeight = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
  );

  @override
  Widget build(BuildContext context) {
    final outline = fontSize * 3.2 / 72;
    final metrics = _measureLabel(label, fontSize);
    final pad = outline + 1;
    final contentWidth = _contentWidth(
      label,
      fontSize,
      leadingTimes: leadingTimes,
    );
    return SizedBox(
      width: contentWidth + pad * 2,
      height: metrics.height + pad * 2,
      child: CustomPaint(
        painter: _FeelingLcdTextPainter(
          label: label,
          fontSize: fontSize,
          pad: pad,
          metrics: metrics,
          leadingTimes: leadingTimes,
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

  /// 小写 x 比数字窄，不占满一个数字的字宽。
  static double _timesSlot(double fontSize) {
    return _measureLabel('0', fontSize).width * 0.68;
  }
}

class _FeelingLcdTextPainter extends CustomPainter {
  const _FeelingLcdTextPainter({
    required this.label,
    required this.fontSize,
    required this.pad,
    required this.metrics,
    required this.leadingTimes,
  });

  final String label;
  final double fontSize;
  final double pad;
  final ({double width, double height}) metrics;
  final bool leadingTimes;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = fontSize * 3.2 / 72;
    final blur = fontSize * 0.45 / 72;
    final origin = Offset(pad, pad);
    final timesWidth = leadingTimes ? FeelingLcdText._timesSlot(fontSize) : 0.0;
    final timesGap = leadingTimes ? fontSize * 0.2 : 0.0;
    final digitOrigin = origin + Offset(timesWidth + timesGap, 0);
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
      final shift = Offset(
        math.cos(angle) * outline,
        math.sin(angle) * outline,
      );
      if (leadingTimes) {
        _paintTimes(
          canvas,
          origin + shift,
          const Color(0xFF2F6BFF),
          timesWidth,
        );
      }
      blue.paint(canvas, digitOrigin + shift);
    }
    if (defaultTargetPlatform != TargetPlatform.android) {
      canvas.restore();
    }
    if (leadingTimes) {
      _paintTimes(canvas, origin, const Color(0xFFFFD84A), timesWidth);
    }
    yellow.paint(canvas, digitOrigin);
    canvas.restore();
  }

  /// 字库没有 x。按数字笔画画一个小写 x，高度只到 x-height，不顶满数字。
  void _paintTimes(Canvas canvas, Offset origin, Color color, double width) {
    final stroke = fontSize * 80 / 1024;
    final height = metrics.height;
    final left = origin.dx + width * 0.22;
    final right = origin.dx + width * 0.78;
    final top = origin.dy + height * 0.46;
    final bottom = origin.dy + height * 0.86;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset(left, top), Offset(right, bottom), paint);
    canvas.drawLine(Offset(right, top), Offset(left, bottom), paint);
  }

  @override
  bool shouldRepaint(_FeelingLcdTextPainter oldDelegate) {
    return oldDelegate.label != label ||
        oldDelegate.fontSize != fontSize ||
        oldDelegate.pad != pad ||
        oldDelegate.leadingTimes != leadingTimes;
  }
}
