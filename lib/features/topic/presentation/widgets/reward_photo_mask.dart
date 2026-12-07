import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const Duration _kCycleDuration = Duration(milliseconds: 3896);
const double _kFrostLongEdge = 160;
const double _kFrostBlurSigma = 8;
const double _kHoleOpaqueStop = 0.86;

/// 一张一合的开合量。周期两端只留很短的闭合，中间慢慢张开再合上。
double _peekOpenAmount(double t) {
  final x = t % 1.0;
  const start = 0.035;
  const end = 0.965;
  if (x <= start || x >= end) {
    return 0;
  }
  final u = (x - start) / (end - start);
  return math.sin(u * math.pi);
}

Rect _coverSourceRect(Size source, Size destination) {
  if (source.width <= 0 ||
      source.height <= 0 ||
      destination.width <= 0 ||
      destination.height <= 0) {
    return Offset.zero & source;
  }
  final sourceAspect = source.width / source.height;
  final destinationAspect = destination.width / destination.height;
  if (sourceAspect > destinationAspect) {
    final width = source.height * destinationAspect;
    return Rect.fromLTWH((source.width - width) / 2, 0, width, source.height);
  }
  final height = source.width / destinationAspect;
  return Rect.fromLTWH(0, (source.height - height) / 2, source.width, height);
}

void _drawCover(
  Canvas canvas,
  ui.Image image,
  Rect destination, {
  required FilterQuality quality,
}) {
  canvas.drawImageRect(
    image,
    _coverSourceRect(
      Size(image.width.toDouble(), image.height.toDouble()),
      destination.size,
    ),
    destination,
    Paint()..filterQuality = quality,
  );
}

/// 打赏看照片的蒙版。
///
/// 底层是清晰原图，上面盖一层用小图模糊得到的毛玻璃。
/// [peeking] 为 false 时整张盖住，用在列表；为 true 时每次只在一个随机位置破开小圆。
/// 这个小圆张开再合上之后，下一个才开始。
///
/// 需要有界的宽高。列表建议传缩略图，放大预览再传原图，模糊成本更低。
class RewardPhotoMask extends StatefulWidget {
  /// 用 [image] 同时画清晰原图和毛玻璃蒙版。
  const RewardPhotoMask({
    super.key,
    required this.image,
    this.peeking = false,
    this.holeCount = 4,
    this.borderRadius,
  }) : assert(holeCount >= 1 && holeCount <= 8);

  /// 原图。列表可传缩略图，大图预览传原图。
  final ImageProvider image;

  /// 为 false 时蒙版完整盖住；为 true 时小圆开始一张一合。
  final bool peeking;

  /// 轮流播放的位置个数。同一时间只播放其中一个。
  final int holeCount;

  /// 外轮廓圆角，列表九宫格可与图片圆角一致。
  final BorderRadius? borderRadius;

  @override
  State<RewardPhotoMask> createState() => _RewardPhotoMaskState();
}

class _PeekHole {
  _PeekHole({required this.align, required this.radiusFactor});

  Offset align;
  final double radiusFactor;
}

/// 当前正在播的那一个小圆。绘制时直接读它，不必每帧重建。
class _PeekPlayback {
  int index = 0;
}

