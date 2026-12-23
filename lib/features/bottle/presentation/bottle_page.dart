import 'dart:async';

import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_pick_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_weather_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_action_buttons.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_pay_dialog.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_result_dialog.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_scene.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_dialog.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';

/// 漂流瓶 Tab 首页。进入时按客户端本地时间决定天气。
class BottlePage extends StatefulWidget {
  const BottlePage({super.key, this.weather});

  /// 测试可传入固定天气。为空时按当前时间计算。
  final BottleWeather? weather;

  @override
  State<BottlePage> createState() => _BottlePageState();
}

class _BottlePageState extends State<BottlePage> with WidgetsBindingObserver {
  late BottleWeather _weather;
  var _pickCount = BottleActionButtons.previewPickCount;
  var _throwCount = BottleActionButtons.previewThrowCount;
  var _needPay = false;
  var _coinCost = 5;
  var _picking = false;
  var _throwing = false;
  var _extraBottle = false;
  var _tabVisible = false;
  Timer? _pickTimer;
  Completer<void>? _pickAnimationCompleter;
  Timer? _throwTimer;
  Completer<void>? _throwAnimationCompleter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _weather = widget.weather ?? _weatherWithoutPrecip(DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _publishWeather(_weather);
      unawaited(_loadQuota());
      unawaited(_refreshWeather());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_tabVisible) {
      unawaited(_refreshWeather());
    }
    _tabVisible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _tabVisible) {
      unawaited(_refreshWeather());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pickTimer?.cancel();
    _throwTimer?.cancel();
    final completer = _pickAnimationCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    final throwCompleter = _throwAnimationCompleter;
    if (throwCompleter != null && !throwCompleter.isCompleted) {
      throwCompleter.complete();
    }
    super.dispose();
  }

  BottleWeather _weatherWithoutPrecip(DateTime time) {
    return BottleWeatherHelper.weatherOf(time: time, precipitated: false);
  }

  void _publishWeather(BottleWeather weather) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (bottlePreviewWeatherNotifier.value != weather) {
        bottlePreviewWeatherNotifier.value = weather;
      }
    });
  }

  Future<void> _refreshWeather() async {
    final overrideWeather = widget.weather;
    if (overrideWeather != null) {
      if (_weather != overrideWeather && mounted) {
        setState(() {
          _weather = overrideWeather;
        });
      }
      _publishWeather(overrideWeather);
      return;
    }
    final weather = await BottleWeatherHelper.resolve();
    if (!mounted) {
      return;
    }
    if (weather == _weather) {
      _publishWeather(weather);
      return;
    }
    setState(() {
      _weather = weather;
    });
    _publishWeather(weather);
  }

  Future<void> _loadQuota() async {
    if (!mounted) {
      return;
    }
    try {
      if (context.currentUserId.isEmpty) {
        return;
      }
      final quotaModel = await BottlePickHelper.loadQuota();
      if (!mounted) {
        return;
      }
      setState(() {
        _applyQuota(quotaModel);
      });
    } catch (_) {}
  }

  Future<void> _onThrowTap() async {
    if (_picking || _throwing) {
      return;
    }
    try {
      if (context.currentUserId.isNotEmpty && _throwCount <= 0) {
        AppToast.show(context, '今日扔瓶次数已用完');
        return;
      }
    } catch (_) {}
    final thrown = await showBottleThrowDialog(context);
    if (!mounted || !thrown) {
      return;
    }
    unawaited(_loadQuota());
    await _playThrowDropAnimation();
  }

  void _applyQuota(BottleQuotaModel quotaModel) {
    _pickCount = quotaModel.pickFreeLeft;
    _throwCount = quotaModel.throwLeft;
    _needPay = quotaModel.pickNeedPay;
    _coinCost = quotaModel.pickCoinCost;
  }

  /// 瓶子从空中落入海面，扔瓶成功和扔回海里都走这段。
  Future<void> _playThrowDropAnimation() async {
    setState(() {
      _throwing = true;
    });
    final completer = Completer<void>();
    _throwAnimationCompleter = completer;
    _throwTimer = Timer(BottleThrowHelper.dropDuration, () {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future;
    _throwTimer = null;
    _throwAnimationCompleter = null;
    if (!mounted) {
      return;
    }
    setState(() {
      _throwing = false;
      _extraBottle = true;
    });
  }

  Future<void> _onPickTap() async {
    if (_picking || _throwing) {
      return;
    }
    var canRequest = false;
    try {
      canRequest = context.ensureLoggedIn();
      if (!canRequest) {
        return;
      }
    } catch (_) {
      canRequest = false;
    }
    var pay = false;
    if (canRequest && _needPay) {
      final confirmed = await showBottlePickPayDialog(
        context,
        coinCost: _coinCost,
      );
      if (!mounted || !confirmed) {
        return;
      }
      pay = true;
    }
    setState(() {
      _picking = true;
    });
    final completer = Completer<void>();
    _pickAnimationCompleter = completer;
    _pickTimer = Timer(BottlePickHelper.animationDuration, () {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    try {
      final resultModel = canRequest
          ? await BottlePickHelper.pick(pay: pay)
          : null;
      await completer.future;
      _pickTimer = null;
      _pickAnimationCompleter = null;
      if (!mounted) {
        return;
      }
      if (resultModel == null) {
        setState(() {
          _picking = false;
        });
        return;
      }
      await BottlePickHelper.syncPaidCoin(context, resultModel);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyQuota(resultModel.quotaModel);
        _picking = false;
      });
      await _handlePickResult(resultModel);
    } catch (error) {
      await completer.future;
      _pickTimer = null;
      _pickAnimationCompleter = null;
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
      });
      final message = HttpClient.instance.describeError(error);
      if (message.contains('今日免费捞瓶次数已用完')) {
        setState(() {
          _needPay = true;
          _pickCount = 0;
        });
        await _pickAfterPayConfirm();
        return;
      }
      AppToast.show(context, message);
    }
  }

  Future<void> _pickAfterPayConfirm() async {
    final confirmed = await showBottlePickPayDialog(
      context,
      coinCost: _coinCost,
    );
    if (!mounted || !confirmed) {
      return;
    }
    setState(() {
      _picking = true;
    });
    try {
      final resultModel = await BottlePickHelper.pick(pay: true);
      if (!mounted) {
        return;
      }
      await BottlePickHelper.syncPaidCoin(context, resultModel);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyQuota(resultModel.quotaModel);
        _picking = false;
      });
      await _handlePickResult(resultModel);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _picking = false;
      });
      AppToast.show(context, HttpClient.instance.describeError(error));
    }
  }

  Future<void> _handlePickResult(BottlePickResultModel resultModel) async {
    while (mounted) {
      if (!mounted) {
        return;
      }
      BottlePickResultModel? repliedModel;
      final reply = await showBottlePickResultDialog(
        context,
        resultModel: resultModel,
        onReply: () async {
          try {
            repliedModel = await BottlePickHelper.reply(resultModel);
          } catch (error) {
            if (mounted) {
              AppToast.show(context, HttpClient.instance.describeError(error));
            }
            rethrow;
          }
          if (!mounted) {
            return;
          }
          try {
            await BottlePickHelper.prepareChat(context, repliedModel!);
          } catch (_) {
            // pull 失败也关弹框进聊天，聊天页打开后再拉。
          }
        },
      );
      if (!mounted) {
        return;
      }
      if (reply) {
        await BottlePickHelper.openChat(
          context,
          repliedModel ?? resultModel,
          syncMessages: false,
        );
        return;
      }
      try {
        final quotaModel = await BottlePickHelper.throwBack(resultModel);
        if (!mounted) {
          return;
        }
        setState(() {
          _applyQuota(quotaModel);
        });
        await _playThrowDropAnimation();
        return;
      } catch (error) {
        if (!mounted) {
          return;
        }
        AppToast.show(context, HttpClient.instance.describeError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BottleWeatherTheme.of(_weather);
    return Scaffold(
      backgroundColor: theme.backdropColor,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          BottleScene(
            weather: _weather,
            picking: _picking,
            throwing: _throwing,
            extraBottle: _extraBottle,
          ),
          BottleActionButtons(
            weather: _weather,
            pickCount: _pickCount,
            throwCount: _throwCount,
            onPickTap: _picking || _throwing ? null : _onPickTap,
            onThrowTap: _picking || _throwing ? null : _onThrowTap,
          ),
        ],
      ),
    );
  }
}
