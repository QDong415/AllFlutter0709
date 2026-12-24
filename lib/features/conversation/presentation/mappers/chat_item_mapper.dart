import 'dart:io';

import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_display.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_reveal_extend.dart';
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
  int myGender = 0,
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
    items.add(
      _mapMessage(
        message,
        myAvatar: myAvatar,
        peerAvatar: peerAvatar,
        myGender: myGender,
      ),
    );
    previous = message;
  }

  return items;
}

ChatItem _mapMessage(
  ConversationMessage message, {
  required String myAvatar,
  required String peerAvatar,
  required int myGender,
}) {
  final direction = message.isSender
      ? MessageDirection.right
      : MessageDirection.left;
  final avatarUrl = BottleChatId.isBottle(message.conversationId)
      ? _bottleAvatarUrl(
          message,
          myAvatar: myAvatar,
          peerAvatar: peerAvatar,
          myGender: myGender,
        )
      : _regularAvatarUrl(message, myAvatar: myAvatar, peerAvatar: peerAvatar);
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

/// 普通私聊头像：自己用传入头像，对方用消息头像，空则回退会话头像。
String _regularAvatarUrl(
  ConversationMessage message, {
  required String myAvatar,
  required String peerAvatar,
}) {
  final hidePeerIdentity = !message.isSender && message.anonymousView;
  final avatarFileName = message.isSender
      ? myAvatar
      : (message.otherPhoto.isNotEmpty ? message.otherPhoto : peerAvatar);
  if (hidePeerIdentity) {
    return BottleAnonymousDisplay.avatarOf(message.peerGender);
  }
  if (BottleAnonymousAvatar.isAssetPath(avatarFileName)) {
    return avatarFileName;
  }
  return ValueUtil.getQiniuUrlByFileName(avatarFileName, thumbnail: true) ?? '';
}

/// 匿名瓶气泡头像：带现身标记的消息显示真实头像，其余仍用匿名图。
String _bottleAvatarUrl(
  ConversationMessage message, {
  required String myAvatar,
  required String peerAvatar,
  required int myGender,
}) {
  final revealed = BottleRevealExtend.hasFlag(message.extend);
  if (message.isSender) {
    if (revealed && myAvatar.trim().isNotEmpty) {
      return ValueUtil.getQiniuUrlByFileName(myAvatar, thumbnail: true) ??
          myAvatar;
    }
    return BottleAnonymousAvatar.assetOf(myGender);
  }
  if (revealed && peerAvatar.trim().isNotEmpty) {
    if (BottleAnonymousAvatar.isAssetPath(peerAvatar)) {
      return peerAvatar;
    }
    return ValueUtil.getQiniuUrlByFileName(peerAvatar, thumbnail: true) ??
        peerAvatar;
  }
  return BottleAnonymousDisplay.avatarOf(message.peerGender);
}

/// 匿名瓶会话里的引用名。对方已现身且引用对方时，改用对方真实昵称。
ChatQuote? _displayQuote(ConversationMessage message) {
  final quote = message.quote;
  if (quote == null || !BottleChatId.isBottle(message.conversationId)) {
    return quote;
  }
  final peerQuoted =
      quote.senderUserId.isNotEmpty &&
      quote.senderUserId == message.otherUserId.trim();
  final peerRevealed = BottleRevealStore.peerRevealed(message.conversationId);
  final peerRealName = BottleRevealStore.peerNameOf(message.conversationId);
  final peerName = peerRevealed && peerRealName.isNotEmpty
      ? peerRealName
      : BottleAnonymousDisplay.nameOf(message.otherName);
  return ChatQuote(
    msgId: quote.msgId,
    senderUserId: quote.senderUserId,
    subtype: quote.subtype,
    name: peerQuoted ? peerName : '我',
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
