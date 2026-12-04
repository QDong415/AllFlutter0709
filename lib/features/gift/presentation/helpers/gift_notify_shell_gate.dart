import 'package:flutter/widgets.dart';

/// 主 Tab 壳是否正处在当前路由。
///
/// 飘窗挂在所有路由之上，用这个信号决定要不要轮询、要不要开播下一条。
/// 壳被二级页、弹窗或底部弹层盖住时为 false。正在播的那条不看这个值。
class GiftNotifyShellGate {
  GiftNotifyShellGate._();

  static final GiftNotifyShellGate instance = GiftNotifyShellGate._();

  /// 根 Navigator 的路由观察者，供 [GiftNotifyShellVisibilityReporter] 订阅。
  static final RouteObserver<ModalRoute<dynamic>> routeObserver =
      RouteObserver<ModalRoute<dynamic>>();

  /// 壳是否是当前路由。
  final ValueNotifier<bool> visibleListenable = ValueNotifier<bool>(false);
  final Set<Object> _coveredBranchSet = <Object>{};
  bool _shellVisible = false;

  /// 当前壳是否可见。
  bool get visible => visibleListenable.value;

  /// 创建一个 Tab 分支观察者，用来感知分支内的弹窗和底部弹层。
  NavigatorObserver createBranchObserver() {
    return _GiftNotifyBranchObserver(this);
  }

  /// 由主 Tab 壳在根路由变化时上报。
  void reportShellVisible(bool visible) {
    _shellVisible = visible;
    _updateVisible();
  }

  /// 主 Tab 壳销毁时清掉旧分支的状态。
  void resetBranches() {
    _coveredBranchSet.clear();
    _updateVisible();
  }

  void _reportBranchCovered(Object branch, bool covered) {
    if (covered) {
      _coveredBranchSet.add(branch);
    } else {
      _coveredBranchSet.remove(branch);
    }
    _updateVisible();
  }

  void _updateVisible() {
    final visible = _shellVisible && _coveredBranchSet.isEmpty;
    if (visibleListenable.value == visible) {
      return;
    }
    visibleListenable.value = visible;
    debugPrint(
      '[GiftNotify] 可轮询=$visible 壳在当前页=$_shellVisible 分支弹层=${_coveredBranchSet.length}',
    );
  }
}

/// 只判断分支 Navigator 的根页面上面是否又压了一层 Route。
class _GiftNotifyBranchObserver extends NavigatorObserver {
  _GiftNotifyBranchObserver(this._gate);

  final GiftNotifyShellGate _gate;
  int _routeCount = 0;

  void _update() {
    _gate._reportBranchCovered(this, _routeCount > 1);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routeCount++;
    _logRoute('push', route);
    _update();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_routeCount > 0) {
      _routeCount--;
    }
    _logRoute('pop', route);
    _update();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_routeCount > 0) {
      _routeCount--;
    }
    _update();
  }

  void _logRoute(String action, Route<dynamic> route) {
    debugPrint(
      '[GiftNotify] 分支$action count=$_routeCount route=${route.settings.name}',
    );
  }
}
