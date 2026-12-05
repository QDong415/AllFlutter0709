import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/core/utils/value_util.dart';

/// 把礼物图片文件名拼成地址。只用礼物图前缀，不加缩略图参数。
/// 头像和动态图仍走 [ValueUtil.getOriginalImageUrl]。
String giftPictureUrl(String picture) {
  final value = picture.trim();
  if (value.isEmpty) {
    return '';
  }
  if (value.startsWith('http')) {
    return value;
  }
  return '${AppConfig.instance.giftPictureHttp}$value';
}

/// 礼物目录里的一项。
class GiftModel {
  const GiftModel({
    required this.giftId,
    required this.title,
    required this.picture,
    required this.price,
    this.effectFile = '',
  });

  final int giftId;
  final String title;
  final String picture;
  final int price;

  /// 动效文件。空字符串表示没有动效。
  final String effectFile;

  /// 礼物图地址。
  String get pictureUrl => giftPictureUrl(picture);

  /// 这个礼物带可播放的动效。
  bool get hasEffect => effectFile.isNotEmpty;

  factory GiftModel.fromJson(Map<String, dynamic> json) {
    return GiftModel(
      giftId: _readInt(json['giftid']),
      title: json['title']?.toString() ?? '',
      picture: json['picture']?.toString() ?? '',
      price: _readInt(json['price']),
      effectFile: json['effect_file']?.toString().trim() ?? '',
    );
  }
}

/// 一次送礼成功的结果。
class GiftSendResult {
  const GiftSendResult({
    required this.giftModel,
    required this.count,
    required this.coin,
  });

  final GiftModel giftModel;
  final int count;
  final int coin;
}

/// 某人收到的一种礼物，按礼物汇总。
class ReceivedGift {
  const ReceivedGift({
    required this.giftId,
    required this.title,
    required this.picture,
    required this.totalCount,
    required this.totalPrice,
  });

  final int giftId;
  final String title;
  final String picture;
  final int totalCount;
  final int totalPrice;

  String get pictureUrl => giftPictureUrl(picture);

  factory ReceivedGift.fromJson(Map<String, dynamic> json) {
    return ReceivedGift(
      giftId: _readInt(json['giftid']),
      title: json['title']?.toString() ?? '',
      picture: json['picture']?.toString() ?? '',
      totalCount: _readInt(json['totalcount']),
      totalPrice: _readInt(json['totalprice']),
    );
  }
}

/// 一条送礼流水。
class GiftSenderRecord {
  const GiftSenderRecord({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.title,
    required this.picture,
    required this.count,
    required this.totalPrice,
  });

  final String userId;
  final String name;
  final String avatar;
  final String title;
  final String picture;
  final int count;
  final int totalPrice;

  String get pictureUrl => giftPictureUrl(picture);

  String? get avatarUrl => ValueUtil.getOriginalImageUrl(avatar);

  factory GiftSenderRecord.fromJson(Map<String, dynamic> json) {
    return GiftSenderRecord(
      userId: json['userid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      picture: json['picture']?.toString() ?? '',
      count: _readInt(json['count']),
      totalPrice: _readInt(json['totalprice']),
    );
  }
}

/// 给某人送礼总额靠前的人。
class TopSender {
  const TopSender({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.totalPrice,
  });

  final String userId;
  final String name;
  final String avatar;
  final int totalPrice;

  String? get avatarUrl => ValueUtil.getOriginalImageUrl(avatar);

  factory TopSender.fromJson(Map<String, dynamic> json) {
    return TopSender(
      userId: json['userid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      totalPrice: _readInt(json['totalprice']),
    );
  }
}

/// 魅力榜或财富榜上的一个人。
class RankUser {
  const RankUser({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.vsend,
    required this.vcharm,
  });

  final String userId;
  final String name;
  final String avatar;
  final int vsend;
  final int vcharm;

  String? get avatarUrl => ValueUtil.getOriginalImageUrl(avatar);

  factory RankUser.fromJson(Map<String, dynamic> json) {
    return RankUser(
      userId: json['userid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      vsend: _readInt(json['vsend']),
      vcharm: _readInt(json['vcharm']),
    );
  }
}

/// 动态首页飘窗里的一条送礼。
class GiftNotifyModel {
  const GiftNotifyModel({
    required this.id,
    required this.count,
    required this.senderName,
    required this.toUserId,
    required this.toName,
    required this.toAvatar,
    required this.toGender,
    required this.title,
    required this.picture,
    required this.effectFile,
    required this.effectBytes,
    required this.effectMd5,
    required this.standard,
  });

  final int id;
  final int count;
  final String senderName;
  final String toUserId;
  final String toName;
  final String toAvatar;

  /// 收礼人性别。1 为男。
  final int toGender;
  final String title;
  final String picture;
  final String effectFile;
  final int effectBytes;
  final String effectMd5;

  /// 1 为高档礼物。飘窗里高档礼物先于普通礼物播放。
  final int standard;

  /// 礼物图地址。
  String get pictureUrl => giftPictureUrl(picture);

  /// 收礼人头像地址。
  String? get toAvatarUrl => ValueUtil.getOriginalImageUrl(toAvatar);

  /// 收礼人是男性。
  bool get receiverIsMale => toGender == 1;

  factory GiftNotifyModel.fromJson(Map<String, dynamic> json) {
    return GiftNotifyModel(
      id: _readInt(json['id']),
      count: _readInt(json['count']),
      senderName: json['name']?.toString() ?? '',
      toUserId: json['to_userid']?.toString() ?? '',
      toName: json['to_name']?.toString() ?? '',
      toAvatar: json['to_avatar']?.toString() ?? '',
      toGender: _readInt(json['to_gender']),
      title: json['title']?.toString() ?? '',
      picture: json['picture']?.toString() ?? '',
      effectFile: json['effect_file']?.toString().trim() ?? '',
      effectBytes: _readInt(json['effect_bytes']),
      effectMd5: json['effect_md5']?.toString().trim().toLowerCase() ?? '',
      standard: _readInt(json['standard']),
    );
  }
}

/// 榜单一页。
class RankPageResult {
  const RankPageResult({required this.items, required this.totalPage});

  final List<RankUser> items;
  final int totalPage;
}

/// 当前用户在某个榜上的名次。rank=0 表示未上榜。
class RankSelfResult {
  const RankSelfResult({
    required this.rank,
    required this.userId,
    required this.name,
    required this.avatar,
    required this.vcharm,
    required this.vsend,
  });

  final int rank;
  final String userId;
  final String name;
  final String avatar;
  final int vcharm;
  final int vsend;

  String? get avatarUrl => ValueUtil.getOriginalImageUrl(avatar);

  factory RankSelfResult.fromJson(Map<String, dynamic> json) {
    return RankSelfResult(
      rank: _readInt(json['rank']),
      userId: json['userid']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '',
      vcharm: _readInt(json['vcharm']),
      vsend: _readInt(json['vsend']),
    );
  }
}

int _readInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
