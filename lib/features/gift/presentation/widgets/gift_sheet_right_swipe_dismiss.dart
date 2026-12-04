import 'package:flutter/material.dart';

/// 礼物面板的右滑下沉关闭层。
///
/// 横向滑动交给里面的 [PageView]。滑到第 0 页之后继续向右，
/// 多出来的距离才让面板跟手向下收回。
class GiftSheetRightSwipeDismiss extends StatefulWidget {
  const GiftSheetRightSwipeDismiss({super.key, required this.child});

  final Widget child;

  @override
  State<GiftSheetRightSwipeDismiss> createState() =>
      _GiftSheetRightSwipeDismissState();
}

/// 把第 0 页右侧的越界拖动交给 [GiftSheetRightSwipeDismiss]。
class GiftSheetDismissScope extends InheritedWidget {
  const GiftSheetDismissScope({
    super.key,
    required this.link,
    required super.child,
  });

  final GiftSheetDismissLink link;

  static GiftSheetDismissLink? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<GiftSheetDismissScope>()
        ?.link;
  }

  @override
  bool updateShouldNotify(GiftSheetDismissScope oldWidget) {
    return link != oldWidget.link;
  }
}

/// [GiftSheetTabScrollPhysics] 和关闭层之间的通道。
class GiftSheetDismissLink {
  _GiftSheetRightSwipeDismissState? _state;

  double get progress => _state?.progress ?? 0;

  /// 手指往右为正。返回还应交给页面滚动的剩余位移。
  double applyUserOffset(double offset) {
    return _state?.applyUserOffset(offset) ?? offset;
  }

  /// [ballisticVelocity] 与滚动物理一致：手指往右时为负。
  void settle(double ballisticVelocity) {
    _state?.settle(ballisticVelocity);
  }
}

/// 礼物面板分页的滚动物理。
///
/// 页面还没到第 0 页时，横滑只翻页。已经在第 0 页再往右拖，
/// 这段位移改为面板下沉，不再移动页面。
class GiftSheetTabScrollPhysics extends ScrollPhysics {
  const GiftSheetTabScrollPhysics({super.parent, this.dismiss});

  static const _edgeTolerance = 0.000001;

  final GiftSheetDismissLink? dismiss;

  @override
  GiftSheetTabScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return GiftSheetTabScrollPhysics(
      parent: buildParent(ancestor),
      dismiss: dismiss,
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final link = dismiss;
    if (link == null || offset == 0) {
      return super.applyPhysicsToUserOffset(position, offset);
    }
    // 手指往右时 offset 为正，会把滚动位置往第 0 页推。
    if (offset > 0) {
      if (link.progress > 0) {
        return link.applyUserOffset(offset);
      }
      final room = position.pixels - position.minScrollExtent;
      if (room <= _edgeTolerance) {
        return link.applyUserOffset(offset);
      }
      if (offset > room) {
        link.applyUserOffset(offset - room);
        // 正好停在第 0 页，不让 iOS 的弹性物理把页面再带到负偏移。
        return room;
      }
    } else if (link.progress > 0) {
      return link.applyUserOffset(offset);
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final link = dismiss;
    if (link == null) {
      return super.createBallisticSimulation(position, velocity);
    }
    final atStart = position.pixels <= position.minScrollExtent;
    if (link.progress > 0 || (atStart && velocity < 0)) {
      link.settle(velocity);
      if (position.pixels < position.minScrollExtent) {
        // 防御旧帧已经产生的负偏移：仍保留 PageView 的边界回弹。
        return super.createBallisticSimulation(position, 0);
      }
      return null;
    }
    return super.createBallisticSimulation(position, velocity);
  }
}

class _GiftSheetRightSwipeDismissState extends State<GiftSheetRightSwipeDismiss>
    with SingleTickerProviderStateMixin {
  static const _dismissProgress = 0.35;
  static const _minFlingVelocity = 700.0;
  static const _settleDuration = Duration(milliseconds: 220);

  final GiftSheetDismissLink _link = GiftSheetDismissLink();
  late final AnimationController _dismissController;
  double _dragExtent = 0;
  bool _isClosing = false;

  double get progress => _dismissController.value;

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
    _link._state = this;
    _dismissController = AnimationController(
      vsync: this,
      duration: _settleDuration,
    );
  }

  double applyUserOffset(double offset) {
    if (_isClosing) {
      return 0;
    }
    if (_dismissController.isAnimating) {
      _dismissController.stop();
      _dragExtent = _dismissController.value * _sheetHeight;
    }
    final height = _sheetHeight;
    final previous = _dragExtent;
    _dragExtent = (previous + offset).clamp(0.0, height).toDouble();
    _dismissController.value = _dragExtent / height;
    return offset - (_dragExtent - previous);
  }

  void settle(double ballisticVelocity) {
    if (_isClosing) {
      return;
    }
    final fingerVelocity = -ballisticVelocity;
    final shouldClose =
        fingerVelocity >= _minFlingVelocity ||
        _dismissController.value >= _dismissProgress;
    if (shouldClose && fingerVelocity > -_minFlingVelocity) {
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
    _link._state = null;
    _dismissController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GiftSheetDismissScope(
      link: _link,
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
