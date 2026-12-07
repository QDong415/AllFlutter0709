import 'dart:async';
import 'dart:io';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/core/push/chat_push_log.dart';
import 'package:all_flutter0709/features/conversation/data/chat_image_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/chat_video_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/conversation_repository.dart';
import 'package:all_flutter0709/features/conversation/data/remind_unread_store.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_summary.dart';
import 'package:all_flutter0709/features/conversation/presentation/controllers/chat_send_coordinator.dart';
import 'package:all_flutter0709/features/conversation/presentation/controllers/conversation_message_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

final conversationControllerProvider = Provider<ConversationController>((ref) {
  final controller = ConversationController(ref);
  unawaited(controller.initialize());
  ref.onDispose(controller.dispose);
  return controller;
});

class ConversationController extends ChangeNotifier {
  ConversationController(this._ref) {
    _remindUnreadStore = _ref.read(remindUnreadStoreProvider);
    _remindUnreadStore.addListener(_onRemindStoreChanged);
    _sendCoordinator = ChatSendCoordinator(
      repository: _ref.read(conversationRepositoryProvider),
      messageStore: _messageStore,
      refreshConversations: refreshConversations,
    );
  }

  final Ref _ref;
  late final RemindUnreadStore _remindUnreadStore;
  final ConversationMessageStore _messageStore = ConversationMessageStore();
  late final ChatSendCoordinator _sendCoordinator;

  AsyncValue<List<ConversationSummary>> conversationsState =
      const AsyncValue.loading();

  bool _initialized = false;
  bool _syncing = false;
  int _totalUnreadCount = 0;
  int _remindUnreadCount = 0;
  String? _activeConversationId;
  final Map<String, bool> _hasOlderMessageMap = <String, bool>{};
  final Map<String, int> _conversationGenerationMap = <String, int>{};
  final Map<String, Object> _olderLoadTokenMap = <String, Object>{};

  /// 聊天未读 + 赞/评论/粉丝/@我 未读。
  int get totalUnreadCount => _totalUnreadCount + _remindUnreadCount;

  /// 某一类动态提醒的未读数。
  int remindUnreadCount(RemindKind kind) {
    final userId = _ref.read(accountProvider)?.userId ?? '';
    return _remindUnreadStore.countOf(userId: userId, kind: kind);
  }

  AsyncValue<List<ConversationMessage>> messagesStateOf(String conversationId) {
    return _messageStore.stateOf(conversationId);
  }

