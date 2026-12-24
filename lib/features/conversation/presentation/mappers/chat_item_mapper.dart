import 'dart:io';

import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_display.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_notice_model.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/conversation/data/chat_video_file_store.dart';
import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:intl/intl.dart';

/// 将会话消息映射为聊天气泡列表项（含时间 tips）。
List<ChatItem> buildChatItems(
  List<ConversationMessage> messages, {
  String myAvatar = '',
  String peerAvatar = '',
}) {
  final items = <ChatItem>[];
  ConversationMessage? previous;

  for (final message in messages) {
    if (previous == null ||
        message.createTimeSeconds - previous.createTimeSeconds > 5 * 60) {
      items.add(
        TimeItem(label: DateFormat('HH:mm').format(message.createTime)),
      );
    }
    items.add(_mapMessage(message, myAvatar: myAvatar, peerAvatar: peerAvatar));
    previous = message;
  }

  return items;
}

ChatItem _mapMessage(
  ConversationMessage message, {
  required String myAvatar,
  required String peerAvatar,
}) {
  final direction = message.isSender
      ? MessageDirection.right
      : MessageDirection.left;
  // 己方头像由调用方传入；匿名瓶双方都传入匿名图。对方用 otherPhoto，空则回退会话头像。
  final hidePeerIdentity =
      !message.isSender &&
      (message.anonymousView || BottleChatId.isBottle(message.conversationId));
  final avatarFileName = message.isSender
      ? myAvatar
      : (message.otherPhoto.isNotEmpty ? message.otherPhoto : peerAvatar);
  final avatarUrl = hidePeerIdentity
      ? BottleAnonymousDisplay.avatarOf(message.peerGender)
      : (BottleAnonymousAvatar.isAssetPath(avatarFileName)
            ? avatarFileName
            : (ValueUtil.getQiniuUrlByFileName(
                    avatarFileName,
                    thumbnail: true,
                  ) ??
                  ''));
  final deliveryStatus = switch (message.status) {
    ConversationMessageStatus.sending => MessageDeliveryStatus.sending,
    ConversationMessageStatus.failed => MessageDeliveryStatus.failed,
    ConversationMessageStatus.sent => MessageDeliveryStatus.sent,
  };

  switch (message.messageType) {
    case ConversationMessageType.recall:
      return RecallItem(id: message.itemId, label: message.recallLabel);
    case ConversationMessageType.tips:
      return TipsItem(
        id: message.itemId,
        label: message.content.isEmpty ? '提醒' : message.content,
        msgId: message.msgId,
        novelAiRetry: message.isNovelAiRetry,
      );
    case ConversationMessageType.bottle:
      return BottleNoticeItem(
        id: message.itemId,
        noticeModel: BottleNoticeModel.fromMessage(message),
      );
    case ConversationMessageType.image:
      final imageSize = message.imageSize;
      final localPath = message.localFilePath.trim();
      final hasLocalFile = localPath.isNotEmpty && File(localPath).existsSync();
      return ImageMessage(
        id: message.itemId,
        msgId: message.msgId,
        clientMessageId: message.clientMessageId,
        direction: direction,
        avatarUrl: avatarUrl,
        createTimeSeconds: message.createTimeSeconds,
        deliveryStatus: deliveryStatus,
        uploadProgress: message.uploadProgress,
        sourceSubtype: message.messageType.subtype,
        imageUrl: message.imageUrl,
        imagePath: hasLocalFile ? localPath : null,
        liveVideoUrl: message.liveVideoUrl,
        liveVideoPath: ChatVideoFileStore.existingPath(
          message.liveVideoFileName,
        ),
        imageWidth: imageSize['width']!.toDouble(),
        imageHeight: imageSize['height']!.toDouble(),
      );
    case ConversationMessageType.video:
      final localVideo = message.localFilePath.trim();
      final hasLocalVideo =
          localVideo.isNotEmpty && File(localVideo).existsSync();
      final videoPath = hasLocalVideo
          ? localVideo
          : ChatVideoFileStore.existingPath(message.filename);
      return VideoMessage(
        id: message.itemId,
        msgId: message.msgId,
        clientMessageId: message.clientMessageId,
        direction: direction,
        avatarUrl: avatarUrl,
        createTimeSeconds: message.createTimeSeconds,
        deliveryStatus: deliveryStatus,
        uploadProgress: message.uploadProgress,
        sourceSubtype: message.messageType.subtype,
        coverUrl: message.videoCoverUrl,
        coverPath: ChatVideoFileStore.existingPath(message.videoCover),
        videoUrl: message.videoUrl,
        videoPath: videoPath,
        videoWidth: message.videoWidth.toDouble(),
        videoHeight: message.videoHeight.toDouble(),
        durationSeconds: message.videoSeconds,
      );
    case ConversationMessageType.gift:
      return GiftMessage(
        id: message.itemId,
        msgId: message.msgId,
        clientMessageId: message.clientMessageId,
        direction: direction,
        avatarUrl: avatarUrl,
        createTimeSeconds: message.createTimeSeconds,
        deliveryStatus: deliveryStatus,
        sourceSubtype: message.messageType.subtype,
        title: message.giftTitle.isEmpty ? '礼物' : message.giftTitle,
        pictureUrl: giftPictureUrl(message.giftPicture),
        count: message.giftCount,
      );
    case ConversationMessageType.topic:
      return TopicMessage(
        id: message.itemId,
        msgId: message.msgId,
        clientMessageId: message.clientMessageId,
        direction: direction,
        avatarUrl: avatarUrl,
        createTimeSeconds: message.createTimeSeconds,
        deliveryStatus: deliveryStatus,
        sourceSubtype: message.messageType.subtype,
        tid: message.topicTid,
        content: message.topicContent,
        pictureUrl:
            ValueUtil.getQiniuUrlByFileName(
              message.topicPicture,
              thumbnail: true,
            ) ??
            '',
        authorName: message.topicAuthorName,
        authorAvatarUrl:
            ValueUtil.getQiniuUrlByFileName(
              message.topicAuthorAvatar,
              thumbnail: true,
            ) ??
            '',
        hasVideo: message.topicHasVideo,
      );
    case ConversationMessageType.voice:
      return VoiceMessage(
        id: message.itemId,
        msgId: message.msgId,
        clientMessageId: message.clientMessageId,
        direction: direction,
        avatarUrl: avatarUrl,
        createTimeSeconds: message.createTimeSeconds,
        deliveryStatus: deliveryStatus,
        uploadProgress: message.uploadProgress,
        sourceSubtype: message.messageType.subtype,
        seconds: message.voiceSeconds,
        audioPath: message.localFilePath.isEmpty ? null : message.localFilePath,
        audioUrl: message.localFilePath.isEmpty ? message.voiceUrl : null,
        hadPlay: message.isSender || message.voiceHadPlay,
      );
    case ConversationMessageType.callAudio:
      return _textMessage(
        message: message,
        direction: direction,
        avatarUrl: avatarUrl,
        deliveryStatus: deliveryStatus,
        text: '[语音通话] ${message.content}',
        sourceSubtype: message.messageType.subtype,
      );
    case ConversationMessageType.callVideo:
      return _textMessage(
        message: message,
        direction: direction,
        avatarUrl: avatarUrl,
        deliveryStatus: deliveryStatus,
        text: '[视频通话] ${message.content}',
        sourceSubtype: message.messageType.subtype,
      );
    case ConversationMessageType.text:
      return _textMessage(
        message: message,
        direction: direction,
        avatarUrl: avatarUrl,
        deliveryStatus: deliveryStatus,
        text: message.content,
        sourceSubtype: message.messageType.subtype,
        quote: _displayQuote(message),
      );
  }
}

