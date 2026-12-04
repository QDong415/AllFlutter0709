import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:all_flutter0709/app/router/app_router.dart';
import 'package:all_flutter0709/app/theme/app_dimens.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/data/gift_repository.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_notify_shell_gate.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_picture_cache.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_vap_effect_helper.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_user_avatar.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pollIntervalSeconds = 30;
const _pollInterval = Duration(seconds: _pollIntervalSeconds);
const _initialPollDelaySeconds = 1;
const _initialPollDelay = Duration(seconds: _initialPollDelaySeconds);
const _defaultShowDuration = Duration(milliseconds: 5500);
const _exitDuration = Duration(milliseconds: 360);
const _maxPending = 8;
const _cursorKey = 'gift_notify_first_id';

const _maleBackground = Color(0xFFD9EDF7);
const _maleName = Color(0xFF245269);
const _femaleBackground = Color(0xFFF2DEDE);
const _femaleName = Color(0xFF843534);

/// 挂在路由之上的送礼飘窗，对齐主 Tab 顶栏下方。
///
/// 只在主 Tab 壳是当前路由且应用在前台时，按 [_pollInterval] 拉 `gift/notitylist`。
///
/// 必须作为根 [Stack] 的直接子节点，才能盖在 push 出来的页面上。

/** DQ注释：业务逻辑
   1、在首页（回到首页）就轮询，但是能保证轮询最多 30 秒才触发 1 次请求，即使高频 pop 到主页也是最多 30 秒才触发 1 次请求
2、如果请求到了，就放入_pendingModelList存起来，并且看看当前是不是在主页，如果在主页就开始播放第 1 个，如果不在主页，而是在二级界面，就不播放。
3、如果第 2步时不在主页，现在回到了主页，就检查_pendingModelList然后开始播放第 1 个
4、如果第 2步时候再主页，就立刻播放第 1 个飘窗，如果 push 到了二级界面，第  1 个飘窗的动画继续播完，但是播完后不会再播第 2 个（因为 当前不在主页）
5、跟着第 4 步， pop 回到主页， 发现_pendingModelList里还有没播放完的，就继续播放下一个
 */
 //以上逻辑有点复杂，导致代码有点复杂，我这样做的目的是怕用户被全屏礼物搞得很烦，尤其是在聊天界面平凡的被特效礼物挡住输入框
class GiftNotifyBanner extends StatefulWidget {
  const GiftNotifyBanner({super.key});

  @override
  State<GiftNotifyBanner> createState() => _GiftNotifyBannerState();
}

