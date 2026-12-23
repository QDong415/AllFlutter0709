import 'dart:io';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/core/network/api_response.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/core/push/chat_push_log.dart';
import 'package:all_flutter0709/core/cloud_storage/cloud_storage_service.dart';
import 'package:all_flutter0709/features/conversation/data/chat_daily_send_store.dart';
import 'package:all_flutter0709/features/conversation/data/chat_local_data_source.dart';
import 'package:all_flutter0709/features/conversation/data/chat_message_sync_service.dart';
import 'package:all_flutter0709/features/conversation/data/chat_message_sender.dart';
import 'package:all_flutter0709/features/conversation/data/chat_voice_service.dart';
import 'package:all_flutter0709/features/conversation/data/models/chat_message_page.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final chatLocalDataSourceProvider = Provider<ChatLocalDataSource>((ref) {
  final dataSource = ChatLocalDataSource();
  //当 chatLocalDataSourceProvider 不再被使用、Riverpod 要丢掉这个实例时 → 调用 dataSource.close()
  ref.onDispose(dataSource.close);
  return dataSource;
});

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return ConversationRepository(
    localDataSource: ref.watch(chatLocalDataSourceProvider),
    cloudStorageService: ref.watch(cloudStorageServiceProvider),
    dailySendStore: ref.watch(chatDailySendStoreProvider),
  );
});

/// 会话数据仓库：本地消息读写、拉取/发送聊天消息。
class ConversationRepository {
  ConversationRepository({
    required ChatLocalDataSource localDataSource,
    required CloudStorageService cloudStorageService,
    required ChatDailySendStore dailySendStore,
  }) : _localDataSource = localDataSource,
       _voiceService = ChatVoiceService(localDataSource: localDataSource),
       _messageDeliveryService = ChatMessageDeliveryService(
         localDataSource: localDataSource,
         cloudStorageService: cloudStorageService,
         dailySendStore: dailySendStore,
       ) {
    _messageSyncService = ChatMessageSyncService(
      localDataSource: localDataSource,
      voiceService: _voiceService,
    );
  }

  static const _modifyUserApi = '/api/user/modifyarray';
  static const _doRegActionApi = '/api/user/doregaction';

  final ChatLocalDataSource _localDataSource;
  final ChatVoiceService _voiceService;
  final ChatMessageDeliveryService _messageDeliveryService;
  late final ChatMessageSyncService _messageSyncService;

  Future<List<ConversationSummary>> getConversationList(String userId) {
    return _localDataSource.getConversationList(userId);
  }

  /// 读取最新一页或指定游标之前的一页本地消息。
  Future<ChatMessagePage> getMessagePage(
    String userId,
    String conversationId, {
    int? beforeCreateTime,
    int? beforeLocalId,
  }) {
    return _localDataSource.getMessagePage(
      userId,
      conversationId,
      beforeCreateTime: beforeCreateTime,
      beforeLocalId: beforeLocalId,
    );
  }

  /// 改一条已入库消息的 extend，例如把生图重试标记为已使用。
  Future<void> updateMessageExtend({
    required String userId,
    required int msgId,
    required String extend,
  }) {
    return _localDataSource.updateMessageExtend(
      userId: userId,
      msgId: msgId,
      extend: extend,
    );
  }

  Future<int> getTotalUnreadCount(String userId) {
    return _localDataSource.getTotalUnreadCount(userId);
  }

  Future<void> markConversationRead(String userId, String conversationId) {
    return _localDataSource.markConversationRead(userId, conversationId);
  }

  /// 删除指定会话的全部本地消息。
  Future<void> deleteConversation(String userId, String conversationId) {
    return _localDataSource.deleteConversation(userId, conversationId);
  }