/// 匿名瓶会话里的引用名改成匿名名，避免旧快照露出真实昵称。
ChatQuote? _displayQuote(ConversationMessage message) {
  final quote = message.quote;
  if (quote == null || !BottleChatId.isBottle(message.conversationId)) {
    return quote;
  }
  final peerQuoted =
      quote.senderUserId.isNotEmpty &&
      quote.senderUserId == message.otherUserId.trim();
  return ChatQuote(
    msgId: quote.msgId,
    senderUserId: quote.senderUserId,
    subtype: quote.subtype,
    name: peerQuoted ? BottleAnonymousDisplay.nameOf(message.otherName) : '我',
    preview: quote.preview,
    revoked: quote.revoked,
    thumb: quote.thumb,
  );
}

TextMessage _textMessage({
  required ConversationMessage message,
  required MessageDirection direction,
  required String avatarUrl,
  required MessageDeliveryStatus deliveryStatus,
  required String text,
  int sourceSubtype = 0,
  ChatQuote? quote,
}) {
  return TextMessage(
    id: message.itemId,
    msgId: message.msgId,
    clientMessageId: message.clientMessageId,
    direction: direction,
    avatarUrl: avatarUrl,
    createTimeSeconds: message.createTimeSeconds,
    deliveryStatus: deliveryStatus,
    sourceSubtype: sourceSubtype,
    text: text,
    canSpeak: message.canSpeak && direction == MessageDirection.left,
    quote: quote,
  );
}