class _GiftNotifyBannerState extends State<GiftNotifyBanner>
    with WidgetsBindingObserver {
  final GiftRepository _repository = const GiftRepository();
  final GiftVapEffectHelper _effectHelper = GiftVapEffectHelper.instance;
  final List<_GiftNotifyPendingItem> _pendingItemList =
      <_GiftNotifyPendingItem>[];

  Timer? _initialPollTimer;
  Timer? _pollTimer;
  Timer? _holdTimer;
  GiftNotifyModel? _showingModel;
  _GiftNotifyPendingItem? _activeItem;
  int? _firstId;
  int _showToken = 0;
  int _showingToken = 0;
  bool _leaving = false;
  bool _shellVisible = false;
  bool _foreground = true;
  bool _appliedForeground = true;
  bool _active = false;
  bool _pollInFlight = false;
  bool _initialPollReady = false;
  bool _cursorReady = false;
  bool _activeBannerStarted = false;
  bool _activeBannerDone = false;
  bool _activeEffectDone = false;
  DateTime? _lastPollStartedAt;
  Future<void> _cursorWriteQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shellVisible = GiftNotifyShellGate.instance.visible;
    GiftNotifyShellGate.instance.visibleListenable.addListener(_onShellGate);
    unawaited(_loadCursor());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _initialPollTimer = Timer(_initialPollDelay, () {
        _initialPollTimer = null;
        if (!mounted) {
          return;
        }
        _initialPollReady = true;
        _applyActive();
      });
    });
  }

  void _onShellGate() {
    final visible = GiftNotifyShellGate.instance.visible;
    if (!mounted || visible == _shellVisible) {
      return;
    }
    _shellVisible = visible;
    _log('主Tab ${visible ? '可见' : '被盖住'}');
    _applyActive();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (foreground == _foreground) {
      return;
    }
    _foreground = foreground;
    _log(foreground ? '回到前台' : '进入后台');
    _applyActive();
  }

  @override
  void dispose() {
    _active = false;
    GiftNotifyShellGate.instance.visibleListenable.removeListener(_onShellGate);
    WidgetsBinding.instance.removeObserver(this);
    _initialPollTimer?.cancel();
    _pollTimer?.cancel();
    _holdTimer?.cancel();
    _activeItem = null;
    _effectHelper.cancelPlayback();
    super.dispose();
  }

  void _applyActive() {
    final lostForeground = _appliedForeground && !_foreground;
    _appliedForeground = _foreground;
    if (lostForeground) {
      _active = false;
      _pollTimer?.cancel();
      _pollTimer = null;
      _log('进后台收掉当前飘窗 id=${_showingModel?.id}');
      _dropShowing();
      return;
    }

    final next =
        _initialPollReady && _cursorReady && _shellVisible && _foreground;
    if (next == _active) {
      return;
    }
    _active = next;
    _pollTimer?.cancel();
    _pollTimer = null;
    _log(
      _active
          ? '开始轮询与播放 pending=${_pendingIds()}'
          : '暂停轮询，正在播的 id=${_showingModel?.id} 继续 pending=${_pendingIds()}',
    );
    if (!_active) {
      return;
    }
    _scheduleNextPoll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_active) {
        return;
      }
      _pump();
    });
  }

  void _dropShowing() {
    _cancelHold();
    final hadActiveItem = _activeItem != null;
    _activeItem = null;
    _activeBannerStarted = false;
    _activeBannerDone = false;
    _activeEffectDone = false;
    _effectHelper.cancelPlayback();
    if (_showingModel == null && !_leaving && !hadActiveItem) {
      return;
    }
    _showingModel = null;
    _leaving = false;
    if (mounted) {
      setState(() {});
    }
  }

  void _scheduleNextPoll() {
    if (!mounted || !_active) {
      return;
    }
    _pollTimer?.cancel();

    final now = DateTime.now();
    final lastPollStartedAt = _lastPollStartedAt;
    var delay = Duration.zero;
    if (lastPollStartedAt != null) {
      final elapsed = now.difference(lastPollStartedAt);
      if (elapsed.isNegative) {
        // 系统时间回拨时最多等待一个完整周期，避免定时器被卡很久。
        delay = _pollInterval;
      } else if (elapsed < _pollInterval) {
        delay = _pollInterval - elapsed;
      }
    }

    if (delay == Duration.zero) {
      _log('到达轮询间隔，立即请求');
      unawaited(_poll());
      return;
    }
    _log('距上次请求不足 ${_pollIntervalSeconds}s，${delay.inSeconds}s 后再请求');
    _pollTimer = Timer(delay, () {
      _pollTimer = null;
      unawaited(_poll());
    });
  }

  Future<void> _poll() async {
    if (!mounted || !_active) {
      return;
    }
    if (_pollInFlight) {
      return;
    }
    _pollInFlight = true;
    _lastPollStartedAt = DateTime.now();
    _log('请求 gift/notitylist firstId=$_firstId');
    try {
      final notifyModelList = await _repository.fetchNotifyList(
        firstId: _firstId,
      );
      if (!mounted) {
        return;
      }
      _log(
        '请求返回 ${notifyModelList.length} 条 ids=${notifyModelList.map((item) => item.id).toList()}',
      );
      _enqueue(notifyModelList);
      if (_active) {
        _pump();
      } else {
        _log('返回时已离开主Tab，只入队 pending=${_pendingIds()}');
      }
    } catch (error) {
      _log('请求失败 $error');
      // 轮询失败时保持已有队列与游标，等待下一轮。
    } finally {
      _pollInFlight = false;
      if (mounted && _active) {
        _scheduleNextPoll();
      }
    }
  }

  void _enqueue(List<GiftNotifyModel> notifyModelList) {
    var maxId = _firstId ?? 0;
    for (final notifyModel in notifyModelList) {
      if (notifyModel.id > maxId) {
        maxId = notifyModel.id;
      }
      if (notifyModel.id <= 0) {
        continue;
      }
      if (_firstId != null && notifyModel.id <= _firstId!) {
        continue;
      }
      if (_activeItem?.notifyModel.id == notifyModel.id) {
        continue;
      }
      final alreadyPending = _pendingItemList.any(
        (item) => item.notifyModel.id == notifyModel.id,
      );
      if (alreadyPending) {
        continue;
      }
      final pendingItem = _GiftNotifyPendingItem.fromModel(notifyModel);
      if (notifyModel.effectFile.isNotEmpty && pendingItem.resource == null) {
        _log(
          '动效元数据无效，降级普通飘窗 id=${notifyModel.id} '
          'file=${notifyModel.effectFile}',
        );
      }
      _pendingItemList.add(pendingItem);
    }
    if (maxId > (_firstId ?? 0)) {
      _rememberCursor(maxId);
    }
    _sortPending();
    _log('入队后 pending=${_pendingIds()} cursor=$_firstId');
  }

  /// 读本机游标。读完之前不发请求，避免冷启动先按「最近 5 分钟」把旧礼物再拉一次。
  Future<void> _loadCursor() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getInt(_cursorKey) ?? 0;
      if (stored > (_firstId ?? 0)) {
        _firstId = stored;
      }
    } catch (_) {
    } finally {
      _cursorReady = true;
      if (mounted) {
        _applyActive();
      }
    }
  }

  void _rememberCursor(int firstId) {
    if (firstId <= (_firstId ?? 0)) {
      return;
    }
    _firstId = firstId;
    _cursorWriteQueue = _cursorWriteQueue.then((_) => _writeCursor());
  }

  Future<void> _writeCursor() async {
    final firstId = _firstId;
    if (firstId == null || firstId <= 0) {
      return;
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getInt(_cursorKey) ?? 0;
      if (firstId <= stored) {
        return;
      }
      await preferences.setInt(_cursorKey, firstId);
    } catch (_) {}
  }

  void _sortPending() {
    _pendingItemList.sort(
      (a, b) => b.notifyModel.id.compareTo(a.notifyModel.id),
    );
    if (_pendingItemList.length <= _maxPending) {
      return;
    }
    _pendingItemList.removeRange(_maxPending, _pendingItemList.length);
  }

  void _pump({bool rebuildIfIdle = false}) {
    if (!_active || _activeItem != null) {
      if (_pendingItemList.isNotEmpty || _activeItem != null) {
        _log(
          '暂不开下一条 active=$_active showing=${_activeItem?.notifyModel.id} '
          'pending=${_pendingIds()}',
        );
      }
      return;
    }
    if (_pendingItemList.isEmpty) {
      if (rebuildIfIdle) {
        setState(() {});
      }
      return;
    }

    for (var index = 0; index < _pendingItemList.length; index++) {
      final pendingItem = _pendingItemList[index];
      switch (pendingItem.effectState) {
        case _GiftNotifyEffectState.none:
          _pendingItemList.removeAt(index);
          _startBannerOnly(pendingItem);
          return;
        case _GiftNotifyEffectState.waiting:
          pendingItem.effectState = _GiftNotifyEffectState.inspecting;
          unawaited(_inspectEffect(pendingItem));
          return;
        case _GiftNotifyEffectState.inspecting:
          return;
        case _GiftNotifyEffectState.downloading:
          continue;
        case _GiftNotifyEffectState.ready:
          _pendingItemList.removeAt(index);
          _startWithEffect(pendingItem);
          return;
      }
    }

    _log('所有待播礼物都在下载 pending=${_pendingIds()}');
  }

  Future<void> _inspectEffect(_GiftNotifyPendingItem pendingItem) async {
    final resource = pendingItem.resource;
    if (resource == null) {
      return;
    }
    _log(
      '准备动效 id=${pendingItem.notifyModel.id} file=${resource.effectFile}',
    );
    try {
      final result = await _effectHelper.prepare(resource);
      if (!mounted || !_pendingItemList.contains(pendingItem)) {
        return;
      }
      final file = result.file;
      if (file != null) {
        pendingItem.file = file;
        pendingItem.effectState = _GiftNotifyEffectState.ready;
        _log('动效缓存就绪 id=${pendingItem.notifyModel.id}');
        _pump();
        return;
      }

      pendingItem.effectState = _GiftNotifyEffectState.downloading;
      unawaited(_waitForDownload(pendingItem, result.downloadFuture!));
      _log(
        '动效进入下载 id=${pendingItem.notifyModel.id} '
        'file=${resource.effectFile} bytes=${resource.bytes}',
      );
      _pump();
    } catch (error) {
      _removeAfterEffectFailure(pendingItem, error);
    }
  }

  Future<void> _waitForDownload(
    _GiftNotifyPendingItem pendingItem,
    Future<File> downloadFuture,
  ) async {
    try {
      final file = await downloadFuture;
      if (!mounted || !_pendingItemList.contains(pendingItem)) {
        return;
      }
      pendingItem.file = file;
      pendingItem.effectState = _GiftNotifyEffectState.ready;
      _log('动效下载就绪 id=${pendingItem.notifyModel.id}');
      _pump();
    } catch (error) {
      _removeAfterEffectFailure(pendingItem, error);
    }
  }

  void _removeAfterEffectFailure(
    _GiftNotifyPendingItem pendingItem,
    Object error,
  ) {
    if (!mounted || !_pendingItemList.remove(pendingItem)) {
      return;
    }
    _log('动效下载失败，移除 id=${pendingItem.notifyModel.id} error=$error');
    _pump(rebuildIfIdle: true);
  }

  void _startBannerOnly(_GiftNotifyPendingItem pendingItem) {
    _activeItem = pendingItem;
    _activeBannerStarted = false;
    _activeBannerDone = false;
    _activeEffectDone = true;
    _log(
      '开始普通飘窗 id=${pendingItem.notifyModel.id} '
      '剩余 pending=${_pendingIds()}',
    );
    _showBanner(pendingItem.notifyModel, _defaultShowDuration);
  }

  void _startWithEffect(_GiftNotifyPendingItem pendingItem) {
    final resource = pendingItem.resource;
    final file = pendingItem.file;
    if (resource == null || file == null) {
      _startBannerOnly(pendingItem);
      return;
    }

    _activeItem = pendingItem;
    _activeBannerStarted = false;
    _activeBannerDone = false;
    _activeEffectDone = false;
    _log(
      '请求播放动效 id=${pendingItem.notifyModel.id} '
      'file=${resource.effectFile}',
    );
    final accepted = _effectHelper.playNotify(
      resource: resource,
      file: file,
      onStarted: (duration) => _onEffectStarted(pendingItem, duration),
      onCompleted: () => _onEffectCompleted(pendingItem),
      onFailed: () => _onEffectFailed(pendingItem),
    );
    if (!accepted) {
      _log('正式动效通道忙，降级普通飘窗 id=${pendingItem.notifyModel.id}');
      _activeEffectDone = true;
      _showBanner(pendingItem.notifyModel, _defaultShowDuration);
    }
  }

  void _onEffectStarted(
    _GiftNotifyPendingItem pendingItem,
    Duration duration,
  ) {
    if (!mounted || !identical(_activeItem, pendingItem)) {
      return;
    }
    _log(
      '动效开始 id=${pendingItem.notifyModel.id} '
      'duration=${duration.inMilliseconds}ms',
    );
    // 有动效时不按估算时长收飘窗，等播放器真正完成后再开始退场。
    _showBanner(pendingItem.notifyModel);
  }

  void _onEffectCompleted(_GiftNotifyPendingItem pendingItem) {
    if (!mounted || !identical(_activeItem, pendingItem)) {
      return;
    }
    _activeEffectDone = true;
    _log('动效完成 id=${pendingItem.notifyModel.id}');
    if (!_activeBannerStarted) {
      if (!_active) {
        _activeItem = null;
        _activeBannerStarted = false;
        pendingItem.effectState = _GiftNotifyEffectState.none;
        _pendingItemList.insert(0, pendingItem);
        return;
      }
      _showBanner(pendingItem.notifyModel, _defaultShowDuration);
    } else {
      _beginBannerExit();
    }
    _finishActiveIfReady();
  }

  void _onEffectFailed(_GiftNotifyPendingItem pendingItem) {
    if (!mounted || !identical(_activeItem, pendingItem)) {
      return;
    }
    _activeEffectDone = true;
    _log('动效播放失败，保留顶部飘窗 id=${pendingItem.notifyModel.id}');
    if (!_activeBannerStarted) {
      if (!_active) {
        _activeItem = null;
        _activeBannerStarted = false;
        pendingItem.effectState = _GiftNotifyEffectState.none;
        _pendingItemList.insert(0, pendingItem);
        return;
      }
      _showBanner(pendingItem.notifyModel, _defaultShowDuration);
    } else {
      _beginBannerExit();
    }
    _finishActiveIfReady();
  }

  void _showBanner(GiftNotifyModel notifyModel, [Duration? leaveDelay]) {
    _activeBannerStarted = true;
    final token = ++_showToken;
    setState(() {
      _showingModel = notifyModel;
      _showingToken = token;
      _leaving = false;
    });
    _holdTimer?.cancel();
    _holdTimer = null;
    if (leaveDelay == null) {
      return;
    }
    _holdTimer = Timer(leaveDelay, () {
      if (!mounted || token != _showToken) {
        return;
      }
      _beginBannerExit();
    });
  }

  void _beginBannerExit() {
    if (!mounted || _showingModel == null || _leaving) {
      return;
    }
    _holdTimer?.cancel();
    _holdTimer = null;
    setState(() => _leaving = true);
  }

  void _finishShowing() {
    if (!mounted || _showingToken != _showToken) {
      return;
    }
    setState(() {
      _showingModel = null;
      _leaving = false;
    });
    _activeBannerDone = true;
    _log('顶部飘窗结束 id=${_activeItem?.notifyModel.id}');
    _finishActiveIfReady();
  }

  void _finishActiveIfReady() {
    if (!_activeBannerDone || !_activeEffectDone) {
      return;
    }
    _log('一条礼物全部结束 id=${_activeItem?.notifyModel.id}');
    _activeItem = null;
    _activeBannerStarted = false;
    _activeBannerDone = false;
    _activeEffectDone = false;
    _pump(rebuildIfIdle: true);
  }

  // 联调日志，确认后删除。控制台过滤 GiftNotify。
  void _log(String message) {
    debugPrint('[GiftNotify] $message');
  }

  String _pendingIds() {
    return _pendingItemList
        .map((item) => item.notifyModel.id)
        .toList()
        .toString();
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _showToken++;
  }

  void _openReceiver(GiftNotifyModel notifyModel) {
    final navigatorContext = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appRouterProvider).routerDelegate.navigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) {
      return;
    }
    openUserDetailPage(
      navigatorContext,
      userId: notifyModel.toUserId,
      name: notifyModel.toName,
      avatar: notifyModel.toAvatar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifyModel = _showingModel;
    if (notifyModel == null) {
      return const SizedBox.shrink();
    }
    return Positioned(
      top: MediaQuery.paddingOf(context).top + AppDimens.toolbarHeight + 8,
      left: 10,
      right: 10,
      child: _GiftNotifyCard(
        key: ValueKey<int>(notifyModel.id),
        notifyModel: notifyModel,
        leaving: _leaving,
        onTap: () => _openReceiver(notifyModel),
        onDismissed: _finishShowing,
      ),
    );
  }
}

