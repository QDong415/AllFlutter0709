import 'dart:math';

import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 按时段划分的漂流瓶天气档。
enum BottleWeatherSlot {
  /// 早上 5:00-7:59，用夕阳海面。
  morningSun,

  /// 8:00-10:59，默认雾，可随机成雨或雪。
  fog,

  /// 11:00-16:59，默认阳光，可随机成雨或雪。
  dayLight,

  /// 17:00-19:59，夕阳。
  eveningSun,

  /// 20:00-次日 4:59，夜晚。
  night,
}

/// 按客户端本地时间决定漂流瓶天气。雨雪同一天同一时段只抽一次。
class BottleWeatherHelper {
  BottleWeatherHelper._();

  /// 雾和白天阳光时段出现雨雪的概率。
  static const precipChance = 0.30;

  /// 当前时间落在哪一档。
  static BottleWeatherSlot slotOf(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    if (minutes >= 5 * 60 && minutes < 8 * 60) {
      return BottleWeatherSlot.morningSun;
    }
    if (minutes >= 8 * 60 && minutes < 11 * 60) {
      return BottleWeatherSlot.fog;
    }
    if (minutes >= 11 * 60 && minutes < 17 * 60) {
      return BottleWeatherSlot.dayLight;
    }
    if (minutes >= 17 * 60 && minutes < 20 * 60) {
      return BottleWeatherSlot.eveningSun;
    }
    return BottleWeatherSlot.night;
  }

  /// 这一档是否可能随机成雨或雪。
  static bool slotMayPrecipitate(BottleWeatherSlot slot) {
    return slot == BottleWeatherSlot.fog || slot == BottleWeatherSlot.dayLight;
  }

  /// 12 月到 2 月下雪，其他月份下雨。
  static BottleWeather precipWeatherOf(DateTime time) {
    final month = time.month;
    if (month == 12 || month == 1 || month == 2) {
      return BottleWeather.snow;
    }
    return BottleWeather.rain;
  }

  /// 结合时段和是否抽中雨雪，得到最终天气。
  static BottleWeather weatherOf({
    required DateTime time,
    required bool precipitated,
  }) {
    switch (slotOf(time)) {
      case BottleWeatherSlot.morningSun:
      case BottleWeatherSlot.eveningSun:
        return BottleWeather.sun;
      case BottleWeatherSlot.fog:
        return precipitated ? precipWeatherOf(time) : BottleWeather.fog;
      case BottleWeatherSlot.dayLight:
        return precipitated ? precipWeatherOf(time) : BottleWeather.light;
      case BottleWeatherSlot.night:
        return BottleWeather.night;
    }
  }

  /// 进入漂流瓶页时计算天气。雨雪结果写入本地，同一天同一时段保持不变。
  static Future<BottleWeather> resolve({
    DateTime? now,
    Random? random,
    SharedPreferences? preferences,
  }) async {
    final time = now ?? DateTime.now();
    final slot = slotOf(time);
    var precipitated = false;
    if (slotMayPrecipitate(slot)) {
      precipitated = await BottleWeatherPrecipStore.precipitatedOf(
        time: time,
        slot: slot,
        random: random,
        preferences: preferences,
      );
    }
    return weatherOf(time: time, precipitated: precipitated);
  }
}

/// 记住当天某一时段是否抽中雨雪。
class BottleWeatherPrecipStore {
  BottleWeatherPrecipStore._();

  static final Map<String, bool> _memoryMap = <String, bool>{};

  /// 测试用：清掉内存缓存。
  static void resetMemory() {
    _memoryMap.clear();
  }

  /// 同一天同一时段只抽一次。
  static Future<bool> precipitatedOf({
    required DateTime time,
    required BottleWeatherSlot slot,
    Random? random,
    SharedPreferences? preferences,
  }) async {
    final key = storageKey(time: time, slot: slot);
    final cached = _memoryMap[key];
    if (cached != null) {
      return cached;
    }
    final prefs = preferences ?? await SharedPreferences.getInstance();
    if (prefs.containsKey(key)) {
      final stored = prefs.getBool(key) ?? false;
      _memoryMap[key] = stored;
      return stored;
    }
    final hit =
        (random ?? Random()).nextDouble() < BottleWeatherHelper.precipChance;
    _memoryMap[key] = hit;
    await prefs.setBool(key, hit);
    return hit;
  }

  /// 本地存储 key：日期 + 时段。
  static String storageKey({
    required DateTime time,
    required BottleWeatherSlot slot,
  }) {
    final year = time.year.toString().padLeft(4, '0');
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return 'bottle_weather_precip_$year$month${day}_${slot.name}';
  }
}
