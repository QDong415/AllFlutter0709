import 'dart:io';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/core/push/chat_push_log.dart';
import 'package:all_flutter0709/features/conversation/data/chat_video_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/conversation_repository.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/controllers/conversation_message_store.dart';
import 'package:all_flutter0709/core/media/video_upload_prepare.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_video_prepare.dart';
import 'package:flutter/material.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 聊天发送的展示层状态协调器。
///
/// 负责调用 [ConversationRepository] 发起发送流程，将 pending、上传进度及
/// sent/failed 结果增量同步到 [ConversationMessageStore]，并刷新会话摘要；
/// 不直接访问 HTTP、七牛或本地数据库，也不负责具体 Widget 的构建。
class ChatSendCoordinator {
  const ChatSendCoordinator({
    required ConversationRepository repository,
    required ConversationMessageStore messageStore,
    required Future<void> Function() refreshConversations,
  }) : _repository = repository,
       _messageStore = messageStore,
       _refreshConversations = refreshConversations;

  final ConversationRepository _repository;
  final ConversationMessageStore _messageStore;
  final Future<void> Function() _refreshConversations;

  /// 创建并发送文本消息。
  Future<String?> sendText({
    required AccountModel account,
    required String conversationId,
    required String text,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    String extend = '',
    ValueChanged<String>? onBubbleInserted,
  }) async {
    final message = await _repository.createPendingTextMessage(
      account: account,
      conversationId: conversationId,
      text: text,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      extend: extend,
    );
    _messageStore.append(conversationId, message);
    onBubbleInserted?.call(message.itemId);
    await _refreshConversations();

    try {
      final outcome = await _repository.sendPendingTextMessage(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      _messageStore.replace(conversationId, outcome.message);
      return outcome.vipTipMessage;
    } catch (_) {
      _markFailed(conversationId, message.clientMessageId);
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 创建、上传并发送图片消息。
  Future<String?> sendImage({
    required AccountModel account,
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    ChatSendLog.d(
      'Controller 发图 conversationId=$conversationId '
      'path=${imageFile.path} size=${imageSize.width}x${imageSize.height}',
    );
    final message = await _repository.createPendingImageMessage(
      account: account,
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
    _messageStore.append(conversationId, message);
    await _refreshConversations();

    try {
      final outcome = await _repository.sendPendingImageMessage(
        account: account,
        message: message,
        peerGender: peerGender,
        onProgress: (progress) {
          _messageStore.updateUploadProgress(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            progress: progress,
          );
        },
      );
      _messageStore.replace(conversationId, outcome.message);
      ChatSendLog.d('Controller 发图完成');
      return outcome.vipTipMessage;
    } catch (error, stackTrace) {
      _markFailed(conversationId, message.clientMessageId);
      ChatSendLog.d('Controller 发图失败: $error');
      ChatSendLog.d('$stackTrace');
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 勾选实况后发图片消息。气泡先用静图，再压配对视频并一起上传。
  Future<String?> sendLiveImage({
    required AccountModel account,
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
    ChatSendLog.d(
      'Controller 发实况图 conversationId=$conversationId '
      'path=${imageFile.path} size=${imageSize.width}x${imageSize.height}',
    );
    final message = await _repository.createPendingImageMessage(
      account: account,
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      includeLiveVideo: true,
    );
    _messageStore.append(conversationId, message);
    await _refreshConversations();
    onBubbleInserted?.call();

    try {
      final outcome = await _repository.sendPendingLiveImageMessage(
        account: account,
        message: message,
        peerGender: peerGender,
        prepareVideoFile: () async {
          final path = await ChatVideoFileStore.pathFor(
            message.liveVideoFileName,
          );
          return ChatVideoPrepare.prepareLive(
            asset: asset,
            destination: File(path),
          );
        },
        onMessageUpdated: (updated) {
          _messageStore.update(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            transform: (current) => updated.copyWith(
              uploadProgress: current.uploadProgress,
              status: current.status,
            ),
          );
        },
        onProgress: (progress) {
          _messageStore.updateUploadProgress(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            progress: progress,
          );
        },
      );
      _messageStore.replace(conversationId, outcome.message);
      ChatSendLog.d('Controller 发实况图完成');
      return outcome.vipTipMessage;
    } on VideoPrepareCancelled {
      _markFailed(conversationId, message.clientMessageId);
      throw Exception('实况视频处理失败');
    } catch (error, stackTrace) {
      _markFailed(conversationId, message.clientMessageId);
      ChatSendLog.d('Controller 发实况图失败: $error');
      ChatSendLog.d('$stackTrace');
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 先插入视频气泡，再抽封面、压缩并上传。
  Future<String?> sendVideo({
    required AccountModel account,
    required String conversationId,
    required AssetEntity asset,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    VoidCallback? onBubbleInserted,
  }) async {
    final oriented = asset.orientatedSize;
    final durationSeconds = asset.duration;
    final message = await _repository.createPendingVideoMessage(
      account: account,
      conversationId: conversationId,
      width: oriented.width.round(),
      height: oriented.height.round(),
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
    _messageStore.append(conversationId, message);
    await _refreshConversations();
    onBubbleInserted?.call();

    try {
      final outcome = await _repository.sendPendingVideoMessage(
        account: account,
        message: message,
        peerGender: peerGender,
        writeCover: () => ChatVideoPrepare.writeCover(
          asset: asset,
          filename: message.videoCover,
        ),
        prepareVideoFile: () => ChatVideoPrepare.prepare(
          asset: asset,
          destination: File(message.localFilePath),
        ),
        onMessageUpdated: (updated) {
          _messageStore.update(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            transform: (current) => updated.copyWith(
              uploadProgress: current.uploadProgress,
              status: current.status,
            ),
          );
          final coverKey = updated.videoCover;
          if (coverKey.isNotEmpty &&
              ChatVideoFileStore.existingPath(coverKey) != null) {
            _messageStore.refreshMessage(
              conversationId: conversationId,
              clientMessageId: message.clientMessageId,
            );
          }
        },
        onProgress: (progress) {
          _messageStore.updateUploadProgress(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            progress: progress,
          );
        },
      );
      _messageStore.replace(conversationId, outcome.message);
      ChatSendLog.d('Controller 发视频完成');
      return outcome.vipTipMessage;
    } catch (error, stackTrace) {
      _markFailed(conversationId, message.clientMessageId);
      ChatSendLog.d('Controller 发视频失败: $error');
      ChatSendLog.d('$stackTrace');
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 写入并发送礼物聊天消息。金币已在 gift/send 扣除。
  Future<String?> sendGift({
    required AccountModel account,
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
    final message = await _repository.createPendingGiftMessage(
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
    _messageStore.append(conversationId, message);
    await _refreshConversations();
    try {
      final outcome = await _repository.sendPendingGiftMessage(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      _messageStore.replace(conversationId, outcome.message);
      return outcome.vipTipMessage;
    } catch (_) {
      _markFailed(conversationId, message.clientMessageId);
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 写入并发送动态分享消息。
  Future<String?> sendTopic({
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
    int peerGender = 0,
  }) async {
    final message = await _repository.createPendingTopicMessage(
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
    _messageStore.append(conversationId, message);
    await _refreshConversations();
    try {
      final outcome = await _repository.sendPendingTopicMessage(
        account: account,
        message: message,
        peerGender: peerGender,
      );
      _messageStore.replace(conversationId, outcome.message);
      return outcome.vipTipMessage;
    } catch (_) {
      _markFailed(conversationId, message.clientMessageId);
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  /// 创建、上传并发送语音消息。
  Future<String?> sendVoice({
    required AccountModel account,
    required String conversationId,
    required File audioFile,
    required String filename,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) async {
    ChatSendLog.d(
      'Controller 发语音 conversationId=$conversationId '
      'file=${audioFile.path} duration=$durationSeconds filename=$filename',
    );
    final message = await _repository.createPendingVoiceMessage(
      account: account,
      conversationId: conversationId,
      audioFile: audioFile,
      filename: filename,
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
    );
    _messageStore.append(conversationId, message);
    await _refreshConversations();

    try {
      final outcome = await _repository.sendPendingVoiceMessage(
        account: account,
        message: message,
        peerGender: peerGender,
        onProgress: (progress) {
          _messageStore.updateUploadProgress(
            conversationId: conversationId,
            clientMessageId: message.clientMessageId,
            progress: progress,
          );
        },
      );
      _messageStore.replace(conversationId, outcome.message);
      ChatSendLog.d('Controller 发语音完成');
      return outcome.vipTipMessage;
    } catch (error, stackTrace) {
      _markFailed(conversationId, message.clientMessageId);
      ChatSendLog.d('Controller 发语音失败: $error');
      ChatSendLog.d('$stackTrace');
      rethrow;
    } finally {
      await _refreshConversations();
    }
  }

  void _markFailed(String conversationId, int clientMessageId) {
    _messageStore.update(
      conversationId: conversationId,
      clientMessageId: clientMessageId,
      transform: (message) =>
          message.copyWith(status: ConversationMessageStatus.failed),
    );
  }
}
