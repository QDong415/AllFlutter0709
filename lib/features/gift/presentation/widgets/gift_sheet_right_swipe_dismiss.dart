import 'package:flutter/material.dart';

/// 礼物面板的右滑下沉关闭层。
///
/// 手指向右移动多少，面板就向下移动多少；纵向列表滚到哪里都能触发。
/// 松手后根据距离和速度决定继续下沉关闭，或者回弹到原位。
class GiftSheetRightSwipeDismiss extends StatefulWidget {
  const GiftSheetRightSwipeDismiss({super.key, required this.child});

  final Widget child;

  @override
  State<GiftSheetRightSwipeDismiss> createState() =>
      _GiftSheetRightSwipeDismissState();
}

class _GiftSheetRightSwipeDismissState extends State<GiftSheetRightSwipeDismiss>
    with SingleTickerProviderStateMixin {
  static const _dismissProgress = 0.35;
  static const _minFlingVelocity = 700.0;
  static const _settleDuration = Duration(milliseconds: 220);

  late final AnimationController _dismissController;
  double _dragExtent = 0;
  bool _isClosing = false;

  double get _sheetHeight {
    final renderObject = context.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      return renderObject.size.height;
    }
    return 1;
  }

  @override
  void initState() {
    super.initState();
    _dismissController = AnimationController(
      vsync: this,
      duration: _settleDuration,
    );
  }

  void _handleDragStart(DragStartDetails details) {
    if (_isClosing) {
      return;
    }
    _dismissController.stop();
    _dragExtent = _dismissController.value * _sheetHeight;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_isClosing) {
      return;
    }
    _dragExtent = (_dragExtent + details.delta.dx)
        .clamp(0.0, _sheetHeight)
        .toDouble();
    _dismissController.value = _dragExtent / _sheetHeight;
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_isClosing) {
      return;
    }
    final velocity = details.velocity.pixelsPerSecond.dx;
    final shouldClose =
        velocity >= _minFlingVelocity ||
        _dismissController.value >= _dismissProgress;
    if (shouldClose && velocity > -_minFlingVelocity) {
      _close();
      return;
    }
    _dragExtent = 0;
    _dismissController.animateBack(
      0,
      duration: _settleDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _handleDragCancel() {
    if (_isClosing) {
      return;
    }
    _dragExtent = 0;
    _dismissController.animateBack(
      0,
      duration: _settleDuration,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _close() async {
    _isClosing = true;
    await _dismissController.animateTo(
      1,
      duration: _settleDuration,
      curve: Curves.easeOutCubic,
    );
    if (!mounted) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) {
      return;
    }
    // 面板已经完全沉到屏幕外，直接拆路由，避免再播放一次纵向退场。
    Navigator.of(context).removeRoute(route);
  }

  @override
  void dispose() {
    _dismissController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: _handleDragStart,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      onHorizontalDragCancel: _handleDragCancel,
      child: AnimatedBuilder(
        animation: _dismissController,
        builder: (context, child) {
          return FractionalTranslation(
            translation: Offset(0, _dismissController.value),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
