import 'dart:convert';

import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';

/// 文字消息 `extend.quote` 里的引用快照。
///
/// 只记录发送当时的摘要。原消息后来被本地删除时不改这份快照；
/// 原消息被撤回时，由本机把 [preview] 改成 [revokedLabel]。
class ChatQuote {
  const ChatQuote({
    required this.msgId,
    required this.senderUserId,
    required this.subtype,
    required this.name,
    required this.preview,
    required this.revoked,
    this.thumb = '',
  });

  /// 引用摘要最长字符数。按可见字符计，避免把表情码截成半个。
  static const previewLimit = 40;

  /// 原消息撤回后，引用块只显示这一句。
  static const revokedLabel = '引用内容已撤回';

  /// 被引用消息的服务端 id。定位只用它，不用本地 client_messageid。
  final int msgId;

  /// 被引用消息发送方的 userid。
  final String senderUserId;

  /// 被引用消息的 subtype。用来决定点进去是滚到气泡还是打开画廊。
  final int subtype;

  /// 发送当时的昵称。引用自己的消息时是自己的昵称，不是会话里对方的名字。
  final String name;

  /// 一行摘要。撤回后改为 [revokedLabel]。
  final String preview;

  /// 原消息是否已撤回。
  final bool revoked;

  /// 图片、视频封面或动态配图的文件名。没有则为空。
  final String thumb;

  /// 文字、图片、语音、视频、动态、礼物可以引用。通话、提示、撤回不行。
  static bool isQuotableSubtype(int subtype) {
    return subtype == ConversationMessageType.text.subtype ||
        subtype == ConversationMessageType.image.subtype ||
        subtype == ConversationMessageType.voice.subtype ||
        subtype == ConversationMessageType.gift.subtype ||
        subtype == ConversationMessageType.topic.subtype ||
        subtype == ConversationMessageType.video.subtype;
  }

  /// 文字、图片、语音、视频、动态、礼物可以引用。通话、提示、撤回不行。
  static bool isQuotableType(ConversationMessageType type) {
    return isQuotableSubtype(type.subtype);
  }

  /// 点进去打开画廊。已撤回的不再打开。
  bool get opensImage =>
      !revoked && subtype == ConversationMessageType.image.subtype;

  /// 从一条已送达消息生成快照。发送中、失败或不可引用的类型返回 null。
  /// 匿名瓶会话传入 [anonymousSelfName] 和 [anonymousPeerName]，避免引用露出真实昵称。
  static ChatQuote? fromMessage({
    required ConversationMessage message,
    required String myUserId,
    required String myName,
    String? anonymousSelfName,
    String? anonymousPeerName,
  }) {
    if (message.msgId <= 0 ||
        message.status != ConversationMessageStatus.sent) {
      return null;
    }
    if (!isQuotableType(message.messageType)) {
      return null;
    }
    final senderUserId = message.isSender
        ? myUserId.trim()
        : message.otherUserId.trim();
    if (senderUserId.isEmpty) {
      return null;
    }
    final name = message.isSender
        ? _nameOr(anonymousSelfName ?? myName, '我')
        : _nameOr(anonymousPeerName ?? message.otherName, '对方');
    return ChatQuote(
      msgId: message.msgId,
      senderUserId: senderUserId,
      subtype: message.messageType.subtype,
      name: name,
      preview: previewOf(message),
      revoked: false,
      thumb: _thumbOf(message),
    );
  }

  /// 引用块上的一行摘要。
  static String previewOf(ConversationMessage message) {
    switch (message.messageType) {
      case ConversationMessageType.text:
        return clipPreview(message.content);
      case ConversationMessageType.image:
        return '[图片]';
      case ConversationMessageType.voice:
        final seconds = message.voiceSeconds;
        return seconds > 0 ? '[语音] $seconds″' : '[语音]';
      case ConversationMessageType.video:
        return '[视频]';
      case ConversationMessageType.gift:
        final title = message.giftTitle.trim();
        return title.isEmpty ? '[礼物]' : clipPreview('[礼物] $title');
      case ConversationMessageType.topic:
        final content = message.topicContent.trim();
        return content.isEmpty ? '[动态]' : clipPreview(content);
      case ConversationMessageType.tips:
      case ConversationMessageType.bottle:
      case ConversationMessageType.recall:
      case ConversationMessageType.callAudio:
      case ConversationMessageType.callVideo:
        return '';
    }
  }

  /// 把空白收成一行，并截到 [previewLimit] 个字符。
  ///
  /// 截断点落在未闭合的 `[表情]` 时，退回到这个表情码之前。
  static String clipPreview(String text) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final runes = flat.runes.toList(growable: false);
    if (runes.length <= previewLimit) {
      return flat;
    }
    final clipped = String.fromCharCodes(runes.take(previewLimit));
    final open = clipped.lastIndexOf('[');
    final close = clipped.lastIndexOf(']');
    if (open >= 0 && open > close) {
      final trimmed = clipped.substring(0, open).trimRight();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return clipped;
  }

  /// 从已经解析好的 extend 里读 quote。没有或字段坏了返回 null。
  static ChatQuote? fromExtendMap(Map<String, dynamic>? root) {
    final raw = root?['quote'];
    if (raw is! Map) {
      return null;
    }
    return _fromQuoteMap(raw);
  }

