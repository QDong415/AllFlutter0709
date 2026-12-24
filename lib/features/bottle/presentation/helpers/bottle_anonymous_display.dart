import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';

/// 匿名漂流瓶会话的展示名和头像。双方都看不到对方真实资料。
class BottleAnonymousDisplay {
  BottleAnonymousDisplay._();

  static const fallbackName = '匿名漂流瓶';

  /// 会话列表和聊天标题用的匿名名。已有匿名名就沿用，否则用占位。
  static String nameOf(String storedName) {
    final name = storedName.trim();
    if (name.startsWith(fallbackName)) {
      return name;
    }
    return fallbackName;
  }

  /// 按对方性别取匿名头像。
  static String avatarOf(int gender) {
    return BottleAnonymousAvatar.assetOf(gender);
  }

  /// 匿名瓶会话不展示真实昵称、头像和备注。
  static bool hidesIdentity(String conversationId) {
    return BottleChatId.isBottle(conversationId);
  }
}
