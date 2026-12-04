import 'package:all_flutter0709/features/gift/presentation/helpers/gift_notify_shell_gate.dart';
import 'package:flutter/material.dart';

/// 监听主 Tab 壳对应 [ModalRoute] 的 push / pop，上报 [GiftNotifyShellGate]。
///
/// 挂在 [StatefulShellRoute] 的 builder 里，包住 [MainTabScaffold]。
/// 二级页、根 Navigator 上的对话框盖住壳时，Navigator 会回调 [RouteAware.didPushNext]。
class GiftNotifyShellVisibilityReporter extends StatefulWidget {
  const GiftNotifyShellVisibilityReporter({super.key, required this.child});

  final Widget child;

  @override
  State<GiftNotifyShellVisibilityReporter> createState() =>
      _GiftNotifyShellVisibilityReporterState();
}

class _GiftNotifyShellVisibilityReporterState
    extends State<GiftNotifyShellVisibilityReporter>
    with RouteAware {
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route == route) {
      return;
    }
    _unsubscribe();
    _route = route;
    if (route == null) {
      GiftNotifyShellGate.instance.reportShellVisible(false);
      return;
    }
    GiftNotifyShellGate.routeObserver.subscribe(this, route);
    _syncVisibility();
  }

  @override
  void dispose() {
    _unsubscribe();
    GiftNotifyShellGate.instance.reportShellVisible(false);
    GiftNotifyShellGate.instance.resetBranches();
    super.dispose();
  }

  void _unsubscribe() {
    if (_route == null) {
      return;
    }
    GiftNotifyShellGate.routeObserver.unsubscribe(this);
    _route = null;
  }

  void _syncVisibility() {
    final route = _route;
    if (!mounted || route == null) {
      return;
    }
    GiftNotifyShellGate.instance.reportShellVisible(route.isCurrent);
  }

  @override
  void didPush() {
    debugPrint('[GiftNotify] 壳 didPush');
    GiftNotifyShellGate.instance.reportShellVisible(true);
  }

  @override
  void didPopNext() {
    debugPrint('[GiftNotify] 壳 didPopNext');
    GiftNotifyShellGate.instance.reportShellVisible(true);
  }

  @override
  void didPushNext() {
    debugPrint('[GiftNotify] 壳 didPushNext');
    GiftNotifyShellGate.instance.reportShellVisible(false);
  }

  @override
  void didPop() {
    debugPrint('[GiftNotify] 壳 didPop');
    GiftNotifyShellGate.instance.reportShellVisible(false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
