import 'dart:convert';

import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';

/// 聊天里的漂流瓶提示卡片数据。匿名和公开瓶共用。
class BottleNoticeModel {
  const BottleNoticeModel({
    required this.anonymous,
    required this.bottleContent,
    this.pickerName = '',
    this.throwerName = '',
    this.pickerView = false,
    this.bottleSubtype = 1,
    this.filename = '',
    this.mediaMap = const <String, dynamic>{},
    this.msgId = 0,
    this.fid = 0,
  });

  /// 匿名瓶提示。公开瓶为 false。
  final bool anonymous;

  /// 瓶子正文。附件瓶可以没有附言。
  final String bottleContent;

  /// 公开瓶捞瓶人昵称。
  final String pickerName;

  /// 公开瓶扔瓶人昵称。
  final String throwerName;

  /// 当前用户是匿名瓶捞瓶人。底部说明和扔瓶人不同。
  final bool pickerView;

  /// 瓶子原始类型：文字、图片、语音或视频。
  final int bottleSubtype;

  /// 附件文件名。文字瓶为空。
  final String filename;

  /// 附件宽高、封面、时长。
  final Map<String, dynamic> mediaMap;

  /// 提示卡片消息 id，语音播放用来区分条目。
  final int msgId;

  /// 扔瓶人表态。0 表示未选。
  final int fid;

  /// 卡片标题。
  String get title => anonymous ? '匿名漂流瓶' : '漂流瓶';

  /// 是否为图片瓶。
  bool get isImage =>
      bottleSubtype == ConversationMessageType.image.subtype &&
      filename.trim().isNotEmpty;

  /// 是否为语音瓶。
  bool get isVoice =>
      bottleSubtype == ConversationMessageType.voice.subtype &&
      filename.trim().isNotEmpty;

  /// 是否为视频瓶。
  bool get isVideo =>
      bottleSubtype == ConversationMessageType.video.subtype &&
      filename.trim().isNotEmpty;

  /// 卡片里要展示图片、语音或视频。
  bool get hasMedia => isImage || isVoice || isVideo;

  /// 瓶子正文。没有正文也没有附件时用占位，避免白框空白。
  String get displayContent {
    final content = bottleContent.trim();
    if (content.isNotEmpty) {
      return content;
    }
    if (hasMedia) {
      return '';
    }
    return '漂流瓶';
  }

  /// 语音时长（秒）。
  int get voiceSeconds {
    final duration = int.tryParse('${mediaMap['duration'] ?? ''}');
    if (duration != null && duration > 0) {
      return duration;
    }
    return 1;
  }

  /// 图片或视频封面宽。
  int? get mediaWidth => int.tryParse('${mediaMap['width'] ?? ''}');

  /// 图片或视频封面高。
  int? get mediaHeight => int.tryParse('${mediaMap['height'] ?? ''}');

  /// 视频封面文件名。
  String get videoCover => mediaMap['cover']?.toString().trim() ?? '';

  /// 卡片底部说明。
  String get caption {
    if (anonymous) {
      if (pickerView) {
        return '你捞起了一只匿名漂流瓶';
      }
      return '有人捞起了你的瓶子\n双方都看不到对方的头像昵称';
    }
    final picker = pickerName.trim();
    final thrower = throwerName.trim();
    if (picker.isEmpty || thrower.isEmpty) {
      return '有人打开了这只漂流瓶';
    }
    return '「$picker」打开了「$thrower」发的瓶子';
  }

  /// 从消息 extend 读出卡片字段。
  factory BottleNoticeModel.fromMessage(ConversationMessage message) {
    final jsonMap = _decodeExtend(message.extend);
    if (jsonMap == null) {
      return BottleNoticeModel(
        anonymous: false,
        bottleContent: '',
        pickerView: message.anonymousView,
        filename: message.filename,
        msgId: message.msgId,
      );
    }
    final kind = jsonMap['kind']?.toString().trim() ?? '';
    final filename = jsonMap['filename']?.toString().trim() ?? '';
    return BottleNoticeModel(
      anonymous: kind == 'anonymous',
      bottleContent: jsonMap['bottle_content']?.toString().trim() ?? '',
      pickerName: jsonMap['picker_name']?.toString().trim() ?? '',
      throwerName: jsonMap['thrower_name']?.toString().trim() ?? '',
      pickerView: message.anonymousView,
      bottleSubtype: _readInt(jsonMap['bottle_subtype'], fallback: 1),
      filename: filename.isNotEmpty ? filename : message.filename,
      mediaMap: _mediaMapOf(jsonMap),
      msgId: message.msgId,
      fid: _readInt(jsonMap['fid']),
    );
  }

  static Map<String, dynamic> _mediaMapOf(Map<String, dynamic> jsonMap) {
    final media = jsonMap['media'];
    if (media is Map<String, dynamic>) {
      return media;
    }
    if (media is Map) {
      return media.map((key, value) => MapEntry(key.toString(), value));
    }
    final mediaExtend = jsonMap['media_extend']?.toString() ?? '';
    return _decodeExtend(mediaExtend) ?? const <String, dynamic>{};
  }

  static int _readInt(Object? raw, {int fallback = 0}) {
    if (raw is int) {
      return raw;
    }
    if (raw is num) {
      return raw.toInt();
    }
    return int.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  static Map<String, dynamic>? _decodeExtend(String extend) {
    final raw = extend.trim();
    if (raw.isEmpty) {
      return null;
    }
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, dynamic>) {
        return json;
      }
      if (json is Map) {
        return json.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return null;
  }
}
