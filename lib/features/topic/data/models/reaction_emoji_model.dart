import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_identity.dart';

/// 表态面板里的一个表情。
class ReactionEmojiModel {
  const ReactionEmojiModel({
    required this.asset,
    required this.name,
    this.motionAsset,
    this.serverId,
  });

  /// 服务端表情 ID。接口未接入前为空，使用资源文件名里的数字作为稳定 ID。
  final String? serverId;

  String get id {
    final value = serverId?.trim();
    return value == null || value.isEmpty
        ? reactionEmojiIdFromAsset(asset)
        : value;
  }

  /// 面板里显示的图片。宫格用静帧。
  final String asset;

  /// 表情名称。
  final String name;

  /// 长按气泡里循环播放的原图。为空时用 [asset]。
  final String? motionAsset;

  /// 气泡里实际播放的图片。
  String get previewAsset => motionAsset ?? asset;
}
