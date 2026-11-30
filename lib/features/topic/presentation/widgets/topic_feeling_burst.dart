import 'dart:math' as math;

import 'package:all_flutter0709/features/topic/presentation/widgets/feeling_lcd_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// 长按表态时的弹射层：圆波、液晶计数、往外飞的表情。
class TopicFeelingBurst {
  const TopicFeelingBurst._();

  /// 从 [globalPosition] 开始喷射 [imageAsset]。返回的会话用来跟随手指和结束。
  static TopicFeelingBurstSession? start({
    required BuildContext context,
    required String imageAsset,
    required Offset globalPosition,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || imageAsset.isEmpty) {
      return null;
    }
    final session = TopicFeelingBurstSession._();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        return _TopicFeelingBurstLayer(
          session: session,
          imageAsset: imageAsset,
          initialPosition: globalPosition,
          onFinished: () {
            if (entry.mounted) {
              entry.remove();
            }
          },
        );
      },
    );
    overlay.insert(entry);
    return session;
  }
}

/// 一次长按弹射的控制柄。
class TopicFeelingBurstSession {
  TopicFeelingBurstSession._();

  _TopicFeelingBurstLayerState? _state;

  /// 喷射中心改到手指当前位置。
  void move(Offset globalPosition) => _state?.move(globalPosition);

  /// 停止继续生成。已经飞出的表情会自己飞完。
  void end() => _state?.end();

  /// 本次长按已喷射次数（含大表情），松手前可读。
  int get comboCount => _state?.comboCount ?? 0;
}

class _FlyingEmoji {
  _FlyingEmoji({
    required this.position,
    required this.velocity,
    required this.spin,
    required this.size,
    required this.life,
    required this.giant,
  });

  Offset position;
  Offset velocity;
  final double spin;
  final double size;
  final double life;
  final bool giant;
  double age = 0;
  double rotation = 0;
}

class _TopicFeelingBurstLayer extends StatefulWidget {
  const _TopicFeelingBurstLayer({
    required this.session,
    required this.imageAsset,
    required this.initialPosition,
    required this.onFinished,
  });

  final TopicFeelingBurstSession session;
  final String imageAsset;
  final Offset initialPosition;
  final VoidCallback onFinished;

  @override
  State<_TopicFeelingBurstLayer> createState() =>
      _TopicFeelingBurstLayerState();
}

