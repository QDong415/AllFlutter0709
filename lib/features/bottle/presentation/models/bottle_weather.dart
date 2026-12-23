import 'package:flutter/material.dart';

/// 漂流瓶海面天气。进入页面时按客户端本地时间决定，不做过渡动画。
enum BottleWeather {
  /// 晴朗白天。
  light,

  /// 夕阳。
  sun,

  /// 下雨。
  rain,

  /// 下雪。
  snow,

  /// 起雾。
  fog,

  /// 夜晚。
  night,
}

/// 天气对应的状态栏图标样式。
extension BottleWeatherLabel on BottleWeather {
  /// 浅色天空用深色状态栏图标，夜景用浅色图标。
  bool get darkStatusIcons => this != BottleWeather.night;
}

/// 某一天气下的场景素材和简单动效开关。
class BottleWeatherTheme {
  const BottleWeatherTheme({
    required this.weather,
    required this.skyAsset,
    required this.seaAsset,
    required this.backdropColor,
    this.cloudAsset,
    this.sunAsset,
    this.shineAsset,
    this.fogAsset,
    required this.pickAsset,
    required this.throwAsset,
    this.showSun = false,
    this.showClouds = false,
    this.showShine = false,
    this.showFog = false,
    this.showRain = false,
    this.showSnow = false,
    this.cloudWidth = 642,
    this.cloudHeight = 360,
    this.cloudTop = 164,
  });

  /// 对应的天气类型。
  final BottleWeather weather;

  /// 天空底图。
  final String skyAsset;

  /// 海水底图。
  final String seaAsset;

  /// 图片未铺满时的底色。
  final Color backdropColor;

  /// 云层图，没有则为空。
  final String? cloudAsset;

  /// 太阳光晕图，没有则为空。
  final String? sunAsset;

  /// 阳光光斑图，没有则为空。
  final String? shineAsset;

  /// 雾气遮罩图，没有则为空。
  final String? fogAsset;

  /// 右侧「捞一捞」按钮图。夜景资源包没有对应图，沿用阳光按钮。
  final String pickAsset;

  /// 右侧「扔个瓶子」按钮图。夜景资源包没有对应图，沿用阳光按钮。
  final String throwAsset;

  /// 是否绘制太阳。
  final bool showSun;

  /// 是否绘制云层。
  final bool showClouds;

  /// 是否绘制光斑。
  final bool showShine;

  /// 是否绘制雾气。
  final bool showFog;

  /// 是否绘制雨丝。
  final bool showRain;

  /// 是否绘制雪花。
  final bool showSnow;

  /// 云图设计宽度，单位接近 dp。
  final double cloudWidth;

  /// 云图设计高度。
  final double cloudHeight;

  /// 云图距顶部距离。
  final double cloudTop;

  /// 按天气取场景配置。切换时直接换图，不做过渡。
  static BottleWeatherTheme of(BottleWeather weather) {
    switch (weather) {
      case BottleWeather.light:
        return const BottleWeatherTheme(
          weather: BottleWeather.light,
          skyAsset: 'assets/bottle/sky_light.webp',
          seaAsset: 'assets/bottle/sea_light.webp',
          backdropColor: Color(0xFF4EC4F5),
          cloudAsset: 'assets/bottle/cloud_light.webp',
          sunAsset: 'assets/bottle/sun_light.webp',
          shineAsset: 'assets/bottle/shine_light.png',
          pickAsset: 'assets/bottle/pick_light.png',
          throwAsset: 'assets/bottle/throw_light.png',
          showSun: true,
          showClouds: true,
          showShine: true,
        );
      case BottleWeather.sun:
        return const BottleWeatherTheme(
          weather: BottleWeather.sun,
          skyAsset: 'assets/bottle/weather/sky_sun.webp',
          seaAsset: 'assets/bottle/weather/sea_sun.webp',
          backdropColor: Color(0xFFFFB38A),
          cloudAsset: 'assets/bottle/weather/cloud_sun.webp',
          pickAsset: 'assets/bottle/weather/pick_sun.png',
          throwAsset: 'assets/bottle/weather/throw_sun.png',
          showClouds: true,
          cloudWidth: 850,
          cloudHeight: 296,
          cloudTop: 123,
        );
      case BottleWeather.rain:
        return const BottleWeatherTheme(
          weather: BottleWeather.rain,
          skyAsset: 'assets/bottle/weather/sky_rain.webp',
          seaAsset: 'assets/bottle/weather/sea_rain.webp',
          backdropColor: Color(0xFF6A93B0),
          cloudAsset: 'assets/bottle/weather/cloud_rain.webp',
          pickAsset: 'assets/bottle/weather/pick_rain.png',
          throwAsset: 'assets/bottle/weather/throw_rain.png',
          showClouds: true,
          showRain: true,
          cloudWidth: 499,
          cloudHeight: 364,
          cloudTop: 110,
        );
      case BottleWeather.snow:
        return const BottleWeatherTheme(
          weather: BottleWeather.snow,
          skyAsset: 'assets/bottle/weather/sky_snow.webp',
          seaAsset: 'assets/bottle/weather/sea_snow.webp',
          backdropColor: Color(0xFF9BB6D6),
          cloudAsset: 'assets/bottle/weather/cloud_snow.png',
          pickAsset: 'assets/bottle/weather/pick_snow.png',
          throwAsset: 'assets/bottle/weather/throw_snow.png',
          showClouds: true,
          showSnow: true,
          cloudWidth: 605,
          cloudHeight: 361,
          cloudTop: 170,
        );
      case BottleWeather.fog:
        return const BottleWeatherTheme(
          weather: BottleWeather.fog,
          skyAsset: 'assets/bottle/weather/sky_fog.webp',
          seaAsset: 'assets/bottle/weather/sea_fog.webp',
          backdropColor: Color(0xFF8AADC8),
          cloudAsset: 'assets/bottle/weather/cloud_fog.png',
          fogAsset: 'assets/bottle/weather/fog.png',
          pickAsset: 'assets/bottle/weather/pick_fog.png',
          throwAsset: 'assets/bottle/weather/throw_fog.png',
          showClouds: true,
          showFog: true,
          cloudWidth: 635,
          cloudHeight: 404,
          cloudTop: 170,
        );
      case BottleWeather.night:
        return const BottleWeatherTheme(
          weather: BottleWeather.night,
          skyAsset: 'assets/bottle/weather/sky_night.png',
          seaAsset: 'assets/bottle/weather/sea_night.png',
          backdropColor: Color(0xFF0F345C),
          pickAsset: 'assets/bottle/pick_light.png',
          throwAsset: 'assets/bottle/throw_light.png',
        );
    }
  }
}

/// 当前漂流瓶天气。同步给底栏，用来切换状态栏图标颜色。
final ValueNotifier<BottleWeather> bottlePreviewWeatherNotifier =
    ValueNotifier<BottleWeather>(BottleWeather.light);