enum _GiftNotifyEffectState { none, waiting, inspecting, downloading, ready }

/// 一条待播礼物及其动效准备状态。
class _GiftNotifyPendingItem {
  _GiftNotifyPendingItem({
    required this.notifyModel,
    required this.resource,
    required this.effectState,
  });

  factory _GiftNotifyPendingItem.fromModel(GiftNotifyModel notifyModel) {
    final effectFile = notifyModel.effectFile.trim();
    final effectMd5 = notifyModel.effectMd5.trim().toLowerCase();
    final metadataValid =
        effectFile.isNotEmpty &&
        notifyModel.effectBytes > 0 &&
        RegExp(r'^[a-f0-9]{32}$').hasMatch(effectMd5);
    if (!metadataValid) {
      return _GiftNotifyPendingItem(
        notifyModel: notifyModel,
        resource: null,
        effectState: _GiftNotifyEffectState.none,
      );
    }
    return _GiftNotifyPendingItem(
      notifyModel: notifyModel,
      resource: GiftVapEffectResource(
        effectFile: effectFile,
        name: notifyModel.title,
        bytes: notifyModel.effectBytes,
        md5: effectMd5,
      ),
      effectState: _GiftNotifyEffectState.waiting,
    );
  }

  final GiftNotifyModel notifyModel;
  final GiftVapEffectResource? resource;
  _GiftNotifyEffectState effectState;
  File? file;
}

