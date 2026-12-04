import 'dart:async';

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/topic/data/feeling_long_press_preference.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_burst.dart';
import 'package:all_flutter0709/shared/widgets/swinging_tooltip_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 动态表态条。一行最多 5 个，不横向滚动。
class TopicFeelingBar extends StatefulWidget {
  const TopicFeelingBar({
    super.key,
    required this.feelingModelList,
    this.animatedFeelingId,
    this.animationNonce = 0,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 0),
    this.onFeelingTap,
    this.onFeelingLongPressEnd,
  });

  /// 要展示的表态。超过 [maxCount] 只显示前面的。
  final List<FeelingModel> feelingModelList;

  /// 本次需要播放回弹动画的表情。
  final String? animatedFeelingId;

  /// 每次选择表情后递增，确保连续选择同一表情也能重新播放。
  final int animationNonce;

  final EdgeInsetsGeometry padding;
  final ValueChanged<FeelingModel>? onFeelingTap;

  /// 长按松手：[comboCount] 为连击数，0 表示未喷射。
  final void Function(FeelingModel feeling, int comboCount)?
  onFeelingLongPressEnd;

  /// 一条动态最多展示的表态个数。
  static const int maxCount = 5;

  @override
  State<TopicFeelingBar> createState() => _TopicFeelingBarState();
}

class _TopicFeelingBarState extends State<TopicFeelingBar> {
  String? _animatedFeelingId;
  int _animationNonce = 0;

  @override
  void didUpdateWidget(TopicFeelingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationNonce == oldWidget.animationNonce) {
      return;
    }
    _animatedFeelingId = widget.animatedFeelingId;
    _animationNonce = widget.animationNonce;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.feelingModelList.isEmpty) {
      return const SizedBox.shrink();
    }

    final count = widget.feelingModelList.length > TopicFeelingBar.maxCount
        ? TopicFeelingBar.maxCount
        : widget.feelingModelList.length;
    final chips = <Widget>[
      for (var index = 0; index < count; index++) ...[
        if (index > 0) const SizedBox(width: 8),
        TopicFeelingTagItemView(
          key: ValueKey(widget.feelingModelList[index].id),
          feelingModel: widget.feelingModelList[index],
          animationNonce:
              widget.feelingModelList[index].id == _animatedFeelingId
              ? _animationNonce
              : 0,
          onTap: widget.onFeelingTap == null
              ? null
              : () => widget.onFeelingTap!(widget.feelingModelList[index]),
          onLongPressEnded: widget.onFeelingLongPressEnd == null
              ? null
              : (combo) => widget.onFeelingLongPressEnd!(
                  widget.feelingModelList[index],
                  combo,
                ),
        ),
      ],
    ];

    return Padding(
      padding: widget.padding,
      child: SizedBox(
        height: 36,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(mainAxisSize: MainAxisSize.min, children: chips),
        ),
      ),
    );
  }
}

/// 单个表态胶囊：循环表情加人数。长按从手指处弹出这个表情。
class TopicFeelingTagItemView extends StatefulWidget {
  const TopicFeelingTagItemView({
    super.key,
    required this.feelingModel,
    this.animationNonce = 0,
    this.onTap,
    this.onLongPressEnded,
  });

  final FeelingModel feelingModel;
  final int animationNonce;
  final VoidCallback? onTap;
  final ValueChanged<int>? onLongPressEnded;

  @override
  State<TopicFeelingTagItemView> createState() =>
      _TopicFeelingTagItemViewState();
}

class _TopicFeelingTagItemViewState extends State<TopicFeelingTagItemView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  TopicFeelingBurstSession? _burst;
  late final Animation<double> _scale;
  int _bubbleNonce = 0;
  int _hintNonce = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: 2.2,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 300,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(2.2), weight: 1800),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 2.2,
          end: 0.92,
        ).chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 400,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.92,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 200,
      ),
    ]).animate(_controller);
    _controller.addStatusListener(_onSelectAnimationStatus);
    if (widget.animationNonce > 0) {
      _bubbleNonce = 1;
      _controller.forward();
    }
  }

  void _onSelectAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    if (FeelingLongPressPreference.hasLongPressed) {
      return;
    }
    setState(() => _hintNonce++);
  }

  void _dismissLongPressHint() {
    _hintNonce = 0;
  }

  /// 名称气泡和放大共用一次播放。[rebuild] 用于手势里主动刷新。
  void _replayBubble({required bool rebuild}) {
    _dismissLongPressHint();
    _bubbleNonce++;
    _controller.forward(from: 0);
    if (rebuild) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(TopicFeelingTagItemView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationNonce > 0 &&
        widget.animationNonce != oldWidget.animationNonce) {
      _replayBubble(rebuild: false);
    } else if (widget.animationNonce == 0 && oldWidget.animationNonce > 0) {
      _controller.stop();
      _controller.value = 0;
      _dismissLongPressHint();
      _bubbleNonce = 0;
    }
  }

  /// 从手指位置开始喷射当前表态的表情。
  void _startBurst(Offset globalPosition) {
    _burst?.end();
    HapticFeedback.mediumImpact();
    _burst = TopicFeelingBurst.start(
      context: context,
      imageAsset: widget.feelingModel.image,
      globalPosition: globalPosition,
    );
    if (_burst == null) {
      return;
    }
    if (_hintNonce != 0) {
      setState(_dismissLongPressHint);
    }
    unawaited(FeelingLongPressPreference.markLongPressed());
  }

  /// 与单击选中后胶囊上的放大、气泡摆动一致（不重复走 [onTap] 表态逻辑）。
  void _playChipSelectAnimation() {
    _replayBubble(rebuild: true);
    HapticFeedback.lightImpact();
  }

  void _endBurst({bool playChipAnimation = false}) {
    final hadBurst = _burst != null;
    final combo = _burst?.comboCount ?? 0;
    _burst?.end();
    _burst = null;
    if (playChipAnimation && hadBurst) {
      _playChipSelectAnimation();
    }
    if (combo > 0) {
      widget.onLongPressEnded?.call(combo);
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onSelectAnimationStatus);
    _burst?.end();
    _burst = null;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF4A4A4A) : const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(18),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        onLongPressStart: (details) => _startBurst(details.globalPosition),
        onLongPressMoveUpdate: (details) =>
            _burst?.move(details.globalPosition),
        onLongPressEnd: (_) => _endBurst(playChipAnimation: true),
        onLongPressCancel: () => _endBurst(playChipAnimation: true),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(width: 24, height: 24),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.feelingModel.count}',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.1,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? palette.secondaryText
                          : const Color(0xFF666666),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: -6,
                top: -66,
                child: SwingingTooltipBubble(
                  nonce: _bubbleNonce,
                  label: widget.feelingModel.displayName,
                ),
              ),
              Positioned(
                left: -6,
                top: -66,
                child: SwingingTooltipBubble.hint(nonce: _hintNonce),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: ScaleTransition(
                  scale: _scale,
                  child: RepaintBoundary(
                    child: Image.asset(
                      widget.feelingModel.image,
                      width: 24,
                      height: 24,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
