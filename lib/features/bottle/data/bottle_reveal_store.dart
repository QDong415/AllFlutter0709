import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_reveal_extend.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/user/data/user_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 匿名漂流瓶自我现身的本机状态。只服务 `bottle_` 会话。
class BottleRevealStore extends ChangeNotifier {
  BottleRevealStore._();

  static final BottleRevealStore instance = BottleRevealStore._();

  static const _selfPrefix = 'bottle_reveal_self_';
  static const _peerPrefix = 'bottle_reveal_peer_';
  static const _peerNamePrefix = 'bottle_reveal_peer_name_';
  static const _peerAvatarPrefix = 'bottle_reveal_peer_avatar_';

  static SharedPreferences? _preferences;
  static final Set<String> _selfConversationIdSet = <String>{};
  static final Set<String> _peerConversationIdSet = <String>{};
  static final Map<String, String> _peerNameMap = <String, String>{};
  static final Map<String, String> _peerAvatarMap = <String, String>{};
  static final Set<String> _fetchingConversationIdSet = <String>{};

  /// 启动时把本机现身记录读进内存。普通私聊不会再读这些键。
  static void bootstrap(SharedPreferences preferences) {
    _preferences = preferences;
    _selfConversationIdSet
      ..clear()
      ..addAll(_conversationIdsOf(preferences, _selfPrefix));
    _peerConversationIdSet
      ..clear()
      ..addAll(_conversationIdsOf(preferences, _peerPrefix));
    _peerNameMap
      ..clear()
      ..addAll(_stringMapOf(preferences, _peerNamePrefix));
    _peerAvatarMap
      ..clear()
      ..addAll(_stringMapOf(preferences, _peerAvatarPrefix));
  }

  /// 当前用户是否已在这条匿名瓶会话里现身。
  static bool selfRevealed(String conversationId) {
    if (!BottleChatId.isBottle(conversationId)) {
      return false;
    }
    return _selfConversationIdSet.contains(conversationId.trim());
  }

  /// 对方是否已在这条匿名瓶会话里现身。
  static bool peerRevealed(String conversationId) {
    if (!BottleChatId.isBottle(conversationId)) {
      return false;
    }
    return _peerConversationIdSet.contains(conversationId.trim());
  }

  /// 对方现身并拉到资料后的真实昵称。没有则空。
  static String peerNameOf(String conversationId) {
    if (!BottleChatId.isBottle(conversationId)) {
      return '';
    }
    return _peerNameMap[conversationId.trim()] ?? '';
  }

  /// 对方现身并拉到资料后的真实头像。没有则空。
  static String peerAvatarOf(String conversationId) {
    if (!BottleChatId.isBottle(conversationId)) {
      return '';
    }
    return _peerAvatarMap[conversationId.trim()] ?? '';
  }

  /// 记下自己已在这条会话现身。之后发出的消息会带现身标记。
  static Future<void> markSelfRevealed(String conversationId) async {
    final chatId = conversationId.trim();
    if (!BottleChatId.isBottle(chatId) ||
        _selfConversationIdSet.contains(chatId)) {
      return;
    }
    _selfConversationIdSet.add(chatId);
    final preferences = await _prefs();
    await preferences.setBool('$_selfPrefix$chatId', true);
    instance.notifyListeners();
  }

  /// 从对方发来的消息里识别现身标记，并补拉真实资料。
  static Future<void> ingestIncoming(
    List<ConversationMessage> messageList,
  ) async {
    var changed = false;
    final pendingFetchMap = <String, String>{};
    for (final message in messageList) {
      final chatId = message.conversationId.trim();
      if (!BottleChatId.isBottle(chatId) || message.isSender) {
        continue;
      }
      if (!BottleRevealExtend.hasFlag(message.extend)) {
        continue;
      }
      if (_peerConversationIdSet.add(chatId)) {
        changed = true;
        final preferences = await _prefs();
        await preferences.setBool('$_peerPrefix$chatId', true);
      }
      if (peerAvatarOf(chatId).isEmpty || peerNameOf(chatId).isEmpty) {
        final peerUserId = message.otherUserId.trim().isNotEmpty
            ? message.otherUserId.trim()
            : BottleChatId.peerUserIdOf(chatId);
        if (peerUserId.isNotEmpty) {
          pendingFetchMap[chatId] = peerUserId;
        }
      }
    }
    if (changed) {
      instance.notifyListeners();
    }
    for (final entry in pendingFetchMap.entries) {
      await _fetchPeerProfile(entry.key, entry.value);
    }
  }

  static Future<void> _fetchPeerProfile(
    String conversationId,
    String peerUserId,
  ) async {
    if (_fetchingConversationIdSet.contains(conversationId)) {
      return;
    }
    _fetchingConversationIdSet.add(conversationId);
    try {
      final profileModel = await const UserRepository().getUserProfile(
        toUserId: peerUserId,
      );
      final name = profileModel.name.trim();
      final avatar = profileModel.avatar.trim();
      if (name.isEmpty && avatar.isEmpty) {
        return;
      }
      if (name.isNotEmpty) {
        _peerNameMap[conversationId] = name;
      }
      if (avatar.isNotEmpty) {
        _peerAvatarMap[conversationId] = avatar;
      }
      final preferences = await _prefs();
      if (name.isNotEmpty) {
        await preferences.setString('$_peerNamePrefix$conversationId', name);
      }
      if (avatar.isNotEmpty) {
        await preferences.setString(
          '$_peerAvatarPrefix$conversationId',
          avatar,
        );
      }
      instance.notifyListeners();
    } catch (_) {
      // 娱乐功能：资料没拉到时继续显示匿名头像，下次进会话再试。
    } finally {
      _fetchingConversationIdSet.remove(conversationId);
    }
  }

  static Future<SharedPreferences> _prefs() async {
    return _preferences ?? await SharedPreferences.getInstance();
  }

  static Set<String> _conversationIdsOf(
    SharedPreferences preferences,
    String prefix,
  ) {
    final conversationIdSet = <String>{};
    for (final key in preferences.getKeys()) {
      if (!key.startsWith(prefix)) {
        continue;
      }
      if (preferences.get(key) != true) {
        continue;
      }
      final conversationId = key.substring(prefix.length).trim();
      if (BottleChatId.isBottle(conversationId)) {
        conversationIdSet.add(conversationId);
      }
    }
    return conversationIdSet;
  }

  static Map<String, String> _stringMapOf(
    SharedPreferences preferences,
    String prefix,
  ) {
    final valueMap = <String, String>{};
    for (final key in preferences.getKeys()) {
      if (!key.startsWith(prefix)) {
        continue;
      }
      final conversationId = key.substring(prefix.length).trim();
      final raw = preferences.get(key);
      final value = raw is String ? raw.trim() : '';
      if (BottleChatId.isBottle(conversationId) && value.isNotEmpty) {
        valueMap[conversationId] = value;
      }
    }
    return valueMap;
  }
}