  /// 监听指定会话的消息，避免会话列表和未读数变化时重建聊天页。
  ValueListenable<AsyncValue<List<ConversationMessage>>> messagesListenableOf(
    String conversationId,
  ) {
    return _messageStore.listenableOf(conversationId);
  }

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    await refreshConversations();
  }

  Future<void> refreshConversations() async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      conversationsState = const AsyncValue.data(<ConversationSummary>[]);
      _totalUnreadCount = 0;
      _remindUnreadCount = 0;
      notifyListeners();
      return;
    }

    if (!conversationsState.hasValue) {
      conversationsState = const AsyncValue.loading();
      notifyListeners();
    }

    try {
      final repository = _ref.read(conversationRepositoryProvider);
      final conversations = await repository.getConversationList(
        account.userId,
      );
      final unreadCount = await repository.getTotalUnreadCount(account.userId);
      conversationsState = AsyncValue.data(conversations);
      _totalUnreadCount = unreadCount;
      _syncRemindUnread(notify: false);
      notifyListeners();
    } catch (error, stackTrace) {
      conversationsState = AsyncValue.error(error, stackTrace);
      notifyListeners();
    }
  }

  void _onRemindStoreChanged() {
    _syncRemindUnread();
  }

  void _syncRemindUnread({bool notify = true}) {
    final userId = _ref.read(accountProvider)?.userId ?? '';
    final count = userId.isEmpty ? 0 : _remindUnreadStore.totalOf(userId);
    if (_remindUnreadCount == count) {
      return;
    }
    _remindUnreadCount = count;
    if (notify) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _remindUnreadStore.removeListener(_onRemindStoreChanged);
    _messageStore.dispose();
    super.dispose();
  }

  Future<void> ensureMessagesLoaded(String conversationId) async {
    final state = messagesStateOf(conversationId);
    if (state is AsyncData<List<ConversationMessage>> &&
        state.value.isNotEmpty) {
      return;
    }
    await refreshMessages(conversationId);
  }

  /// 当前会话是否还有未载入内存的更早消息。
  bool hasOlderMessages(String conversationId) {
    return _hasOlderMessageMap[conversationId] ?? true;
  }

  /// 当前会话是否正在读取历史页。
  bool isLoadingOlderMessages(String conversationId) {
    return _olderLoadTokenMap.containsKey(conversationId);
  }

  Future<void> refreshMessages(String conversationId) async {
    final requestGeneration = _conversationGenerationMap[conversationId] ?? 0;
    final account = _ref.read(accountProvider);
    if (account == null) {
      _messageStore.setState(
        conversationId,
        const AsyncValue.data(<ConversationMessage>[]),
      );
      return;
    }

    final previousState = messagesStateOf(conversationId);
    final hasPreviousData =
        previousState is AsyncData<List<ConversationMessage>>;
    // 只有首次加载才用整页 loading。后台同步、发送完成和标记已读时保留
    // 当前消息，避免列表被 loading 短暂替换后整棵重新挂载而闪烁。
    if (!hasPreviousData) {
      _messageStore.setState(conversationId, const AsyncValue.loading());
    }
    try {
      final repository = _ref.read(conversationRepositoryProvider);
      final page = await repository.getMessagePage(
        account.userId,
        conversationId,
      );
      final imageMessageList = await ChatImageFileStore.withCurrentFiles(
        page.messageList,
      );
      final videoMessageList = await ChatVideoFileStore.withCurrentFiles(
        imageMessageList,
      );
      if ((_conversationGenerationMap[conversationId] ?? 0) !=
          requestGeneration) {
        return;
      }
      // 查询期间可能刚好加载完一页历史；提交前必须重新读当前状态，
      // 不能用查询前的 previousState，否则会把新加载的历史页覆盖掉。
      final latestState = messagesStateOf(conversationId);
      final currentMessageList =
          latestState is AsyncData<List<ConversationMessage>>
          ? latestState.value
          : const <ConversationMessage>[];
      final mergedMessageList = currentMessageList.isEmpty
          ? videoMessageList
          : _mergeMessages(currentMessageList, videoMessageList);
      if (currentMessageList.isEmpty) {
        _hasOlderMessageMap[conversationId] = page.hasOlder;
      }
      _messageStore.setState(
        conversationId,
        AsyncValue.data(mergedMessageList),
      );
    } catch (error, stackTrace) {
      if (!hasPreviousData) {
        _messageStore.setState(
          conversationId,
          AsyncValue.error(error, stackTrace),
        );
      } else {
        ChatPushLog.d('后台刷新消息失败，保留当前列表: $error');
      }
    }
  }

  /// 读取一页更早消息。数据库可先完成，但会等待 [beforeCommit] 后才更新界面。
  Future<void> loadOlderMessages(
    String conversationId, {
    Future<void>? beforeCommit,
  }) async {
    if (!hasOlderMessages(conversationId)) {
      return;
    }
    if (_olderLoadTokenMap.containsKey(conversationId)) {
      return;
    }
    final loadToken = Object();
    _olderLoadTokenMap[conversationId] = loadToken;
    final requestGeneration = _conversationGenerationMap[conversationId] ?? 0;
    try {
      final account = _ref.read(accountProvider);
      final currentState = messagesStateOf(conversationId);
      if (account == null ||
          currentState is! AsyncData<List<ConversationMessage>> ||
          currentState.value.isEmpty) {
        return;
      }
      final oldestMessage = currentState.value.first;
      final oldestLocalId = oldestMessage.localId;
      if (oldestLocalId == null) {
        _hasOlderMessageMap[conversationId] = false;
        return;
      }
      final repository = _ref.read(conversationRepositoryProvider);
      final page = await repository.getMessagePage(
        account.userId,
        conversationId,
        beforeCreateTime: oldestMessage.createTimeSeconds,
        beforeLocalId: oldestLocalId,
      );
      if (beforeCommit != null) {
        await beforeCommit;
      }
      if ((_conversationGenerationMap[conversationId] ?? 0) !=
          requestGeneration) {
        return;
      }
      final latestState = messagesStateOf(conversationId);
      if (latestState is! AsyncData<List<ConversationMessage>>) {
        return;
      }
      final imageMessageList = await ChatImageFileStore.withCurrentFiles(
        page.messageList,
      );
      final videoMessageList = await ChatVideoFileStore.withCurrentFiles(
        imageMessageList,
      );
      if ((_conversationGenerationMap[conversationId] ?? 0) !=
          requestGeneration) {
        return;
      }
      final mergedMessageList = _mergeMessages(
        videoMessageList,
        latestState.value,
      );
      _messageStore.setState(
        conversationId,
        AsyncValue.data(mergedMessageList),
      );
      _hasOlderMessageMap[conversationId] = page.hasOlder;
    } catch (error, stackTrace) {
      ChatPushLog.d('加载更早消息失败: $error');
      ChatPushLog.d('$stackTrace');
    } finally {
      if (identical(_olderLoadTokenMap[conversationId], loadToken)) {
        _olderLoadTokenMap.remove(conversationId);
      }
    }
  }

  Future<void> openConversation(String conversationId) async {
    final requestGeneration = _conversationGenerationMap[conversationId] ?? 0;
    _activeConversationId = conversationId;
    ChatPushLog.d('openConversation: $conversationId');
    await ensureMessagesLoaded(conversationId);
    if ((_conversationGenerationMap[conversationId] ?? 0) !=
        requestGeneration) {
      return;
    }
    final account = _ref.read(accountProvider);
    if (account != null) {
      final repository = _ref.read(conversationRepositoryProvider);
      final state = messagesStateOf(conversationId);
      final messageList = state is AsyncData<List<ConversationMessage>>
          ? state.value
          : const <ConversationMessage>[];
      await repository.ensureLocalVoiceFiles(account.userId, messageList);
      if ((_conversationGenerationMap[conversationId] ?? 0) !=
          requestGeneration) {
        return;
      }
      await refreshMessages(conversationId);
    }
    if ((_conversationGenerationMap[conversationId] ?? 0) !=
        requestGeneration) {
      return;
    }
    await markConversationRead(conversationId);
  }

  void closeConversation(String conversationId) {
    if (_activeConversationId == conversationId) {
      _activeConversationId = null;
      ChatPushLog.d('closeConversation: $conversationId（已清除 active）');
    }
    _messageStore.release(conversationId);
    _hasOlderMessageMap.remove(conversationId);
    _conversationGenerationMap[conversationId] =
        (_conversationGenerationMap[conversationId] ?? 0) + 1;
    _olderLoadTokenMap.remove(conversationId);
  }

  Future<void> markConversationRead(String conversationId) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final repository = _ref.read(conversationRepositoryProvider);
    await repository.markConversationRead(account.userId, conversationId);
    await refreshConversations();
  }

  /// 先清服务端 AI 记忆，成功后再删本地会话。
  Future<void> deleteAiConversation(String conversationId) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    final id = conversationId.trim();
    if (id.isEmpty) {
      throw Exception('参数错误');
    }
    final repository = _ref.read(conversationRepositoryProvider);
    await repository.clearAiChat(id);
    await deleteConversation(id);
  }

  /// 删除本地会话及其消息，并刷新列表与未读数。
  Future<void> deleteConversation(String conversationId) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final id = conversationId.trim();
    if (id.isEmpty) {
      return;
    }

    final repository = _ref.read(conversationRepositoryProvider);
    await repository.deleteConversation(account.userId, id);
    _messageStore.setState(id, const AsyncValue.data(<ConversationMessage>[]));
    if (_activeConversationId == id) {
      _activeConversationId = null;
    }
    await refreshConversations();
  }

  /// 删除单条本地消息并刷新当前会话列表。
  Future<void> deleteMessage({
    required String conversationId,
    required int clientMessageId,
    required int msgId,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final repository = _ref.read(conversationRepositoryProvider);
    await repository.deleteMessage(
      userId: account.userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );

    _messageStore.remove(
      conversationId: conversationId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );
    await refreshConversations();
  }

  /// 撤回自己发出的消息，成功后把当前列表里的那条改成居中提示。
  Future<void> recallMessage({
    required String conversationId,
    required int clientMessageId,
    required int msgId,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    final repository = _ref.read(conversationRepositoryProvider);
    await repository.recallMessage(
      userId: account.userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );

    _messageStore.updateByIdentity(
      conversationId: conversationId,
      clientMessageId: clientMessageId,
      msgId: msgId,
      transform: (message) => message.copyWith(
        messageType: ConversationMessageType.recall,
        content: '',
        filename: '',
        extend: '',
        localFilePath: '',
        uploadProgress: 0,
      ),
    );
    // 重新读库，带上被改成「引用内容已撤回」的那些文字消息。
    await refreshMessages(conversationId);
    await refreshConversations();
  }

  Future<void> syncMessagesFromServer() async {
    if (_syncing) {
      ChatPushLog.d('syncMessagesFromServer 跳过：已在同步中');
      return;
    }

    final account = _ref.read(accountProvider);
    if (account == null) {
      ChatPushLog.d('syncMessagesFromServer 跳过：未登录');
      return;
    }

    _syncing = true;
    ChatPushLog.d(
      'syncMessagesFromServer 开始 userId=${account.userId} '
      'activeConversationId=$_activeConversationId',
    );
    try {
      final repository = _ref.read(conversationRepositoryProvider);
      final inserted = await repository.syncPulledMessages(account.userId);
      // 先刷新未读角标；只有「当前正在看的会话」才标已读，
      // 避免离开聊天页后 activeId 残留导致新消息被立刻标已读、主页角标一直为 0。
      await refreshConversations();
      ChatPushLog.d(
        'sync 后未读=$_totalUnreadCount inserted=$inserted '
        'active=$_activeConversationId',
      );

      if (_activeConversationId case final activeId?) {
        ChatPushLog.d('正在查看会话，标记已读: $activeId');
        await repository.markConversationRead(account.userId, activeId);
        await refreshMessages(activeId);
        await refreshConversations();
      }

      final unread = _totalUnreadCount;
      final count = conversationsState.asData?.value.length ?? 0;
      ChatPushLog.d(
        'syncMessagesFromServer 完成 conversations=$count unread=$unread',
      );
    } catch (error, stackTrace) {
      ChatPushLog.d('syncMessagesFromServer 失败: $error');
      ChatPushLog.d('$stackTrace');
    } finally {
      _syncing = false;
    }
  }

  /// 推送无 targetid 时：优先最近有未读的会话。
  String? resolveLatestUnreadConversationId() {
    final conversations = conversationsState.asData?.value;
    if (conversations == null || conversations.isEmpty) {
      return null;
    }
    final unread = conversations
        .where((item) => item.unreadCount > 0)
        .toList(growable: false);
    if (unread.isEmpty) {
      return null;
    }
    unread.sort((a, b) => b.latestTimeSeconds.compareTo(a.latestTimeSeconds));
    return unread.first.conversationId;
  }

  Future<String?> sendTextMessage({
    required String conversationId,
    required String text,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    String extend = '',
    ValueChanged<String>? onBubbleInserted,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendText(
      account: account,
      conversationId: conversationId,
      text: text,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      extend: extend,
      onBubbleInserted: onBubbleInserted,
    );
  }

  Future<String?> sendImageMessage({
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendImage(
      account: account,
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }

  /// 勾选实况后发图片消息。静图先出气泡，配对短视频压完再一起上传。
  Future<String?> sendLiveImageMessage({
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    required AssetEntity asset,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    VoidCallback? onBubbleInserted,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendLiveImage(
      account: account,
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      asset: asset,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      onBubbleInserted: onBubbleInserted,
    );
  }

  /// 发送聊天视频。气泡先出现，压缩和上传在后台继续。
  Future<String?> sendVideoMessage({
    required String conversationId,
    required AssetEntity asset,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    VoidCallback? onBubbleInserted,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendVideo(
      account: account,
      conversationId: conversationId,
      asset: asset,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      onBubbleInserted: onBubbleInserted,
    );
  }

  /// 发送礼物聊天消息。调用前 gift/send 已经成功。
  Future<String?> sendGiftMessage({
    required String conversationId,
    required int giftId,
    required String title,
    required String picture,
    required int count,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendGift(
      account: account,
      conversationId: conversationId,
      giftId: giftId,
      title: title,
      picture: picture,
      count: count,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }

  /// 发送动态分享聊天消息。
  Future<String?> sendTopicMessage({
    required String conversationId,
    required String tid,
    required String topicContent,
    required String picture,
    required String authorUserId,
    required String authorName,
    required String authorAvatar,
    required bool hasVideo,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendTopic(
      account: account,
      conversationId: conversationId,
      tid: tid,
      topicContent: topicContent,
      picture: picture,
      authorUserId: authorUserId,
      authorName: authorName,
      authorAvatar: authorAvatar,
      hasVideo: hasVideo,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }

  /// 发送语音：先落本地 pending，再上传七牛并 `/api/chat/send`。
  Future<String?> sendVoiceMessage({
    required String conversationId,
    required File audioFile,
    required String filename,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null) {
      throw Exception('请先登录');
    }
    return _sendCoordinator.sendVoice(
      account: account,
      conversationId: conversationId,
      audioFile: audioFile,
      filename: filename,
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }

  /// 标记语音已播放并刷新当前会话。
  Future<void> markVoicePlayed({
    required String conversationId,
    required int msgId,
    required int durationSeconds,
  }) async {
    final account = _ref.read(accountProvider);
    if (account == null || msgId <= 0) {
      return;
    }
    final repository = _ref.read(conversationRepositoryProvider);
    await repository.markVoicePlayed(
      userId: account.userId,
      msgId: msgId,
      durationSeconds: durationSeconds,
    );

    final extend = ConversationMessage.voiceExtendJson(
      durationSeconds: durationSeconds,
      hadPlay: true,
    );
    _messageStore.updateByIdentity(
      conversationId: conversationId,
      clientMessageId: 0,
      msgId: msgId,
      transform: (message) => message.copyWith(extend: extend),
    );
  }

  /// 【入口 A】运行期登录 / 退出后调用（见 GetuiPushService 的 ref.listen）。
  Future<void> onLoginStateChanged(AccountModel? account) async {
    await _refreshList(account);
  }

  /// 【入口 B】个推 / App 初始化完成后，用「当前已恢复的登录态」补一次。
  /// 与 [onLoginStateChanged] 共用 [_refreshList]，仅语义入口不同。
  Future<void> checkedLoginStateAfterInitedApp(AccountModel? account) async {
    await _refreshList(account);
  }

  /// 按登录态刷新会话：未登录清空内存；已登录拉本地列表并 message/pull。
  Future<void> _refreshList(AccountModel? account) async {
    if (account == null) {
      conversationsState = const AsyncValue.data(<ConversationSummary>[]);
      _messageStore.clearAll();
      _hasOlderMessageMap.clear();
      _conversationGenerationMap.clear();
      _olderLoadTokenMap.clear();
      _totalUnreadCount = 0;
      _activeConversationId = null;
      notifyListeners();
      return;
    }
    await refreshConversations();
    await syncMessagesFromServer();
  }

  List<ConversationMessage> _mergeMessages(
    List<ConversationMessage> firstMessageList,
    List<ConversationMessage> secondMessageList,
  ) {
    final messageMap = <String, ConversationMessage>{};
    for (final message in firstMessageList) {
      messageMap[_messageIdentity(message)] = message;
    }
    for (final message in secondMessageList) {
      messageMap[_messageIdentity(message)] = message;
    }
    final messageList = messageMap.values.toList(growable: false);
    messageList.sort((left, right) {
      final timeResult = left.createTimeSeconds.compareTo(
        right.createTimeSeconds,
      );
      if (timeResult != 0) {
        return timeResult;
      }
      return (left.localId ?? 0).compareTo(right.localId ?? 0);
    });
    return messageList;
  }

  String _messageIdentity(ConversationMessage message) {
    if (message.clientMessageId > 0) {
      return 'client_${message.isSender}_${message.clientMessageId}';
    }
    if (message.msgId != 0) {
      return 'server_${message.isSender}_${message.msgId}';
    }
    return 'local_${message.localId}';
  }
}
