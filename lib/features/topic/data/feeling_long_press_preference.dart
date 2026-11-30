import 'package:shared_preferences/shared_preferences.dart';

/// 用户是否在表态胶囊上长按并弹出过冲击波。记成 true 后不再改回。
abstract final class FeelingLongPressPreference {
  static const String _storageKey = 'topic_feeling_long_pressed';

  static bool? _cached;

  static bool get isLoaded => _cached != null;

  /// 尚未从 SP 加载时视为还没长按过。
  static bool get hasLongPressed => _cached ?? false;

  /// 启动时用已拿到的 [SharedPreferences] 预热。
  static void bootstrap(SharedPreferences preferences) {
    _cached = preferences.getBool(_storageKey) ?? false;
  }

  static Future<bool> load() async {
    if (_cached != null) {
      return _cached!;
    }
    final preferences = await SharedPreferences.getInstance();
    bootstrap(preferences);
    return _cached!;
  }

  /// 冲击波出现时调用。已经是 true 时不再写存储。
  static Future<void> markLongPressed() async {
    if (_cached == true) {
      return;
    }
    _cached = true;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_storageKey, true);
  }
}
