import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('额度接口字段能区分捞瓶上限和剩余次数', () {
    final quotaModel = BottleQuotaModel.fromJson(<String, dynamic>{
      'pick_free_limit': 3,
      'pick_today_count': 2,
      'pick_free_left': 1,
      'pick_need_pay': 0,
      'pick_coin_cost': 5,
      'throw_daily_limit': 10,
      'throw_today_count': 4,
      'throw_left': 6,
    });

    expect(quotaModel.pickFreeLimit, 3);
    expect(quotaModel.pickTodayCount, 2);
    expect(quotaModel.pickFreeLeft, 1);
    expect(quotaModel.pickNeedPay, isFalse);
    expect(quotaModel.throwDailyLimit, 10);
    expect(quotaModel.throwTodayCount, 4);
    expect(quotaModel.throwLeft, 6);
  });
}
