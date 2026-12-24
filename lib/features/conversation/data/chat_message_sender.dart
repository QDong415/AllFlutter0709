import 'dart:convert';
import 'dart:io';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/core/account/user_type.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/core/vip/vip_chat_limit_exception.dart';
import 'package:all_flutter0709/core/vip/vip_chat_send_policy.dart';
import 'package:all_flutter0709/core/network/api_response.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/core/push/chat_push_log.dart';
import 'package:all_flutter0709/core/cloud_storage/cloud_storage_service.dart';
import 'package:all_flutter0709/features/conversation/data/chat_image_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/chat_video_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/chat_daily_send_store.dart';
import 'package:all_flutter0709/features/conversation/data/chat_local_data_source.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_reveal_extend.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

/// 聊天消息的数据层投递服务。
///
/// 负责创建并保存 pending 消息、上传图片/视频/语音附件、调用发送/撤回接口，
/// 以及把 sent/failed/上传进度写入数据库；不依赖 Widget、界面消息 Store
/// 或页面状态。展示层统一通过 `ConversationRepository` 间接调用本服务。
class ChatMessageDeliveryService {
  ChatMessageDeliveryService({
    required ChatLocalDataSource localDataSource,
    required CloudStorageService cloudStorageService,
    required ChatDailySendStore dailySendStore,
  }) : _localDataSource = localDataSource,
       _cloudStorageService = cloudStorageService,
       _dailySendStore = dailySendStore;

  static const _chatTypeSingle = 1;
  static const _messageSendApi = '/api/chat/send';
  static const _messageRecallApi = '/api/chat/recall';

  final ChatLocalDataSource _localDataSource;
  final CloudStorageService _cloudStorageService;
  final ChatDailySendStore _dailySendStore;
  int _lastClientMessageMillis = 0;
  int _clientMessageSeq = 0;

