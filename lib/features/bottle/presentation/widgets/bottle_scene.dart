import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_floating_bottle.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_net.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sky_background.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_drop.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_wave_painter.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_weather_fx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 漂流瓶核心场景：可切换天气的天空、起伏海水，以及循环漂流的瓶子。
class BottleScene extends StatefulWidget {
  const BottleScene({
    super.key,
    this.weather = BottleWeather.light,
    this.picking = false,
    this.throwing = false,
    this.extraBottle = false,
  });

  /// 当前海面天气。切换时直接换背景，不做过渡。
  final BottleWeather weather;

  /// 为 true 时在瓶子和前景海水之间画出捞网，让海面挡住网兜下半截。
  final bool picking;

  /// 为 true 时播放瓶子从空中落入海面。
  final bool throwing;

  /// 为 true 时海面上再留一只刚扔出去的瓶子，对照参考视频。
  final bool extraBottle;

  @override
  State<BottleScene> createState() => _BottleSceneState();
}

class _BottleSceneState extends State<BottleScene>
    with TickerProviderStateMixin {
  late final Ticker _ticker;
  late final AnimationController _throwController;
  Duration _lastElapsed = Duration.zero;
  double _seconds = 0;
  double? _extraBottlePhaseSeconds;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _throwController = AnimationController(
      vsync: this,
      duration: BottleThrowHelper.dropDuration,
    );
    if (widget.throwing) {
      _throwController.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker(Visibility.of(context));
    _syncExtraBottlePhase();
  }

  @override
  void didUpdateWidget(covariant BottleScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.throwing && !oldWidget.throwing) {
      _throwController.forward(from: 0);
    }
    if (!widget.throwing && oldWidget.throwing) {
      _throwController.stop();
    }
    if (widget.extraBottle && !oldWidget.extraBottle) {
      _extraBottlePhaseSeconds = null;
      _syncExtraBottlePhase();
    }
    if (!widget.extraBottle) {
      _extraBottlePhaseSeconds = null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _throwController.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final delta = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    setState(() {
      _seconds += delta.inMicroseconds / 1e6;
    });
  }

  void _syncTicker(bool visible) {
    if (visible) {
      if (!_ticker.isActive) {
        _lastElapsed = Duration.zero;
        _ticker.start();
      }
      return;
    }
    if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _syncExtraBottlePhase() {
    if (!widget.extraBottle || _extraBottlePhaseSeconds != null) {
      return;
    }
    final size = MediaQuery.sizeOf(context);
    final landingPhase = BottleFloatingBottle.phaseSecondsForLeft(
      left: BottleThrowDrop.landingLeftOf(size),
      width: size.width,
    );
    _extraBottlePhaseSeconds =
        landingPhase - (_seconds % BottleFloatingBottle.loopSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BottleWeatherTheme.of(widget.weather);
    return Stack(
      fit: StackFit.expand,
      children: [
        BottleSkyBackground(theme: theme, seconds: _seconds),
        BottleSeaLayer(
          seaAsset: theme.seaAsset,
          seconds: _seconds,
          front: false,
        ),
        BottleFloatingBottle(seconds: _seconds),
        if (widget.extraBottle)
          BottleFloatingBottle(
            key: const Key('bottle-floating-extra'),
            seconds: _seconds,
            phaseSeconds: _extraBottlePhaseSeconds ?? 0,
          ),
        if (widget.throwing)
          AnimatedBuilder(
            animation: _throwController,
            builder: (context, child) {
              return BottleThrowDrop(
                key: const Key('bottle-throw-drop'),
                progress: _throwController.value,
              );
            },
          ),
        if (widget.picking)
          Positioned.fill(
            child: ClipPath(
              clipper: BottleWaveClipper(
                horizon: BottleSeaLayer.horizonOf(MediaQuery.sizeOf(context)),
                progress: BottleSeaLayer.progressOf(_seconds),
                amplitude: BottleSeaLayer.amplitudeOf(
                  MediaQuery.sizeOf(context),
                ),
                waveCount: BottleSeaLayer.waveCount,
                phase: BottleSeaLayer.phase,
                keepAbove: true,
              ),
              child: const Stack(
                fit: StackFit.expand,
                children: [BottlePickNet(key: Key('bottle-pick-net'))],
              ),
            ),
          ),
        BottleSeaLayer(
          seaAsset: theme.seaAsset,
          seconds: _seconds,
          front: true,
        ),
        BottleWeatherFx(theme: theme, seconds: _seconds),
      ],
    );
  }
}