  /// 读文字消息 extend 里的 quote。没有或字段坏了返回 null，正文仍可显示。
  static ChatQuote? tryParseExtend(String extend) {
    return fromExtendMap(_decodeMap(extend));
  }

  /// 把引用写进 extend，并保留原来的其他键。
  String mergeIntoExtend(String extend) {
    final root = _decodeMap(extend) ?? <String, dynamic>{};
    root['quote'] = toJson();
    return jsonEncode(root);
  }

  /// 气泡外面那一行。有缩略图时不再重复「[图片]」「[视频]」。
  String get outsideLabel {
    if (revoked) {
      return revokedLabel;
    }
    final body = _outsidePreview;
    if (name.isEmpty) {
      return body;
    }
    if (body.isEmpty) {
      return '$name：';
    }
    return '$name：$body';
  }

  /// 输入栏上的一行：昵称加摘要。已撤回时只显示撤回文案。
  String get stripLabel {
    if (revoked) {
      return revokedLabel;
    }
    if (name.isEmpty) {
      return preview;
    }
    if (preview.isEmpty) {
      return name;
    }
    return '$name：$preview';
  }

  /// 若这份 extend 引用了 [msgId] 且发送方一致，返回改写后的 extend。
  static String? revokeInExtend(
    String extend, {
    required int msgId,
    required String senderUserId,
  }) {
    if (msgId <= 0) {
      return null;
    }
    final root = _decodeMap(extend);
    if (root == null) {
      return null;
    }
    final raw = root['quote'];
    if (raw is! Map) {
      return null;
    }
    final quote = _fromQuoteMap(raw);
    if (quote == null || quote.revoked || quote.msgId != msgId) {
      return null;
    }
    final expectedSender = senderUserId.trim();
    if (expectedSender.isNotEmpty &&
        quote.senderUserId.isNotEmpty &&
        quote.senderUserId != expectedSender) {
      return null;
    }
    root['quote'] = ChatQuote(
      msgId: quote.msgId,
      senderUserId: quote.senderUserId,
      subtype: quote.subtype,
      name: quote.name,
      preview: revokedLabel,
      revoked: true,
      thumb: quote.thumb,
    ).toJson();
    return jsonEncode(root);
  }

  /// 在当前会话里按 msgid 和发送方找原消息。已撤回的不返回。
  static ConversationMessage? findTarget({
    required ChatQuote quote,
    required List<ConversationMessage> messageList,
    required String myUserId,
  }) {
    if (quote.revoked || quote.msgId <= 0) {
      return null;
    }
    final selfId = myUserId.trim();
    for (final message in messageList) {
      if (message.msgId != quote.msgId || message.isRecall) {
        continue;
      }
      final senderUserId = message.isSender
          ? selfId
          : message.otherUserId.trim();
      if (quote.senderUserId.isNotEmpty && senderUserId != quote.senderUserId) {
        continue;
      }
      return message;
    }
    return null;
  }

  /// 写入 extend.quote 的对象。
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'msgid': msgId,
      'userid': senderUserId,
      'subtype': subtype,
      'name': name,
      'preview': preview,
      'revoked': revoked ? 1 : 0,
      if (thumb.isNotEmpty) 'thumb': thumb,
    };
  }

  /// 有图时，气泡外不再把占位文案和缩略图叠在一起。
  String get _outsidePreview {
    if (thumb.isNotEmpty &&
        (preview == '[图片]' || preview == '[视频]' || preview == '[动态]')) {
      return '';
    }
    return preview;
  }

  static String _thumbOf(ConversationMessage message) {
    switch (message.messageType) {
      case ConversationMessageType.image:
        return message.filename.trim();
      case ConversationMessageType.video:
        return message.videoCover.trim();
      case ConversationMessageType.topic:
        return message.topicPicture.trim();
      case ConversationMessageType.text:
      case ConversationMessageType.voice:
      case ConversationMessageType.gift:
      case ConversationMessageType.tips:
      case ConversationMessageType.bottle:
      case ConversationMessageType.recall:
      case ConversationMessageType.callAudio:
      case ConversationMessageType.callVideo:
        return '';
    }
  }

  static ChatQuote? _fromQuoteMap(Map<dynamic, dynamic> raw) {
    final msgId = _readInt(raw['msgid']);
    if (msgId <= 0) {
      return null;
    }
    final revoked = _readFlag(raw['revoked']);
    return ChatQuote(
      msgId: msgId,
      senderUserId: raw['userid']?.toString().trim() ?? '',
      subtype: _readInt(raw['subtype']),
      name: raw['name']?.toString().trim() ?? '',
      preview: revoked
          ? revokedLabel
          : (raw['preview']?.toString() ?? '').trim(),
      revoked: revoked,
      thumb: raw['thumb']?.toString().trim() ?? '',
    );
  }

  static Map<String, dynamic>? _decodeMap(String extend) {
    final trimmed = extend.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final json = jsonDecode(trimmed);
      if (json is! Map) {
        return null;
      }
      return json.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      return null;
    }
  }

  static String _nameOr(String name, String fallback) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? fallback : trimmed;
  }

  static int _readInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _readFlag(Object? value) {
    return value == 1 || value == '1' || value == true;
  }
}
