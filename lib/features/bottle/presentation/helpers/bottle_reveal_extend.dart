import 'dart:convert';

/// 匿名漂流瓶消息 extend 里的自我现身标记。
class BottleRevealExtend {
  BottleRevealExtend._();

  static const key = 'bottle_reveal';

  /// 这条消息是否带着现身标记。
  static bool hasFlag(String extend) {
    final map = _decodeMap(extend);
    if (map == null) {
      return false;
    }
    final raw = map[key];
    if (raw is num) {
      return raw != 0;
    }
    final text = raw?.toString().trim() ?? '';
    return text == '1' || text.toLowerCase() == 'true';
  }

  /// 把现身标记写进 extend，并保留原来的其他键。
  static String mergeInto(String extend) {
    final root = _decodeMap(extend) ?? <String, dynamic>{};
    root[key] = 1;
    return jsonEncode(root);
  }

  /// 重写 extend 时，把旧内容里的现身标记带过去。
  static String preserve(String oldExtend, String newExtend) {
    if (!hasFlag(oldExtend)) {
      return newExtend;
    }
    return mergeInto(newExtend);
  }

  static Map<String, dynamic>? _decodeMap(String extend) {
    final raw = extend.trim();
    if (raw.isEmpty) {
      return null;
    }
    try {
      final json = jsonDecode(raw);
      if (json is! Map) {
        return null;
      }
      return Map<String, dynamic>.from(
        json.map((key, value) => MapEntry(key.toString(), value)),
      );
    } catch (_) {
      return null;
    }
  }
}