  /// 创建并保存待发送文本消息。
  ///
  /// [extend] 带上引用快照。图片、语音等消息不要走这里。
  Future<ConversationMessage> createPendingTextMessage({
    required AccountModel account,
    required String conversationId,
    required String text,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    String extend = '',
  }) async {
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: text,
      createTimeSeconds: _nowSeconds(),
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.text,
      filename: '',
      extend: extend,
      isSender: true,
      isRead: true,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 发送待处理文本消息，并返回可直接更新界面的已发送消息。
  ///
  /// [vipTipMessage] 在允许发送时可能带有 Buddy 条数提示文案。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingTextMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
  }) async {
    try {
      final vipTip = await _assertVipAllowsServerSend(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      final msgId = await _sendChatMessage(account: account, message: message);
      await _markSent(account.userId, message.clientMessageId, msgId);
      await _recordCountableSend(account, message);
      return (
        message: message.copyWith(
          msgId: msgId,
          status: ConversationMessageStatus.sent,
        ),
        vipTipMessage: vipTip,
      );
    } catch (_) {
      await _markFailed(account.userId, message.clientMessageId);
      rethrow;
    }
  }

  /// 创建并保存待发送图片消息。
  Future<ConversationMessage> createPendingImageMessage({
    required AccountModel account,
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    bool includeLiveVideo = false,
  }) async {
    final filename = _buildImageFileName(
      conversationId: conversationId,
      sourcePath: imageFile.path,
    );
    final persistedFile = await ChatImageFileStore.persist(
      sourceFile: imageFile,
      filename: filename,
    );
    final liveVideoFileName = includeLiveVideo
        ? '$conversationId-${_nowSeconds()}-${DateTime.now().microsecondsSinceEpoch}.mp4'
        : '';
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: '[图片消息]',
      createTimeSeconds: _nowSeconds(),
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.image,
      filename: filename,
      extend: ConversationMessage.imageExtendJson(
        width: imageSize.width.round(),
        height: imageSize.height.round(),
        liveVideoFileName: liveVideoFileName,
      ),
      isSender: true,
      isRead: true,
      localFilePath: persistedFile.path,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 上传并发送图片，过程中回传上传进度。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingImageMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
    ValueChanged<int>? onProgress,
  }) {
    return _sendPendingAttachmentMessage(
      account: account,
      message: message,
      peerGender: peerGender,
      logName: '图片',
      onProgress: onProgress,
    );
  }

  /// 图片消息附带实况短视频。转码失败时清除 Live 标记并按普通静态图发送。
  ///
  /// [prepareVideoFile] 在气泡已经插入之后执行，把配对视频压进沙盒。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingLiveImageMessage({
    required AccountModel account,
    required ConversationMessage message,
    required Future<File?> Function() prepareVideoFile,
    int peerGender = 0,
    ValueChanged<ConversationMessage>? onMessageUpdated,
    ValueChanged<int>? onProgress,
  }) async {
    ChatSendLog.d(
      '发实况图片开始 clientId=${message.clientMessageId} '
      'file=${message.localFilePath} key=${message.filename} '
      'video=${message.liveVideoFileName}',
    );
    try {
      final vipTip = await _assertVipAllowsServerSend(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      final videoName = message.liveVideoFileName.trim();
      if (videoName.isEmpty) {
        throw Exception('实况视频读取失败');
      }
      final videoFile = await prepareVideoFile();
      if (videoFile == null) {
        final size = message.imageSize;
        final staticExtend = BottleRevealExtend.preserve(
          message.extend,
          ConversationMessage.imageExtendJson(
            width: size['width']!,
            height: size['height']!,
          ),
        );
        await _localDataSource.updateMessageExtendByClientId(
          userId: account.userId,
          clientMessageId: message.clientMessageId,
          extend: staticExtend,
        );
        final staticMessage = message.copyWith(extend: staticExtend);
        onMessageUpdated?.call(staticMessage);
        ChatSendLog.d('实况视频转码失败，清除 Live 标记并按静态图片发送');
        return _sendPendingAttachmentMessage(
          account: account,
          message: staticMessage,
          peerGender: peerGender,
          logName: '图片',
          onProgress: onProgress,
        );
      }
      if (!await videoFile.exists() || await videoFile.length() <= 0) {
        throw Exception('实况视频读取失败');
      }
      onMessageUpdated?.call(message);

      final imageKey = await _uploadNamedFile(
        userId: account.userId,
        clientMessageId: message.clientMessageId,
        file: File(message.localFilePath),
        key: message.filename,
        progressStart: 1,
        progressEnd: 60,
        onProgress: onProgress,
      );
      var sending = await _applyUploadedImageKey(
        userId: account.userId,
        message: message,
        uploadedKey: imageKey,
      );
      onMessageUpdated?.call(sending);
      final uploadedVideoKey = await _uploadNamedFile(
        userId: account.userId,
        clientMessageId: sending.clientMessageId,
        file: videoFile,
        key: videoName,
        progressStart: 60,
        progressEnd: 95,
        onProgress: onProgress,
      );
      if (uploadedVideoKey != videoName) {
        final size = sending.imageSize;
        final extend = BottleRevealExtend.preserve(
          sending.extend,
          ConversationMessage.imageExtendJson(
            width: size['width']!,
            height: size['height']!,
            liveVideoFileName: uploadedVideoKey,
          ),
        );
        await _localDataSource.updateMessageExtendByClientId(
          userId: account.userId,
          clientMessageId: sending.clientMessageId,
          extend: extend,
        );
        await ChatVideoFileStore.renameLocalCopy(
          oldFilename: videoName,
          newFilename: uploadedVideoKey,
        );
        sending = sending.copyWith(extend: extend);
        onMessageUpdated?.call(sending);
      }
      await _localDataSource.updateUploadProgress(
        account.userId,
        sending.clientMessageId,
        100,
      );
      final msgId = await _sendChatMessage(account: account, message: sending);
      await _markSent(account.userId, sending.clientMessageId, msgId);
      ChatSendLog.d('实况图片 chat/send 成功 msgid=$msgId');
      return (
        message: sending.copyWith(
          msgId: msgId,
          status: ConversationMessageStatus.sent,
          uploadProgress: 100,
        ),
        vipTipMessage: vipTip,
      );
    } catch (error, stackTrace) {
      ChatSendLog.d('发实况图片失败: $error');
      ChatSendLog.d('$stackTrace');
      await _markFailed(account.userId, message.clientMessageId);
      rethrow;
    }
  }

  Future<ConversationMessage> _applyUploadedImageKey({
    required String userId,
    required ConversationMessage message,
    required String uploadedKey,
  }) async {
    if (uploadedKey == message.filename) {
      return message;
    }
    await _localDataSource.updateMessageFilename(
      userId: userId,
      clientMessageId: message.clientMessageId,
      filename: uploadedKey,
    );
    var sending = message.copyWith(filename: uploadedKey);
    final localPath = await ChatImageFileStore.renameLocalCopy(
      oldFilename: message.filename,
      newFilename: uploadedKey,
    );
    if (localPath != null) {
      await _localDataSource.updateLocalFilePath(
        userId: userId,
        localFilePath: localPath,
        clientMessageId: message.clientMessageId,
      );
      sending = sending.copyWith(localFilePath: localPath);
    }
    return sending;
  }

  /// 创建并保存待发送视频消息。此时视频文件可能还没写进沙盒。
  Future<ConversationMessage> createPendingVideoMessage({
    required AccountModel account,
    required String conversationId,
    required int width,
    required int height,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
  }) async {
    final randomPart = DateTime.now().millisecondsSinceEpoch;
    final seconds = _nowSeconds();
    final videoFilename = '$conversationId-$seconds-$randomPart.mp4';
    final coverFilename = '$conversationId-$seconds-$randomPart.jpg';
    final localPath = await ChatVideoFileStore.pathFor(videoFilename);
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: '[视频]',
      createTimeSeconds: seconds,
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.video,
      filename: videoFilename,
      extend: ConversationMessage.videoExtendJson(
        cover: coverFilename,
        width: width,
        height: height,
        durationSeconds: durationSeconds,
      ),
      isSender: true,
      isRead: true,
      localFilePath: localPath,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 封面和视频准备好之后上传，再调用发送接口。
  ///
  /// [writeCover] 和 [prepareVideoFile] 在气泡已经插入之后执行。进度保持 0，
  /// 直到视频开始上传。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingVideoMessage({
    required AccountModel account,
    required ConversationMessage message,
    required Future<bool> Function() writeCover,
    required Future<File> Function() prepareVideoFile,
    int peerGender = 0,
    ValueChanged<ConversationMessage>? onMessageUpdated,
    ValueChanged<int>? onProgress,
  }) async {
    ChatSendLog.d(
      '发视频开始 clientId=${message.clientMessageId} '
      'file=${message.localFilePath} key=${message.filename}',
    );
    try {
      final vipTip = await _assertVipAllowsServerSend(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      var sending = message;
      final hasCover = await writeCover();
      if (!hasCover) {
        final cleared = BottleRevealExtend.preserve(
          message.extend,
          ConversationMessage.videoExtendJson(
            cover: '',
            width: message.videoWidth,
            height: message.videoHeight,
            durationSeconds: message.videoSeconds,
          ),
        );
        await _localDataSource.updateMessageExtendByClientId(
          userId: account.userId,
          clientMessageId: message.clientMessageId,
          extend: cleared,
        );
        sending = message.copyWith(extend: cleared);
      }
      onMessageUpdated?.call(sending);
      final videoFile = await prepareVideoFile();
      sending = await _alignVideoFile(
        userId: account.userId,
        message: sending,
        file: videoFile,
      );
      onMessageUpdated?.call(sending);
      await _uploadVideoCover(sending);
      final uploadedKey = await _uploadAttachment(
        userId: account.userId,
        message: sending,
        onProgress: onProgress,
      );
      await _localDataSource.updateUploadProgress(
        account.userId,
        sending.clientMessageId,
        100,
      );
      if (uploadedKey != sending.filename) {
        await _localDataSource.updateMessageFilename(
          userId: account.userId,
          clientMessageId: sending.clientMessageId,
          filename: uploadedKey,
        );
        final localPath = await ChatVideoFileStore.renameLocalCopy(
          oldFilename: sending.filename,
          newFilename: uploadedKey,
        );
        sending = sending.copyWith(
          filename: uploadedKey,
          localFilePath: localPath ?? sending.localFilePath,
        );
        if (localPath != null) {
          await _localDataSource.updateLocalFilePath(
            userId: account.userId,
            localFilePath: localPath,
            clientMessageId: sending.clientMessageId,
          );
        }
      }
      final msgId = await _sendChatMessage(account: account, message: sending);
      await _markSent(account.userId, sending.clientMessageId, msgId);
      ChatSendLog.d('视频 chat/send 成功 msgid=$msgId');
      return (
        message: sending.copyWith(
          msgId: msgId,
          status: ConversationMessageStatus.sent,
          uploadProgress: 100,
        ),
        vipTipMessage: vipTip,
      );
    } catch (error, stackTrace) {
      ChatSendLog.d('发视频失败: $error');
      ChatSendLog.d('$stackTrace');
      await _markFailed(account.userId, message.clientMessageId);
      rethrow;
    }
  }

  Future<ConversationMessage> _alignVideoFile({
    required String userId,
    required ConversationMessage message,
    required File file,
  }) async {
    final filename = path.basename(file.path);
    var sending = message;
    if (filename.isNotEmpty && filename != message.filename) {
      await _localDataSource.updateMessageFilename(
        userId: userId,
        clientMessageId: message.clientMessageId,
        filename: filename,
      );
      sending = sending.copyWith(filename: filename);
    }
    if (file.path != sending.localFilePath) {
      await _localDataSource.updateLocalFilePath(
        userId: userId,
        localFilePath: file.path,
        clientMessageId: message.clientMessageId,
      );
      sending = sending.copyWith(localFilePath: file.path);
    }
    return sending;
  }

  Future<void> _uploadVideoCover(ConversationMessage message) async {
    final cover = message.videoCover.trim();
    if (cover.isEmpty) {
      return;
    }
    final coverFile = File(await ChatVideoFileStore.pathFor(cover));
    if (!await coverFile.exists() || await coverFile.length() <= 0) {
      return;
    }
    try {
      await _cloudStorageService.uploadFile(file: coverFile, key: cover);
      ChatSendLog.d('视频封面上传完成 key=$cover');
    } catch (error) {
      ChatSendLog.d('视频封面上传失败，继续发视频: $error');
    }
  }

  /// 创建并保存待发送语音消息。
  Future<ConversationMessage> createPendingVoiceMessage({
    required AccountModel account,
    required String conversationId,
    required File audioFile,
    required String filename,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
  }) async {
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: '[语音消息]',
      createTimeSeconds: _nowSeconds(),
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.voice,
      filename: filename,
      extend: ConversationMessage.voiceExtendJson(
        durationSeconds: durationSeconds,
        hadPlay: true,
      ),
      isSender: true,
      isRead: true,
      localFilePath: audioFile.path,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 创建礼物消息。扣金币由 gift/send 完成，这里只写入聊天记录。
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
  }) async {
    final content = count > 1 ? '[礼物]$title x$count' : '[礼物]$title';
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: content,
      createTimeSeconds: _nowSeconds(),
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.gift,
      filename: picture,
      extend: jsonEncode({
        'giftid': '$giftId',
        'title': title,
        'picture': picture,
        'count': '$count',
      }),
      isSender: true,
      isRead: true,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 创建动态分享消息；无附件上传，快照写在 extend。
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
  }) async {
    final snippet = topicContent.trim();
    final preview = snippet.isEmpty
        ? '[动态]'
        : '[动态]${snippet.length > 40 ? '${snippet.substring(0, 40)}…' : snippet}';
    final message = ConversationMessage(
      msgId: 0,
      clientMessageId: _nextClientMessageId(),
      conversationId: conversationId,
      otherUserId: BottleChatId.peerUserIdOf(conversationId),
      otherName: peerName,
      otherPhoto: peerAvatar,
      content: preview,
      createTimeSeconds: _nowSeconds(),
      status: ConversationMessageStatus.sending,
      type: _chatTypeSingle,
      messageType: ConversationMessageType.topic,
      filename: '',
      extend: ConversationMessage.topicExtendJson(
        tid: tid,
        content: snippet.length > 80 ? '${snippet.substring(0, 80)}…' : snippet,
        picture: picture,
        userId: authorUserId,
        name: authorName,
        avatar: authorAvatar,
        hasVideo: hasVideo,
      ),
      isSender: true,
      isRead: true,
      otherUserType: peerUserType,
    );
    return _savePendingMessage(account.userId, message);
  }

  /// 上传并发送语音，过程中回传上传进度。
  Future<({ConversationMessage message, String? vipTipMessage})>
  sendPendingVoiceMessage({
    required AccountModel account,
    required ConversationMessage message,
    int peerGender = 0,
    ValueChanged<int>? onProgress,
  }) {
    return _sendPendingAttachmentMessage(
      account: account,
      message: message,
      peerGender: peerGender,
      logName: '语音',
      onProgress: onProgress,
    );
  }

  /// 撤回服务端消息，成功后同步本地状态。
  Future<void> recallMessage({
    required String userId,
    required int clientMessageId,
    required int msgId,
  }) async {
    final response = await HttpClient.instance.post(
      _messageRecallApi,
      data: {'msgid': '$msgId', 'client_messageid': clientMessageId},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '撤回失败' : result.message);
    }
    await _localDataSource.markMessageRecalled(
      userId: userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );
  }

  Future<({ConversationMessage message, String? vipTipMessage})>
  _sendPendingAttachmentMessage({
    required AccountModel account,
    required ConversationMessage message,
    required int peerGender,
    required String logName,
    ValueChanged<int>? onProgress,
  }) async {
    ChatSendLog.d(
      '发$logName开始 clientId=${message.clientMessageId} '
      'file=${message.localFilePath} key=${message.filename} '
      'extend=${message.extend}',
    );
    try {
      final vipTip = await _assertVipAllowsServerSend(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      final file = File(message.localFilePath);
      final exists = await file.exists();
      final length = exists ? await file.length() : -1;
      ChatSendLog.d('本地$logName exists=$exists bytes=$length');

      final uploadedKey = await _uploadAttachment(
        userId: account.userId,
        message: message,
        onProgress: onProgress,
      );
      await _localDataSource.updateUploadProgress(
        account.userId,
        message.clientMessageId,
        100,
      );
      var sending = uploadedKey == message.filename
          ? message
          : message.copyWith(filename: uploadedKey);
      if (sending.filename != message.filename) {
        await _localDataSource.updateMessageFilename(
          userId: account.userId,
          clientMessageId: message.clientMessageId,
          filename: sending.filename,
        );
        if (message.isImage) {
          final localPath = await ChatImageFileStore.renameLocalCopy(
            oldFilename: message.filename,
            newFilename: sending.filename,
          );
          if (localPath != null) {
            await _localDataSource.updateLocalFilePath(
              userId: account.userId,
              localFilePath: localPath,
              clientMessageId: message.clientMessageId,
            );
            sending = sending.copyWith(localFilePath: localPath);
          }
        }
      }

      final msgId = await _sendChatMessage(account: account, message: sending);
      await _markSent(account.userId, message.clientMessageId, msgId);
      await _recordCountableSend(account, sending);
      ChatSendLog.d('$logName chat/send 成功 msgid=$msgId');
      return (
        message: sending.copyWith(
          msgId: msgId,
          status: ConversationMessageStatus.sent,
          uploadProgress: 100,
        ),
        vipTipMessage: vipTip,
      );
    } catch (error, stackTrace) {
      ChatSendLog.d('发$logName失败: $error');
      ChatSendLog.d('$stackTrace');
      await _markFailed(account.userId, message.clientMessageId);
      rethrow;
    }
  }

  Future<String?> _assertVipAllowsServerSend({
    required AccountModel account,
    required ConversationMessage message,
    required int peerGender,
  }) async {
    final sentCount = _dailySendStore.todaySendCount(account.userId);
    final evaluation = VipChatSendPolicy.evaluateAfterLocalInsert(
      account: account,
      message: message,
      peerGender: peerGender,
      sentCount: sentCount,
      config: AppConfig.instance,
    );
    if (!evaluation.allowServerSend) {
      throw VipChatLimitException(evaluation.tipMessage ?? '发送受限');
    }
    return evaluation.tipMessage;
  }

  /// 文本、语音、动态分享成功发给服务器后 +1。图片、视频、礼物、AI 不占这条额度。
  Future<void> _recordCountableSend(
    AccountModel account,
    ConversationMessage message,
  ) async {
    if (UserType.isAi(message.otherUserType) ||
        VipChatSendPolicy.isUnlimitedPeer(message.otherUserId)) {
      return;
    }
    final countable =
        message.messageType == ConversationMessageType.text ||
        message.messageType == ConversationMessageType.voice ||
        message.messageType == ConversationMessageType.topic;
    if (!countable) {
      return;
    }
    await _dailySendStore.recordSend(account.userId);
  }

  Future<ConversationMessage> _savePendingMessage(
    String userId,
    ConversationMessage message,
  ) async {
    var pending = message;
    if (BottleChatId.isBottle(message.conversationId)) {
      final flags = await _localDataSource.conversationFlags(
        userId,
        message.conversationId,
      );
      pending = message.copyWith(
        anonymousView: flags.anonymousView,
        peerGender: flags.peerGender,
      );
      if (BottleRevealStore.selfRevealed(message.conversationId)) {
        pending = pending.copyWith(
          extend: BottleRevealExtend.mergeInto(pending.extend),
        );
      }
    }
    await _localDataSource.insertMessage(userId, pending);
    final saved = await _localDataSource.findMessageByClientId(
      userId,
      pending.clientMessageId,
    );
    return saved ?? pending;
  }

  Future<int> _sendChatMessage({
    required AccountModel account,
    required ConversationMessage message,
  }) async {
    final peerUserId = BottleChatId.peerUserIdOf(message.conversationId);
    final bottleChat = BottleChatId.isBottle(message.conversationId)
        ? message.conversationId
        : '';
    ChatSendLog.d(
      'chat/send targetId=$peerUserId bottleChat=$bottleChat '
      'type=${message.type} subtype=${message.messageType.subtype} '
      'filename=${message.filename} extend=${message.extend}',
    );
    final response = await HttpClient.instance.post(
      _messageSendApi,
      data: {
        'targetid': peerUserId,
        'content': message.content,
        'type': '${message.type}',
        'subtype': '${message.messageType.subtype}',
        'filename': message.filename,
        'extend': message.extend,
        'username': account.name,
        'client_messageid': message.clientMessageId,
        if (bottleChat.isNotEmpty) 'bottle_chat': bottleChat,
      },
    );
    final json = response.data;
    ChatSendLog.d('chat/send 响应: $json');
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<int>.fromJson(json, _readMsgId);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '发送失败' : result.message);
    }
    return result.data ?? 0;
  }

  Future<String> _uploadAttachment({
    required String userId,
    required ConversationMessage message,
    ValueChanged<int>? onProgress,
  }) {
    return _uploadNamedFile(
      userId: userId,
      clientMessageId: message.clientMessageId,
      file: File(message.localFilePath),
      key: message.filename,
      progressStart: 1,
      progressEnd: 95,
      onProgress: onProgress,
    );
  }

  Future<String> _uploadNamedFile({
    required String userId,
    required int clientMessageId,
    required File file,
    required String key,
    required int progressStart,
    required int progressEnd,
    ValueChanged<int>? onProgress,
  }) async {
    // SDK 的进度回调是同步接口，数据库写入改为串行队列；上传结束后等待队列
    // 清空，避免较早的低进度写入晚于 100%，把最终进度覆盖回去。
    var progressWrite = Future<void>.value();
    final uploadedKey = await _cloudStorageService.uploadFile(
      file: file,
      key: key,
      onProgress: (percent) {
        final span = progressEnd - progressStart;
        final progress = (progressStart + percent * span).round().clamp(
          progressStart,
          progressEnd,
        );
        onProgress?.call(progress);
        progressWrite = progressWrite.then(
          (_) => _localDataSource.updateUploadProgress(
            userId,
            clientMessageId,
            progress,
          ),
        );
      },
    );
    await progressWrite;
    return uploadedKey;
  }

  Future<void> _markSent(String userId, int clientMessageId, int msgId) {
    return _localDataSource.markMessageSent(
      userId: userId,
      clientMessageId: clientMessageId,
      msgId: msgId,
    );
  }

  Future<void> _markFailed(String userId, int clientMessageId) {
    return _localDataSource.updateMessageStatus(
      userId,
      clientMessageId,
      ConversationMessageStatus.failed,
    );
  }

  int _readMsgId(Object? dataJson) {
    if (dataJson is! Map) {
      return 0;
    }
    final raw = dataJson['msgid'];
    if (raw is int) {
      return raw;
    }
    if (raw is num) {
      return raw.toInt();
    }
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  String _buildImageFileName({
    required String conversationId,
    required String sourcePath,
  }) {
    final extension = path.extension(sourcePath);
    final randomPart = DateTime.now().millisecondsSinceEpoch;
    final suffix = extension.isEmpty ? '.jpg' : extension;
    return '$conversationId-${_nowSeconds()}-$randomPart$suffix';
  }

  int _nextClientMessageId() {
    final millis = DateTime.now().millisecondsSinceEpoch;
    if (millis == _lastClientMessageMillis) {
      _clientMessageSeq = (_clientMessageSeq + 1) % 1000;
    } else {
      _lastClientMessageMillis = millis;
      _clientMessageSeq = 0;
    }
    return millis * 1000 + _clientMessageSeq;
  }

  int _nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