  /// 清空与 [aiUserId] 的服务端单聊和摘要。失败时抛出异常，本地会话保持不动。
  Future<void> clearAiChat(String aiUserId) async {
    final response = await HttpClient.instance.post(
      '/api/ai/clearchat',
      data: <String, dynamic>{'ai_userid': aiUserId},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '清除失败，请稍后再试' : result.message);
    }
  }

  /// 删除单条本地消息。
  Future<void> deleteMessage({
    required String userId,
    required int clientMessageId,
    required int msgId,
  }) {
    return _localDataSource.deleteMessage(
      userId: userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );
  }

  Future<int> syncPulledMessages(String userId) {
    return _messageSyncService.syncPulledMessages(userId);
  }

  /// 本地写入一条对方发来的文字。漂流瓶预览进聊天时使用，不请求服务器。
  Future<void> insertLocalIncomingText({
    required String userId,
    required String peerUserId,
    required String content,
    String peerName = '',
    String peerAvatar = '',
  }) async {
    final nowMillis = DateTime.now().millisecondsSinceEpoch;
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: nowMillis,
      conversationId: peerUserId,
      otherUserId: peerUserId,
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: content,
      createTimeSeconds: nowMillis ~/ 1000,
      status: ConversationMessageStatus.sent,
      type: 1,
      messageType: ConversationMessageType.text,
      filename: '',
      extend: '',
      isSender: false,
      isRead: false,
    );
    await _localDataSource.insertMessage(userId, message);
  }

  /// 本地写入一条已组好的消息。匿名漂流瓶进聊天时使用。
  Future<void> insertLocalMessage(String userId, ConversationMessage message) {
    return _localDataSource.insertMessage(userId, message);
  }

  Future<ConversationMessage> createPendingTextMessage({
    required AccountModel account,
    required String conversationId,
    required String text,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    String extend = '',
  }) {
    return _messageDeliveryService.createPendingTextMessage(
      account: account,
      conversationId: conversationId,
      text: text,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      extend: extend,
    );
  }

  /// 发送待处理文本消息，并返回可直接更新界面的已发送消息。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingTextMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
  }) {
    return _messageDeliveryService.sendPendingTextMessage(
      account: account,
      message: message,
      peerGender: peerGender,
    );
  }

  Future<ConversationMessage> createPendingImageMessage({
    required AccountModel account,
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    bool includeLiveVideo = false,
  }) {
    return _messageDeliveryService.createPendingImageMessage(
      account: account,
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      includeLiveVideo: includeLiveVideo,
    );
  }

  /// 上传并发送图片，过程中回传上传进度，成功后返回已发送消息。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingImageMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
    ValueChanged<int>? onProgress,
  }) {
    return _messageDeliveryService.sendPendingImageMessage(
      account: account,
      message: message,
      peerGender: peerGender,
      onProgress: onProgress,
    );
  }

  /// 上传静图和实况短视频，成功后返回已发送的图片消息。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingLiveImageMessage({
    required AccountModel account,
    required ConversationMessage message,
    required Future<File?> Function() prepareVideoFile,
    int peerGender = 0,
    ValueChanged<ConversationMessage>? onMessageUpdated,
    ValueChanged<int>? onProgress,
  }) {
    return _messageDeliveryService.sendPendingLiveImageMessage(
      account: account,
      message: message,
      prepareVideoFile: prepareVideoFile,
      peerGender: peerGender,
      onMessageUpdated: onMessageUpdated,
      onProgress: onProgress,
    );
  }

  /// 创建待发送视频消息。视频文件可以稍后才写入 [ConversationMessage.localFilePath]。
  Future<ConversationMessage> createPendingVideoMessage({
    required AccountModel account,
    required String conversationId,
    required int width,
    required int height,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
  }) {
    return _messageDeliveryService.createPendingVideoMessage(
      account: account,
      conversationId: conversationId,
      width: width,
      height: height,
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
  }

  /// 抽封面、压缩并上传视频，成功后返回已发送消息。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingVideoMessage({
    required AccountModel account,
    required ConversationMessage message,
    required Future<bool> Function() writeCover,
    required Future<File> Function() prepareVideoFile,
    int peerGender = 0,
    ValueChanged<ConversationMessage>? onMessageUpdated,
    ValueChanged<int>? onProgress,
  }) {
    return _messageDeliveryService.sendPendingVideoMessage(
      account: account,
      message: message,
      writeCover: writeCover,
      prepareVideoFile: prepareVideoFile,
      peerGender: peerGender,
      onMessageUpdated: onMessageUpdated,
      onProgress: onProgress,
    );
  }

  /// 创建待发送的语音消息，extend 对齐 Android `duration` / `hadplay`。
  Future<ConversationMessage> createPendingVoiceMessage({
    required AccountModel account,
    required String conversationId,
    required File audioFile,
    required String filename,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
  }) {
    return _messageDeliveryService.createPendingVoiceMessage(
      account: account,
      conversationId: conversationId,
      audioFile: audioFile,
      filename: filename,
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
  }

  /// 创建礼物聊天消息。调用前应已完成 gift/send。
  Future<ConversationMessage> createPendingGiftMessage({
    required AccountModel account,
    required String conversationId,
    required int giftId,
    required String title,
    required String picture,
    required int count,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
  }) {
    return _messageDeliveryService.createPendingGiftMessage(
      account: account,
      conversationId: conversationId,
      giftId: giftId,
      title: title,
      picture: picture,
      count: count,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
  }

  /// 把礼物消息发到 `/api/chat/send`。礼物不拦条数，仍可能带回女对女提示。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingGiftMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
  }) {
    return _messageDeliveryService.sendPendingTextMessage(
      account: account,
      message: message,
      peerGender: peerGender,
    );
  }

  /// 创建动态分享聊天消息。
  Future<ConversationMessage> createPendingTopicMessage({
    required AccountModel account,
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
  }) {
    return _messageDeliveryService.createPendingTopicMessage(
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
    );
  }

  /// 把动态分享消息发到 `/api/chat/send`。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingTopicMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
  }) {
    return _messageDeliveryService.sendPendingTextMessage(
      account: account,
      message: message,
      peerGender: peerGender,
    );
  }

  /// 上传语音并调用 `/api/chat/send`。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingVoiceMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
    ValueChanged<int>? onProgress,
  }) {
    return _messageDeliveryService.sendPendingVoiceMessage(
      account: account,
      message: message,
      peerGender: peerGender,
      onProgress: onProgress,
    );
  }

  /// 把语音文件下载到本地 filename，对齐 Android `downLoadFile`。
  Future<void> ensureLocalVoiceFiles(
    String userId,
    List<ConversationMessage> messages,
  ) {
    return _voiceService.ensureLocalFiles(userId, messages);
  }

  /// 标记语音已播放，对齐 Android 更新 extend.hadplay。
  Future<void> markVoicePlayed({
    required String userId,
    required int msgId,
    required int durationSeconds,
  }) {
    return _voiceService.markPlayed(
      userId: userId,
      msgId: msgId,
      durationSeconds: durationSeconds,
    );
  }

  /// 将当前登录账号绑定到个推 CID（`POST /api/user/modifyarray`）。
  Future<void> updatePushClientId({
    required String clientId,
    required AccountModel account,
  }) async {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) {
      return;
    }

    ChatPushLog.d('上报 CID modifyarray cid=$trimmed');
    final response = await HttpClient.instance.post(
      _modifyUserApi,
      data: {'cid': trimmed},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }

    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? 'CID 同步失败' : result.message);
    }

    final data = json['data'];
    final serverCid = data is Map ? data['cid']?.toString() ?? '' : '';
    if (serverCid != trimmed) {
      throw Exception('CID 写入未生效，服务器仍为 ${serverCid.isEmpty ? '空' : serverCid}');
    }
  }

  /// 撤回已发送的消息：先请求服务端清空原文，成功后再改本地行。
  Future<void> recallMessage({
    required String userId,
    required int clientMessageId,
    required int msgId,
  }) {
    return _messageDeliveryService.recallMessage(
      userId: userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );
  }

  /// 通知服务端执行注册后续动作（`POST /api/user/doregaction`）。
  Future<void> notifyDoRegAction() async {
    try {
      await HttpClient.instance.post(
        _doRegActionApi,
        data: <String, dynamic>{},
      );
    } catch (_) {}
  }
}
