import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';

/// 捞到的一只漂流瓶。公开瓶带对方资料；匿名瓶带真实 userid、匿名昵称和性别。
class BottlePickResultModel {
  const BottlePickResultModel({
    required this.bid,
    required this.subtype,
    required this.content,
    required this.filename,
    required this.extend,
    required this.fid,
    required this.anonymous,
    required this.peerUserId,
    required this.peerName,
    required this.peerAvatar,
    required this.msgId,
    required this.quotaModel,
    required this.paidCoin,
    required this.coin,
    this.peerGender = 0,
    this.bottleChat = '',
  });

  final int bid;
  final int subtype;
  final String content;
  final String filename;
  final String extend;
  final int fid;
  final bool anonymous;
  final String peerUserId;
  final String peerName;
  final String peerAvatar;
  final int peerGender;
  final String bottleChat;
  final int msgId;
  final BottleQuotaModel quotaModel;
  final int paidCoin;
  final int coin;

  factory BottlePickResultModel.fromJson(Object? json) {
    final jsonMap = json is Map ? json : const <String, dynamic>{};
    return BottlePickResultModel(
      bid: _readInt(jsonMap['bid']),
      subtype: _readInt(jsonMap['subtype'], fallback: 1),
      content: jsonMap['content']?.toString() ?? '',
      filename: jsonMap['filename']?.toString() ?? '',
      extend: jsonMap['extend']?.toString() ?? '',
      fid: _readInt(jsonMap['fid']),
      anonymous: _readInt(jsonMap['anonymous']) == 1,
      peerUserId: jsonMap['peer_userid']?.toString() ?? '',
      peerName: jsonMap['peer_name']?.toString() ?? '',
      peerAvatar: jsonMap['peer_avatar']?.toString() ?? '',
      peerGender: _readInt(jsonMap['peer_gender']),
      bottleChat: jsonMap['bottle_chat']?.toString() ?? '',
      msgId: _readInt(jsonMap['msgid']),
      quotaModel: BottleQuotaModel.fromJson(jsonMap),
      paidCoin: _readInt(jsonMap['paid_coin']),
      coin: _readInt(jsonMap['coin']),
    );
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
}
