import 'package:shared_preferences/shared_preferences.dart';

/// 表态面板「匿名表态」开关；仅本地偏好，重启后仍保留。
abstract final class FeelingAnonymousPreference {
  static const String _storageKey = 'topic_feeling_anonymous';

  static bool? _cached;

  static bool get isLoaded => _cached != null;

  /// 同步读取内存中的值；尚未从 SP 加载过时返回 [defaultValue]（默认不匿名）。
  static bool valueOrDefault([bool defaultValue = false]) {
    return _cached ?? defaultValue;
  }

  /// 启动时用已拿到的 [SharedPreferences] 预热，表态发请求无需再 await。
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

  static Future<void> setEnabled(bool enabled) async {
    _cached = enabled;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_storageKey, enabled);
  }
}
