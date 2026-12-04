import 'dart:math' as math;

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/feeling_lcd_text.dart';
import 'package:flutter/material.dart';

/// 表态名称气泡同款：淡入、淡出，表态气泡还会左右摆动，支点在左下角尾巴。
///
/// [nonce] 大于 0 且变化时从头播放。播完后若 [hideWhenIdle] 为 true，则不再占位。
/// [swing] 为 false 时只保留淡入淡出。
class SwingingTooltipBubble extends StatefulWidget {
  const SwingingTooltipBubble({
    super.key,
    required this.nonce,
    required this.label,
    this.hideWhenIdle = false,
    this.swing = true,
    this.lcdLabel = '',
    this.textBeforeLcd = '',
    this.textAfterLcd = '',
    this.onCompleted,
  }) : hint = false;

  const SwingingTooltipBubble.hint({
    super.key,
    required this.nonce,
    this.hideWhenIdle = true,
    this.swing = true,
    this.onCompleted,
  }) : label = '',
       hint = true,
       lcdLabel = '',
       textBeforeLcd = '',
       textAfterLcd = '';

  final int nonce;
  final String label;
  final bool hint;
  final bool hideWhenIdle;
  final bool swing;

  /// 插在普通字中间的液晶数字。空字符串则整句用 [label]。
  final String lcdLabel;
  final String textBeforeLcd;
  final String textAfterLcd;
  final VoidCallback? onCompleted;

  @override
  State<SwingingTooltipBubble> createState() => _SwingingTooltipBubbleState();
}

class _SwingingTooltipBubbleState extends State<SwingingTooltipBubble>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2700);

  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _rotation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);
    _opacity = _fade(_controller);
    _rotation = _wobble(_controller);
    _controller.addStatusListener(_onStatus);
    if (widget.nonce > 0) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(SwingingTooltipBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.nonce > 0 && widget.nonce != oldWidget.nonce) {
      _controller.forward(from: 0);
    } else if (widget.nonce == 0 && oldWidget.nonce > 0) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    final completed = widget.onCompleted;
    if (completed == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        completed();
      }
    });
  }

  Animation<double> _fade(Animation<double> parent) {
    return TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 150,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(1), weight: 2300),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 250,
      ),
    ]).animate(parent);
  }

  Animation<double> _wobble(Animation<double> parent) {
    return TweenSequence<double>([
      _rotationStep(0, -10, 400),
      _rotationStep(-10, 10, 500),
      _rotationStep(10, -8, 500),
      _rotationStep(-8, 7, 500),
      _rotationStep(7, -5, 400),
      _rotationStep(-5, 0, 400),
    ]).animate(parent);
  }

  TweenSequenceItem<double> _rotationStep(
    double beginDegrees,
    double endDegrees,
    double weight,
  ) {
    return TweenSequenceItem<double>(
      tween: Tween<double>(
        begin: beginDegrees * math.pi / 180,
        end: endDegrees * math.pi / 180,
      ).chain(CurveTween(curve: Curves.easeInOutSine)),
      weight: weight,
    );
  }

  Widget get _bubble {
    return _TooltipBubble(
      label: widget.label,
      hint: widget.hint,
      lcdLabel: widget.lcdLabel,
      textBeforeLcd: widget.textBeforeLcd,
      textAfterLcd: widget.textAfterLcd,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.nonce <= 0) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (widget.hideWhenIdle && !_controller.isAnimating) {
          return const SizedBox.shrink();
        }
        return child!;
      },
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: widget.swing
              ? AnimatedBuilder(
                  animation: _rotation,
                  builder: (context, bubble) {
                    return Transform.rotate(
                      angle: _rotation.value,
                      alignment: Alignment.bottomLeft,
                      child: bubble,
                    );
                  },
                  child: RepaintBoundary(child: _bubble),
                )
              : RepaintBoundary(child: _bubble),
        ),
      ),
    );
  }
}

class _TooltipBubble extends StatelessWidget {
  const _TooltipBubble({
    required this.label,
    required this.hint,
    required this.lcdLabel,
    required this.textBeforeLcd,
    required this.textAfterLcd,
  });

  /// 干净图 166×109，按 2 倍显示成 83×54.5。
  static const _assetScale = 2.0;
  static const _imageWidth = 166.0;
  static const _imageHeight = 109.0;
  static const _width = _imageWidth / _assetScale;
  static const _height = _imageHeight / _assetScale;

  /// `.9` 的横向拉伸段是源图像素 55–113，尾巴留在左侧。
  /// 纵向几乎不拉，只取气泡身体中段，避免圆角和尾巴变形。
  static const _centerSlice = Rect.fromLTRB(
    55 / _assetScale,
    35 / _assetScale,
    113 / _assetScale,
    45 / _assetScale,
  );

  /// `.9` 内容区：左 9、上 9、右 9、下 36（给底部尾巴留空）。
  static const _padding = EdgeInsets.fromLTRB(
    9 / _assetScale,
    9 / _assetScale,
    9 / _assetScale,
    36 / _assetScale,
  );

  static const _lightAsset = 'assets/icons/topic/feeling_tooltip_bubble.png';
  static const _darkAsset =
      'assets/icons/topic/feeling_tooltip_bubble_dark.png';

  final String label;
  final bool hint;
  final String lcdLabel;
  final String textBeforeLcd;
  final String textAfterLcd;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;
    final textStyle = DefaultTextStyle.of(context).style.merge(
      TextStyle(
        fontSize: 14,
        height: 1,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.none,
        color: isDark ? Colors.white : const Color(0xFF333333),
      ),
    );
    final span = hint
        ? TextSpan(
            style: textStyle,
            children: [
              TextSpan(
                text: '长按',
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
              ),
              TextSpan(
                text: '冲击波',
                style: TextStyle(color: palette.primary),
              ),
            ],
          )
        : TextSpan(text: label, style: textStyle);
    final lcdFontSize = MediaQuery.textScalerOf(context).scale(21);
    final textWidth = lcdLabel.isEmpty
        ? _measureWidth(context, span)
        : _measureWidth(
                context,
                TextSpan(text: textBeforeLcd, style: textStyle),
              ) +
              FeelingLcdText.widthOf(
                lcdLabel,
                lcdFontSize,
                leadingTimes: true,
              ) +
              _measureWidth(
                context,
                TextSpan(text: textAfterLcd, style: textStyle),
              );
    // 液晶描边和设备字体会有少量额外像素，留足安全边距避免右侧溢出条。
    final width = math.max(_width, textWidth + _padding.horizontal + 16);
    final content = lcdLabel.isEmpty
        ? Text.rich(span, maxLines: 1, softWrap: false)
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                textBeforeLcd,
                maxLines: 1,
                softWrap: false,
                style: textStyle,
              ),
              FeelingLcdText(
                label: lcdLabel,
                fontSize: lcdFontSize,
                leadingTimes: true,
              ),
              Text(
                textAfterLcd,
                maxLines: 1,
                softWrap: false,
                style: textStyle,
              ),
            ],
          );
    return SizedBox(
      width: width,
      height: _height,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              isDark ? _darkAsset : _lightAsset,
              scale: _assetScale,
              centerSlice: _centerSlice,
              fit: BoxFit.fill,
            ),
          ),
          Padding(
            padding: _padding,
            child: Center(child: content),
          ),
        ],
      ),
    );
  }

  double _measureWidth(BuildContext context, InlineSpan span) {
    final painter = TextPainter(
      text: span,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    return painter.width.ceilToDouble();
  }
}
