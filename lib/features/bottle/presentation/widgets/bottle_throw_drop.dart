import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_floating_bottle.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:flutter/material.dart';

/// 扔瓶成功后从空中竖直落入海面的瓶子，对照参考视频。
class BottleThrowDrop extends StatelessWidget {
  const BottleThrowDrop({super.key, required this.progress});

  /// 落海进度，0 在空中，1 没入海面。
  final double progress;

  /// 落点相对屏幕宽度，对照参考视频偏画面中间。
  static const double landXFactor = 0.50;

  /// 前段下落，后段入水倾斜。
  static const double fallEnd = 0.72;

  /// 落点瓶子的 left，给随后漂流的第二只瓶子对齐。
  static double landingLeftOf(Size size) {
    return size.width * landXFactor - BottleFloatingBottle.bottleWidth / 2;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final horizon = BottleSeaLayer.horizonOf(size);
    const width = BottleFloatingBottle.bottleWidth;
    const height = BottleFloatingBottle.bottleHeight;
    final left = landingLeftOf(size);
    final startTop = horizon - height * 2.55;
    final landTop = horizon - height * 0.46;
    final sinkTop = horizon - height * 0.16;
    final t = progress.clamp(0.0, 1.0);
    late final double top;
    late final double angle;
    if (t <= fallEnd) {
      final fallT = Curves.easeIn.transform(t / fallEnd);
      top = startTop + (landTop - startTop) * fallT;
      angle = 0.06 * (1 - fallT);
    } else {
      final sinkT = Curves.easeOut.transform((t - fallEnd) / (1 - fallEnd));
      top = landTop + (sinkTop - landTop) * sinkT;
      angle = -0.28 * sinkT;
    }
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: angle,
          child: Image.asset('assets/bottle/bottle.png', fit: BoxFit.contain),
        ),
      ),
    );
  }
}
