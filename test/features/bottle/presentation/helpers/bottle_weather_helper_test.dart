import 'dart:math';

import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_weather_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    BottleWeatherPrecipStore.resetMemory();
  });

  test('按时段划分天气，早上和傍晚都是夕阳', () {
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 5),
        precipitated: false,
      ),
      BottleWeather.sun,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 7, 59),
        precipitated: false,
      ),
      BottleWeather.sun,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 8),
        precipitated: false,
      ),
      BottleWeather.fog,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 10, 59),
        precipitated: false,
      ),
      BottleWeather.fog,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 6, 22, 11),
        precipitated: false,
      ),
      BottleWeather.light,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 6, 22, 16, 59),
        precipitated: false,
      ),
      BottleWeather.light,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 17),
        precipitated: false,
      ),
      BottleWeather.sun,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 19, 59),
        precipitated: false,
      ),
      BottleWeather.sun,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 20),
        precipitated: false,
      ),
      BottleWeather.night,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 23, 4, 59),
        precipitated: false,
      ),
      BottleWeather.night,
    );
  });

  test('抽中雨雪时，冬季下雪，其他月份下雨', () {
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 12, 22, 9),
        precipitated: true,
      ),
      BottleWeather.snow,
    );
    expect(
      BottleWeatherHelper.weatherOf(
        time: DateTime(2026, 6, 22, 14),
        precipitated: true,
      ),
      BottleWeather.rain,
    );
  });

  test('同一天同一时段雨雪只抽一次', () async {
    final time = DateTime(2026, 6, 22, 14);
    final first = await BottleWeatherHelper.resolve(
      now: time,
      random: _FixedRandom(0.1),
    );
    expect(first, BottleWeather.rain);

    BottleWeatherPrecipStore.resetMemory();
    final second = await BottleWeatherHelper.resolve(
      now: time,
      random: _FixedRandom(0.9),
    );
    expect(second, BottleWeather.rain);
  });
}

/// 固定随机值，方便断言是否抽中雨雪。
class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final double value;

  @override
  double nextDouble() => value;

  @override
  bool nextBool() => value < 0.5;

  @override
  int nextInt(int max) => 0;
}
