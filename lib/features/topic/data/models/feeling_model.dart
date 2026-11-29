import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_identity.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_catalog.dart';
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

  /// 服务端只下发 fid/count，图片和名称继续使用客户端内置目录。
  static FeelingModel? tryFromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final fid = json['fid']?.toString().trim() ?? '';
    final reaction = ReactionEmojiCatalog.findById(fid);
    if (fid.isEmpty || reaction == null) {
      return null;
    }
    final count = int.tryParse(json['count']?.toString() ?? '') ?? 0;
    if (count <= 0) {
      return null;
    }
    return FeelingModel(
      image: reaction.previewAsset,
      count: count,
      serverId: fid,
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

}
