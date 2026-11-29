import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_identity.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';

/// 一条表态：表情图片和人数。
class FeelingModel {
  const FeelingModel({
    required this.image,
    required this.count,
    this.serverId,
    this.name,
  });

  /// 服务端表情 ID。接口未接入前为空，使用资源文件名里的数字作为稳定 ID。
  final String? serverId;

  /// 服务端表情名称。接口未接入前从资源文件名读取。
  final String? name;

  String get id {
    final value = serverId?.trim();
    return value == null || value.isEmpty
        ? reactionEmojiIdFromAsset(image)
        : value;
  }

  String get displayName {
    final value = name?.trim();
    return value == null || value.isEmpty
        ? reactionEmojiNameFromAsset(image)
        : value;
  }

  /// 表情图片。当前是本地 asset 路径。
  final String image;

  /// 表态人数。
  final int count;

  FeelingModel copyWith({
    String? image,
    int? count,
    String? serverId,
    String? name,
  }) {
    return FeelingModel(
      image: image ?? this.image,
      count: count ?? this.count,
      serverId: serverId ?? this.serverId,
      name: name ?? this.name,
    );
  }

  factory FeelingModel.fromReaction(ReactionEmojiModel reaction) {
    return FeelingModel(
      image: reaction.previewAsset,
      count: 1,
      serverId: reaction.serverId,
      name: reaction.name,
    );
  }

  /// 客户端乐观表态：已有项原位加一；新项插入第 0 位。
  static List<FeelingModel> addReaction(
    List<FeelingModel> current,
    ReactionEmojiModel reaction, {
    int visibleLimit = 5,
  }) {
    final result = List<FeelingModel>.of(current);
    final index = result.indexWhere((item) => item.id == reaction.id);
    if (index >= 0 && index < visibleLimit) {
      final old = result[index];
      result[index] = old.copyWith(count: old.count + 1);
    } else if (index >= visibleLimit) {
      final old = result.removeAt(index);
      result.insert(0, old.copyWith(count: old.count + 1));
    } else {
      result.insert(0, FeelingModel.fromReaction(reaction));
    }
    return List<FeelingModel>.unmodifiable(result);
  }

  /// 写死的预览表态。接口还没有这组数据时，解析动态先挂上。
  static const List<FeelingModel> previewList = <FeelingModel>[
    FeelingModel(image: 'assets/emoji/reaction/66_爱心.png', count: 124),
    FeelingModel(image: 'assets/emoji/reaction/277_汪汪.png', count: 15),
    FeelingModel(image: 'assets/emoji/reaction/271_吃瓜.png', count: 9),
    FeelingModel(image: 'assets/emoji/reaction/49_拥抱.gif', count: 8),
    FeelingModel(image: 'assets/emoji/reaction/319_比心.png', count: 4),
  ];
}
