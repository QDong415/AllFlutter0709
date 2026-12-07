import 'package:all_flutter0709/core/utils/value_util.dart';

/// 买过这条金币照片的人。
class CoinPhotoBuyer {
  const CoinPhotoBuyer({
    required this.userId,
    required this.name,
    required this.avatar,
  });

  final String userId;
  final String name;
  final String avatar;

  /// 头像地址。空对象名时为空。
  String? get avatarUrl => ValueUtil.getOriginalImageUrl(avatar);

  factory CoinPhotoBuyer.fromJson(Map<String, dynamic> json) {
    return CoinPhotoBuyer(
      userId: json['userid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
    );
  }
}

/// 详情页购买人一行需要的数据。
class CoinPhotoBuyerPreview {
  const CoinPhotoBuyerPreview({
    required this.visible,
    required this.onlyYou,
    required this.count,
    required this.buyerList,
  });

  /// 当前用户能不能看到购买人。旧动态和关掉开关的非发帖人是 false。
  final bool visible;

  /// 开关关闭，只有发帖人能看到。
  final bool onlyYou;

  /// 购买记录条数。
  final int count;

  /// 最新的购买人，最多 5 个。
  final List<CoinPhotoBuyer> buyerList;

  factory CoinPhotoBuyerPreview.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['users'];
    final buyerList = rawUsers is List
        ? rawUsers
              .whereType<Map>()
              .map(
                (item) => CoinPhotoBuyer.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <CoinPhotoBuyer>[];
    return CoinPhotoBuyerPreview(
      visible: json['visible']?.toString() == '1',
      onlyYou: json['onlyyou']?.toString() == '1',
      count: int.tryParse(json['count']?.toString() ?? '') ?? 0,
      buyerList: buyerList,
    );
  }
}
