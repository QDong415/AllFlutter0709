import 'dart:async';
import 'dart:io';

import 'package:all_flutter0709/features/gift/presentation/helpers/gift_vap_effect_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_vap_player/flutter_vap_player.dart';

const _playbackWatchdogDuration = Duration(seconds: 30);

/// 应用根部的透明 VAP 播放层，位于所有 Route 之上且不参与触摸命中。
///
/// 空闲时只构建一个空盒子；下载完成后才创建播放器。完成、失败、超时或进入后台
/// 都会释放原生播放器，避免异常状态长期遮住界面或占用解码器。
class GiftVapOverlayHost extends StatefulWidget {
  const GiftVapOverlayHost({super.key});

  @override
  State<GiftVapOverlayHost> createState() => _GiftVapOverlayHostState();
}

class _GiftVapOverlayHostState extends State<GiftVapOverlayHost>
    with WidgetsBindingObserver {
  final GiftVapEffectHelper _effectHelper = GiftVapEffectHelper.instance;

  VapPlayerController? _controller;
  StreamSubscription<VapEvent>? _eventSubscription;
  Timer? _watchdogTimer;
  int? _activeToken;
  int _session = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _effectHelper.playbackRequestListenable.addListener(_onRequestChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRequestChanged());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _effectHelper.cancelAll();
    }
  }

  void _onRequestChanged() {
    if (!mounted) {
      return;
    }
    final request = _effectHelper.currentRequest;
    if (request == null) {
      unawaited(_releasePlayer());
      return;
    }
    if (_activeToken == request.token) {
      return;
    }
    unawaited(_start(request));
  }

  Future<void> _start(GiftVapPlaybackRequest request) async {
    final session = ++_session;
    await _releasePlayer(invalidateSession: false);
    if (!_isCurrent(session, request)) {
      return;
    }

    final controller = VapPlayerController.file(
      request.file,
      options: VapPlayerOptions(
        viewType: Platform.isAndroid
            ? VapViewType.textureView
            : VapViewType.platformView,
        enableOldVersion: true,
        enableFrameEvents: false,
        scaleType: VapScaleType.fitCenter,
        repeatCount: 0,
      ),
    );
    _controller = controller;
    _activeToken = request.token;
    _eventSubscription = controller.events.listen(
      (event) => _onEvent(request.token, event),
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('[GiftVap] 事件通道失败 ${request.item.id}: $error');
        _finish(request.token);
      },
    );
    _watchdogTimer = Timer(_playbackWatchdogDuration, () {
      debugPrint('[GiftVap] 播放超时 ${request.item.id} ${request.item.name}');
      _finish(request.token);
    });
    if (mounted) {
      setState(() {});
    }

    try {
      await controller.initialize();
      if (!_isCurrent(session, request) || _controller != controller) {
        return;
      }
      await controller.play();
    } catch (error) {
      debugPrint('[GiftVap] 播放失败 ${request.item.id}: $error');
      if (_isCurrent(session, request)) {
        _finish(request.token);
      }
    }
  }

  bool _isCurrent(int session, GiftVapPlaybackRequest request) {
    return mounted &&
        session == _session &&
        _effectHelper.currentRequest?.token == request.token;
  }

  void _onEvent(int token, VapEvent event) {
    switch (event) {
      case VapCompletedEvent():
        _finish(token);
      case VapErrorEvent(:final code, :final message):
        debugPrint('[GiftVap] 原生播放错误 code=$code message=$message');
        _finish(token);
      default:
        break;
    }
  }

  void _finish(int token) {
    if (_activeToken != token) {
      return;
    }
    _effectHelper.complete(token);
  }

  Future<void> _releasePlayer({bool invalidateSession = true}) async {
    if (invalidateSession) {
      _session++;
    }
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    final eventSubscription = _eventSubscription;
    _eventSubscription = null;
    final controller = _controller;
    _controller = null;
    _activeToken = null;
    if (mounted && controller != null) {
      setState(() {});
    }
    await eventSubscription?.cancel();
    await controller?.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _effectHelper.playbackRequestListenable.removeListener(_onRequestChanged);
    _effectHelper.cancelAll();
    _watchdogTimer?.cancel();
    unawaited(_eventSubscription?.cancel());
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      ignoring: true,
      child: RepaintBoundary(child: VapPlayer(controller)),
    );
  }
}