class _RewardPhotoMaskState extends State<RewardPhotoMask>
    with SingleTickerProviderStateMixin {
  final math.Random _random = math.Random();
  final List<_PeekHole> _holeList = <_PeekHole>[];
  final _PeekPlayback _playback = _PeekPlayback();
  double _lastProgress = 0;

  late final AnimationController _controller;

  ImageStream? _stream;
  ImageStreamListener? _streamListener;
  ImageProvider? _resolvedProvider;
  ImageConfiguration? _resolvedConfig;

  ui.Image? _sourceImage;
  ui.Image? _frostImage;
  Size? _frostLogicalSize;
  Size? _bakingSize;
  ui.Image? _bakingSource;
  int _bakeGeneration = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _kCycleDuration)
      ..addListener(_onCycleTick);
    _resetHoles();
    _syncPeeking(restart: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(RewardPhotoMask oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      // 先丢掉上一张的清晰图和蒙版，这一帧不能再画出去。
      _sourceImage = null;
      _discardFrost();
      _resolvedProvider = null;
      _resolvedConfig = null;
      _resolveImage();
    }
    if (oldWidget.holeCount != widget.holeCount) {
      _resetHoles();
    }
    if (oldWidget.peeking != widget.peeking) {
      _syncPeeking(restart: true);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onCycleTick);
    _controller.dispose();
    _unbindStream();
    _bakeGeneration++;
    _frostImage?.dispose();
    super.dispose();
  }

  void _resetHoles() {
    final nextList = <_PeekHole>[];
    final count = widget.holeCount;
    while (nextList.length < count) {
      final hole = _PeekHole(
        align: Offset.zero,
        radiusFactor: (0.10 + _random.nextDouble() * 0.05) * 0.66,
      );
      hole.align = _pickAlign(nextList);
      nextList.add(hole);
    }
    _holeList
      ..clear()
      ..addAll(nextList);
    _playback.index = 0;
  }

  Offset _pickAlign(List<_PeekHole> existing, {_PeekHole? except}) {
    final minDistance = (0.92 / math.sqrt(math.max(widget.holeCount, 1))).clamp(
      0.18,
      0.36,
    );
    Offset? fallback;
    for (var attempt = 0; attempt < 16; attempt++) {
      final candidate = Offset(_random.nextDouble(), _random.nextDouble());
      fallback ??= candidate;
      final crowded = existing.any((other) {
        if (identical(other, except)) {
          return false;
        }
        return (other.align - candidate).distance < minDistance;
      });
      if (!crowded) {
        return candidate;
      }
    }
    return fallback ?? const Offset(0.5, 0.5);
  }

  void _syncPeeking({required bool restart}) {
    if (!widget.peeking) {
      _controller.stop();
      _lastProgress = 0;
      _playback.index = 0;
      _controller.value = 0;
      return;
    }
    if (_controller.isAnimating && !restart) {
      return;
    }
    _controller.repeat(min: 0, max: 1);
  }

  void _onCycleTick() {
    if (!widget.peeking) {
      return;
    }
    if (_holeList.isEmpty) {
      return;
    }
    final progress = _controller.value;
    if (_lastProgress > 0.9 && progress < 0.1) {
      final finished = _holeList[_playback.index % _holeList.length];
      _playback.index = (_playback.index + 1) % _holeList.length;
      finished.align = _pickAlign(_holeList, except: finished);
    }
    _lastProgress = progress;
  }

  void _resolveImage() {
    final config = createLocalImageConfiguration(context);
    if (_resolvedProvider == widget.image && _resolvedConfig == config) {
      return;
    }
    _unbindStream();
    _resolvedProvider = widget.image;
    _resolvedConfig = config;
    final stream = widget.image.resolve(config);
    _stream = stream;
    _streamListener = ImageStreamListener(_handleImage, onError: _handleError);
    stream.addListener(_streamListener!);
  }

  void _unbindStream() {
    final listener = _streamListener;
    if (listener != null) {
      _stream?.removeListener(listener);
    }
    _stream = null;
    _streamListener = null;
  }

  void _handleImage(ImageInfo info, bool synchronousCall) {
    if (!mounted || identical(_sourceImage, info.image)) {
      return;
    }
    _sourceImage = info.image;
    _discardFrost();
    // 同步回调发生在本帧 build 之前，直接改字段即可，避免在 build 期间 setState。
    if (synchronousCall) {
      return;
    }
    setState(() {});
  }

  void _handleError(Object exception, StackTrace? stackTrace) {
    if (!mounted || _sourceImage != null) {
      return;
    }
    setState(_discardFrost);
  }

  void _discardFrost() {
    _bakeGeneration++;
    _frostImage?.dispose();
    _frostImage = null;
    _frostLogicalSize = null;
    _bakingSize = null;
    _bakingSource = null;
  }

  void _ensureFrost(Size logicalSize) {
    final source = _sourceImage;
    if (source == null || logicalSize.isEmpty) {
      return;
    }
    final stableSize = Size(
      (logicalSize.width * 2).roundToDouble() / 2,
      (logicalSize.height * 2).roundToDouble() / 2,
    );
    if (stableSize.isEmpty) {
      return;
    }
    if (_frostImage != null &&
        _frostLogicalSize == stableSize &&
        identical(_bakingSource, source)) {
      return;
    }
    if (_bakingSize == stableSize && identical(_bakingSource, source)) {
      return;
    }
    _bakingSize = stableSize;
    _bakingSource = source;
    final generation = _bakeGeneration;
    // 等这一帧画完再烘焙，避免在 build 里占用光栅化、和当前帧互相等待。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _bakeGeneration) {
        return;
      }
      unawaited(_bakeFrost(source, stableSize, generation));
    });
  }

  Future<void> _bakeFrost(
    ui.Image source,
    Size logicalSize,
    int generation,
  ) async {
    final aspect = logicalSize.width / logicalSize.height;
    final longEdge = _kFrostLongEdge;
    final bakeWidth = aspect >= 1 ? longEdge : longEdge * aspect;
    final bakeHeight = aspect >= 1 ? longEdge / aspect : longEdge;
    final pixelWidth = math.max(1, bakeWidth.round());
    final pixelHeight = math.max(1, bakeHeight.round());
    final dest =
        Offset.zero & Size(pixelWidth.toDouble(), pixelHeight.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.saveLayer(
      dest,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: _kFrostBlurSigma,
          sigmaY: _kFrostBlurSigma,
        ),
    );
    _drawCover(canvas, source, dest, quality: FilterQuality.low);
    canvas.restore();
    canvas.drawRect(dest, Paint()..color = const Color(0x38FFFFFF));
    canvas.drawRect(dest, Paint()..color = const Color(0x1A000000));

    final picture = recorder.endRecording();
    ui.Image? baked;
    try {
      baked = await picture.toImage(pixelWidth, pixelHeight);
    } catch (_) {
      baked = null;
    } finally {
      picture.dispose();
    }

    if (!mounted || generation != _bakeGeneration || baked == null) {
      baked?.dispose();
      if (mounted && generation == _bakeGeneration) {
        _bakingSize = null;
      }
      return;
    }

    setState(() {
      _frostImage?.dispose();
      _frostImage = baked;
      _frostLogicalSize = logicalSize;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
              return const SizedBox.shrink();
            }
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            _ensureFrost(size);
            return CustomPaint(
              painter: _RewardPhotoMaskPainter(
                repaint: _controller,
                image: _sourceImage,
                frost: _frostImage,
                holeList: _holeList,
                playback: _playback,
                peeking: widget.peeking,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

/// 把毛玻璃盖在原图上，并按当前周期挖开小圆。
class _RewardPhotoMaskPainter extends CustomPainter {
  _RewardPhotoMaskPainter({
    required Animation<double> repaint,
    required this.image,
    required this.frost,
    required this.holeList,
    required this.playback,
    required this.peeking,
  }) : _repaint = repaint,
       super(repaint: repaint);

  final Animation<double> _repaint;
  final ui.Image? image;
  final ui.Image? frost;
  final List<_PeekHole> holeList;
  final _PeekPlayback playback;
  final bool peeking;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final source = image;
    if (source == null) {
      canvas.drawRect(bounds, Paint()..color = const Color(0xFFE8E8E8));
      return;
    }

    final frostImage = frost;
    if (frostImage != null) {
      canvas.drawImageRect(
        frostImage,
        Offset.zero &
            Size(frostImage.width.toDouble(), frostImage.height.toDouble()),
        bounds,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      // 毛玻璃还没烘焙好时，直接模糊当前这张图，避免先灰一块再出动画。
      canvas.saveLayer(
        bounds,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      );
      _drawCover(canvas, source, bounds, quality: FilterQuality.low);
      canvas.restore();
      canvas.drawRect(bounds, Paint()..color = const Color(0x38FFFFFF));
      canvas.drawRect(bounds, Paint()..color = const Color(0x1A000000));
    }

    if (!peeking) {
      return;
    }

    if (holeList.isEmpty) {
      return;
    }
    final hole = holeList[playback.index % holeList.length];
    final amount = _peekOpenAmount(_repaint.value);
    final shortSide = math.min(size.width, size.height);
    final radius = shortSide * hole.radiusFactor * amount;
    if (amount <= 0.02 || radius < 0.8) {
      return;
    }
    final circle = (center: _centerFor(hole, size), radius: radius);

    canvas.saveLayer(bounds, Paint());
    _drawCover(canvas, source, bounds, quality: FilterQuality.medium);
    canvas.saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn);
    canvas.drawCircle(
      circle.center,
      circle.radius,
      Paint()
        ..shader = ui.Gradient.radial(
          circle.center,
          circle.radius,
          const <Color>[
            Color(0xFFFFFFFF),
            Color(0xFFFFFFFF),
            Color(0x00FFFFFF),
          ],
          const <double>[0, _kHoleOpaqueStop, 1],
        ),
    );
    canvas.restore();
    canvas.restore();
  }

  Offset _centerFor(_PeekHole hole, Size size) {
    final shortSide = math.min(size.width, size.height);
    final maxRadius = shortSide * hole.radiusFactor;
    final insetX = math.min(maxRadius, size.width / 2);
    final insetY = math.min(maxRadius, size.height / 2);
    return Offset(
      insetX + (size.width - insetX * 2) * hole.align.dx,
      insetY + (size.height - insetY * 2) * hole.align.dy,
    );
  }

  @override
  bool shouldRepaint(covariant _RewardPhotoMaskPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.frost != frost ||
        oldDelegate.peeking != peeking ||
        oldDelegate.playback != playback ||
        oldDelegate.holeList != holeList ||
        oldDelegate._repaint != _repaint;
  }
}
