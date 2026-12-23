import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:flutter/material.dart';

/// 漂流瓶天空层：渐变底图、太阳、光斑、云和雾。
class BottleSkyBackground extends StatelessWidget {
  const BottleSkyBackground({
    super.key,
    required this.theme,
    required this.seconds,
  });

  /// 当前天气对应的天空素材。
  final BottleWeatherTheme theme;

  /// 场景已运行秒数，用来驱动云层横移。
  final double seconds;

  static const double _designWidth = 375;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = size.width / _designWidth;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          theme.skyAsset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
        if (theme.showSun && theme.sunAsset != null)
          Positioned(
            left: -330 * scale,
            top: -330 * scale,
            width: 720 * scale,
            height: 720 * scale,
            child: Image.asset(theme.sunAsset!, fit: BoxFit.contain),
          ),
        if (theme.showShine && theme.shineAsset != null)
          Positioned(
            left: 76 * scale,
            top: 120 * scale,
            width: 184 * scale,
            height: 221 * scale,
            child: Image.asset(theme.shineAsset!, fit: BoxFit.contain),
          ),
        if (theme.showClouds && theme.cloudAsset != null)
          _BottleCloudStrip(
            asset: theme.cloudAsset!,
            seconds: seconds,
            scale: scale,
            cloudWidth: theme.cloudWidth,
            cloudHeight: theme.cloudHeight,
            cloudTop: theme.cloudTop,
          ),
        if (theme.showFog && theme.fogAsset != null)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: size.height * 0.72,
            child: Image.asset(
              theme.fogAsset!,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
      ],
    );
  }
}

/// 两段云图首尾相接，循环横移。
class _BottleCloudStrip extends StatelessWidget {
  const _BottleCloudStrip({
    required this.asset,
    required this.seconds,
    required this.scale,
    required this.cloudWidth,
    required this.cloudHeight,
    required this.cloudTop,
  });

  final String asset;
  final double seconds;
  final double scale;
  final double cloudWidth;
  final double cloudHeight;
  final double cloudTop;

  @override
  Widget build(BuildContext context) {
    final width = cloudWidth * scale;
    final height = cloudHeight * scale;
    final offset = (seconds * 14) % width;
    return Positioned(
      left: 0,
      right: 0,
      top: cloudTop * scale,
      height: height,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: -offset,
              top: 0,
              width: width,
              height: height,
              child: Image.asset(asset, fit: BoxFit.fill),
            ),
            Positioned(
              left: width - offset,
              top: 0,
              width: width,
              height: height,
              child: Image.asset(asset, fit: BoxFit.fill),
            ),
          ],
        ),
      ),
    );
  }
}
