import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:flutter/material.dart';

/// 海面上的捞网动画，素材来自资源包 `pick_net_swing.webp`。
class BottlePickNet extends StatelessWidget {
  const BottlePickNet({super.key});

  /// 资源包捞网动画。
  static const asset = 'assets/bottle/pick_net_swing.webp';

  /// xxhdpi 540x561，按 3x 折成逻辑像素。
  static const double netWidth = 180;
  static const double netHeight = 187;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final horizon = BottleSeaLayer.horizonOf(size);
    // 参考竞品：捞网偏左，网兜一半没入海面。
    final left = size.width * 0.26;
    final top = horizon - netHeight * 0.84;
    return Positioned(
      left: left,
      top: top,
      width: netWidth,
      height: netHeight,
      child: IgnorePointer(
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