/// 一条飘窗：条带文案 + 右侧礼物略高出条带，停留时缓动浮动。
class _GiftNotifyCard extends StatefulWidget {
  const _GiftNotifyCard({
    super.key,
    required this.notifyModel,
    required this.leaving,
    required this.onTap,
    required this.onDismissed,
  });

  final GiftNotifyModel notifyModel;
  final bool leaving;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  @override
  State<_GiftNotifyCard> createState() => _GiftNotifyCardState();
}

class _GiftNotifyCardState extends State<_GiftNotifyCard>
    with TickerProviderStateMixin {
  static const _cardHeight = 92.0;
  static const _barHeight = 52.0;

  /// 礼物图布局宽高固定，蓝条按它的中心对齐。
  static const _giftSize = 88.0;
  static const _giftTop = (_cardHeight - _giftSize) / 2;
  static const _barTop = _giftTop + (_giftSize - _barHeight) / 2;

  /// 上下浮动留在组件高度内部，避免画到外面被父级裁掉。
  static const _floatDistance = 8.0;
  static const _restTop = 16.0;

  late final AnimationController _presenceController;
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _presenceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      reverseDuration: _exitDuration,
    )..forward();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _presenceController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _floatController.repeat();
      } else if (status == AnimationStatus.dismissed && widget.leaving) {
        widget.onDismissed();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _GiftNotifyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.leaving && !oldWidget.leaving) {
      _floatController.stop();
      _presenceController.reverse();
    }
  }

  @override
  void dispose() {
    _presenceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifyModel = widget.notifyModel;
    final male = notifyModel.receiverIsMale;
    final barColor = male ? _maleBackground : _femaleBackground;
    final accent = male ? _maleName : _femaleName;
    final toName = notifyModel.toName;
    final senderName = notifyModel.senderName;
    const radius = BorderRadius.all(Radius.circular(26));
    const barShadow = [
      BoxShadow(
        color: Color(0x28000000),
        blurRadius: 16,
        offset: Offset(0, 6),
        spreadRadius: -4,
      ),
      BoxShadow(color: Color(0x14000000), blurRadius: 5, offset: Offset(0, 2)),
    ];

    final textSpan = TextSpan(
      style: const TextStyle(
        fontSize: 16,
        height: 1.25,
        color: Color(0xFF1F1F1F),
      ),
      children: [
        TextSpan(
          text: toName,
          style: TextStyle(color: accent, fontWeight: FontWeight.w700),
        ),
        const TextSpan(text: ' 收到 '),
        TextSpan(
          text: senderName,
          style: TextStyle(color: accent, fontWeight: FontWeight.w700),
        ),
        TextSpan(text: ' 的${notifyModel.title}'),
      ],
    );

    final card = AnimatedBuilder(
      animation: Listenable.merge([_presenceController, _floatController]),
      builder: (context, child) {
        final entering = !widget.leaving;
        final progress = entering
            ? Curves.easeOutCubic.transform(_presenceController.value)
            : Curves.easeInCubic.transform(_presenceController.value);
        final opacity = entering ? 0.6 + 0.4 * progress : progress;
        final bob =
            math.sin(_floatController.value * math.pi * 2) * _floatDistance;
        final top = entering
            ? _restTop * progress + (_presenceController.isCompleted ? bob : 0)
            : _restTop - (_cardHeight + _restTop) * (1 - progress);
        return SizedBox(
          height: _cardHeight + _restTop * 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: top,
                height: _cardHeight,
                child: Opacity(opacity: opacity, child: child),
              ),
            ],
          ),
        );
      },
      child: SizedBox(
        height: _cardHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              right: _giftSize * 0.5,
              top: _barTop,
              height: _barHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      barColor,
                      Color.lerp(barColor, Colors.white, 0.32)!,
                    ],
                  ),
                  border: Border.all(color: const Color(0x18000000)),
                  boxShadow: barShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: radius,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onTap,
                    borderRadius: radius,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
                      child: Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.35),
                                width: 1.5,
                              ),
                            ),
                            child: GiftUserAvatar(
                              url: notifyModel.toAvatarUrl,
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text.rich(
                              textSpan,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -2,
              top: _giftTop,
              child: _GiftNotifyHero(
                pictureUrl: notifyModel.pictureUrl,
                count: notifyModel.count,
                accent: accent,
                onTap: widget.onTap,
              ),
            ),
          ],
        ),
      ),
    );
    return card;
  }
}

/// 飘窗右侧礼物：尺寸大于条带，带光晕与数量角标。
class _GiftNotifyHero extends StatelessWidget {
  const _GiftNotifyHero({
    required this.pictureUrl,
    required this.count,
    required this.accent,
    required this.onTap,
  });

  final String pictureUrl;
  final int count;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 88.0;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: SizedBox(
        width: size + 8,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: size * 0.82,
              height: size * 0.82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.24),
                    blurRadius: 20,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
            if (pictureUrl.isNotEmpty)
              Transform.scale(
                scale: 1.12,
                child: CachedNetworkImage(
                  imageUrl: pictureUrl,
                  cacheManager: GiftPictureCache.manager,
                  width: size,
                  height: size,
                  fit: BoxFit.contain,
                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  child: Text(
                    'x$count',
                    style: TextStyle(
                      inherit: false,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.05,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
