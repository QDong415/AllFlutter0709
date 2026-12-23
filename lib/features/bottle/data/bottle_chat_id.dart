/// 匿名漂流瓶会话 id：`bottle_{bid}_{对方userid}`。
///
/// 只用于本地分组和路由，发送时 `targetid` 仍用解析出的真实用户 id。
class BottleChatId {
  BottleChatId._();

  static const _prefix = 'bottle_';

  /// 是否为匿名漂流瓶会话。
  static bool isBottle(String conversationId) {
    return parse(conversationId) != null;
  }

  /// 拼出当前用户视角下的会话 id。
  static String build({required int bid, required String peerUserId}) {
    return '$_prefix${bid}_${peerUserId.trim()}';
  }

  /// 解析会话 id。格式不对时返回 null。
  static BottleChatIdParts? parse(String conversationId) {
    final value = conversationId.trim();
    if (!value.startsWith(_prefix)) {
      return null;
    }
    final partList = value.split('_');
    if (partList.length != 3) {
      return null;
    }
    final bid = int.tryParse(partList[1]) ?? 0;
    final peerUserId = partList[2].trim();
    if (bid <= 0 || peerUserId.isEmpty || int.tryParse(peerUserId) == null) {
      return null;
    }
    return BottleChatIdParts(bid: bid, peerUserId: peerUserId);
  }

  /// 普通私聊原样返回；漂流瓶会话返回对方真实 userid。
  static String peerUserIdOf(String conversationId) {
    return parse(conversationId)?.peerUserId ?? conversationId.trim();
  }
}

/// 从漂流瓶会话 id 解析出的瓶子和对方。
class BottleChatIdParts {
  const BottleChatIdParts({required this.bid, required this.peerUserId});

  /// 瓶子 bid。
  final int bid;

  /// 对方真实 userid。
  final String peerUserId;
}