class _TopicFeelingBurstLayerState extends State<_TopicFeelingBurstLayer>
    with SingleTickerProviderStateMixin {
  static const _spawnInterval = 0.05;
  static const _giantInterval = 0.5;
  static const _maxAlive = 24;
  /// 弹射速度、重力等相对原始值的倍率。
  static const _motionScale = 0.75;
  static const _palette = <Color>[
    Color(0xFF2AD4C8),
    Color(0xFF7B5CFF),
    Color(0xFFFF4FA3),
    Color(0xFFFFC107),
    Color(0xFF3D8BFF),
  ];

  final _random = math.Random();
  final List<_FlyingEmoji> _emojiList = <_FlyingEmoji>[];
  late final Ticker _ticker;
  late Offset _center;
  Duration _lastElapsed = Duration.zero;
  double _time = 0;
  double _spawnDebt = 0;
  double _giantDebt = 0;
  double _punch = 0;
  double _shake = 1;
  double _hapticDebt = 0;
  int _count = 0;
  bool _emitting = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _center = widget.initialPosition;
    widget.session._state = this;
    _ticker = createTicker(_onTick)..start();
  }

  /// 手指移动时更新圆心。
  void move(Offset globalPosition) {
    _center = globalPosition;
  }

  /// 松手后不再生成新表情。
  void end() {
    _emitting = false;
  }

  int get comboCount => _count;

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    if (dt <= 0 || dt > 0.05) {
      return;
    }
    _time += dt;
    _punch = math.max(0, _punch - dt * 9);
    _shake = _emitting ? 1 : math.max(0, _shake - dt * 3);
    if (_emitting) {
      _hapticDebt += dt;
      if (_hapticDebt >= 0.09) {
        _hapticDebt = 0;
        HapticFeedback.lightImpact();
      }
    }
    final size = MediaQuery.sizeOf(context);
    if (_emitting && _emojiList.length < _maxAlive) {
      _spawnDebt += dt;
      while (_spawnDebt >= _spawnInterval && _emojiList.length < _maxAlive) {
        _spawnDebt -= _spawnInterval;
        _spawn();
      }
    } else if (!_emitting) {
      _spawnDebt = 0;
    }
    if (_emitting) {
      _giantDebt += dt;
      if (_giantDebt >= _giantInterval) {
        _giantDebt -= _giantInterval;
        _spawn(giant: true);
      }
    } else {
      _giantDebt = 0;
    }
    for (final emoji in _emojiList) {
      emoji.age += dt;
      emoji.velocity =
          emoji.velocity + Offset(0, 920 * _motionScale) * dt;
      emoji.position = emoji.position + emoji.velocity * dt;
      emoji.rotation += emoji.spin * dt;
    }
    _emojiList.removeWhere((emoji) {
      if (emoji.age >= emoji.life) {
        return true;
      }
      final position = emoji.position;
      final margin = emoji.giant ? 160.0 : 80.0;
      return position.dx < -margin ||
          position.dx > size.width + margin ||
          position.dy > size.height + margin ||
          position.dy < -margin;
    });
    if (!_emitting && _emojiList.isEmpty) {
      _finish();
      return;
    }
    setState(() {});
  }

  void _spawn({bool giant = false}) {
    final angle = _random.nextDouble() * math.pi * 2;
    final speed = (360 + _random.nextDouble() * 420) *
        _motionScale *
        (giant ? 0.72 : 1);
    var vx = math.cos(angle) * speed;
    var vy = math.sin(angle) * speed;
    // 屏幕 Y 向下，vy<0 为向上；重力全程向下，纯上抛最吃亏，按仰角补偿初速。
    if (vy < 0) {
      final up = (-vy / speed).clamp(0.0, 1.0);
      final lift = 1.14 + up * up * 0.36;
      vy *= lift;
    }
    final size = (46 + _random.nextDouble() * 18) * (giant ? 2 : 1);
    _emojiList.add(
      _FlyingEmoji(
        position: _center,
        velocity: Offset(vx, vy),
        spin: (_random.nextDouble() - 0.5) * (giant ? 1.4 : 6),
        size: size,
        life: giant ? 1.35 : 0.95 + _random.nextDouble() * 0.45,
        giant: giant,
      ),
    );
    _count += 1;
    _punch = 1;
  }

  /// 大表情弹出时：先拉长，再捏扁，然后回到正圆。
  (double, double) _giantSquash(double age) {
    const duration = 0.46;
    if (age >= duration) {
      return (1, 1);
    }
    final t = age / duration;
    if (t < 0.28) {
      final u = t / 0.28;
      return (_lerp(0.58, 1.52, u), _lerp(1.72, 0.6, u));
    }
    if (t < 0.62) {
      final u = (t - 0.28) / 0.34;
      return (_lerp(1.52, 0.9, u), _lerp(0.6, 1.16, u));
    }
    final u = (t - 0.62) / 0.38;
    return (_lerp(0.9, 1, u), _lerp(1.16, 1, u));
  }

  double _lerp(double begin, double end, double t) {
    return begin + (end - begin) * t.clamp(0.0, 1.0);
  }

  Widget _flyingEmoji(_FlyingEmoji emoji) {
    final squash = emoji.giant ? _giantSquash(emoji.age) : (1.0, 1.0);
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(squash.$1, squash.$2, 1),
      child: Transform.rotate(
        angle: emoji.rotation,
        child: Image.asset(
          widget.imageAsset,
          width: emoji.size,
          height: emoji.size,
          gaplessPlayback: true,
        ),
      ),
    );
  }

  void _finish() {
    if (_finished) {
      return;
    }
    _finished = true;
    _ticker.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onFinished();
      }
    });
  }

  @override
  void dispose() {
    if (widget.session._state == this) {
      widget.session._state = null;
    }
    _ticker.dispose();
    super.dispose();
  }

  Color _ringColor(double phase) {
    final scaled = (phase % 1) * _palette.length;
    final index = scaled.floor() % _palette.length;
    final next = (index + 1) % _palette.length;
    final t = scaled - index;
    final blend = t < 0.7 ? 0.0 : ((t - 0.7) / 0.3);
    final eased = blend * blend * (3 - 2 * blend);
    return Color.lerp(_palette[index], _palette[next], eased)!;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 8;
    final scale = 1 + _punch * 0.55;
    final wobbleAngle = math.sin(_time * 22) * _shake * 8 * math.pi / 180;
    final wobble = Offset(
      math.sin(_time * 27) * _shake * 6,
      math.cos(_time * 19) * _shake * 4,
    );
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _FeelingWavePainter(
                center: _center,
                time: _time,
                visible: _emitting,
                colorAt: _ringColor,
              ),
            ),
          ),
          for (final emoji in _emojiList)
            Positioned(
              left: emoji.position.dx - emoji.size / 2,
              top: emoji.position.dy - emoji.size / 2,
              child: Opacity(
                opacity: emoji.age > emoji.life - 0.22
                    ? ((emoji.life - emoji.age) / 0.22).clamp(0.0, 1.0)
                    : 1,
                child: _flyingEmoji(emoji),
              ),
            ),
          if (_count > 0)
            Positioned(
              top: top,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.translate(
                  offset: wobble,
                  child: Transform.rotate(
                    angle: wobbleAngle,
                    child: Transform.scale(
                      scale: scale,
                      child: FeelingLcdText(label: '$_count'),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeelingWavePainter extends CustomPainter {
  const _FeelingWavePainter({
    required this.center,
    required this.time,
    required this.visible,
    required this.colorAt,
  });

  final Offset center;
  final double time;
  final bool visible;
  final Color Function(double phase) colorAt;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) {
      return;
    }
    // 三层实心色盘由大到小叠绘：连续扩散、无色环间隙（不要用描边圆环）。
    final waves = <({double radius, double alpha, Color color})>[];
    for (var index = 0; index < 3; index++) {
      final phase = (time * 0.7 + index / 3) % 1;
      final radius = 52 + phase * 170;
      final alpha = math.pow(1 - phase, 1.15).toDouble() * 0.82;
      waves.add((
        radius: radius,
        alpha: alpha,
        color: colorAt(time * 0.62 + index * 0.28),
      ));
    }
    waves.sort((a, b) => b.radius.compareTo(a.radius));
    for (final wave in waves) {
      canvas.drawCircle(
        center,
        wave.radius,
        Paint()..color = wave.color.withValues(alpha: wave.alpha),
      );
    }
    canvas.drawCircle(
      center,
      51 + math.sin(time * 6) * 4.5,
      Paint()..color = colorAt(time * 0.62 + 0.55).withValues(alpha: 1),
    );
  }

  @override
  bool shouldRepaint(_FeelingWavePainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.time != time ||
        oldDelegate.visible != visible;
  }
}
