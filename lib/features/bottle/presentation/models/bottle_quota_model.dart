/// 今日捞瓶、扔瓶额度。上限是配置值，剩余才跟当前账号有关。
class BottleQuotaModel {
  const BottleQuotaModel({
    required this.pickFreeLimit,
    required this.pickTodayCount,
    required this.pickFreeLeft,
    required this.pickNeedPay,
    required this.pickCoinCost,
    required this.throwDailyLimit,
    required this.throwTodayCount,
    required this.throwLeft,
  });

  /// 每天免费捞瓶上限。
  final int pickFreeLimit;

  /// 今天已经捞到的次数。
  final int pickTodayCount;

  /// 今天还剩的免费捞瓶次数。
  final int pickFreeLeft;

  /// 再捞是否需要付费。
  final bool pickNeedPay;

  /// 超出免费捞瓶次数后，再捞一次要付的金币。
  final int pickCoinCost;

  /// 每天最多扔瓶上限。
  final int throwDailyLimit;

  /// 今天已经扔出的次数。
  final int throwTodayCount;

  /// 今天还能扔几只瓶子。
  final int throwLeft;

  factory BottleQuotaModel.fromJson(Object? json) {
    final jsonMap = json is Map ? json : const <String, dynamic>{};
    return BottleQuotaModel(
      pickFreeLimit: _readInt(jsonMap['pick_free_limit'], fallback: 3),
      pickTodayCount: _readInt(jsonMap['pick_today_count']),
      pickFreeLeft: _readInt(jsonMap['pick_free_left'], fallback: 3),
      pickNeedPay: _readInt(jsonMap['pick_need_pay']) == 1,
      pickCoinCost: _readInt(jsonMap['pick_coin_cost'], fallback: 5),
      throwDailyLimit: _readInt(jsonMap['throw_daily_limit'], fallback: 10),
      throwTodayCount: _readInt(jsonMap['throw_today_count']),
      throwLeft: _readInt(jsonMap['throw_left'], fallback: 10),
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
