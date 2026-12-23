import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_pick_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const quotaModel = BottleQuotaModel(
    pickFreeLimit: 3,
    pickTodayCount: 1,
    pickFreeLeft: 2,
    pickNeedPay: false,
    pickCoinCost: 5,
    throwDailyLimit: 10,
    throwTodayCount: 0,
    throwLeft: 10,
  );

  test('公开瓶进聊天用真实对方 userid', () {
    const resultModel = BottlePickResultModel(
      bid: 8,
      subtype: 1,
      content: '海边的风',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: false,
      peerUserId: '49',
      peerName: '木光',
      peerAvatar: '',
      msgId: 12,
      quotaModel: quotaModel,
      paidCoin: 0,
      coin: 10,
    );
    expect(BottlePickHelper.peerUserIdOf(resultModel), '49');
    expect(BottlePickHelper.conversationIdOf(resultModel), '49');
  });

  test('匿名瓶进独立会话，发送仍用真实对方 userid', () {
    const resultModel = BottlePickResultModel(
      bid: 9,
      subtype: 1,
      content: '匿名一句',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: true,
      peerUserId: '419923',
      peerName: '匿名漂流瓶090705',
      peerAvatar: '',
      peerGender: 1,
      bottleChat: 'bottle_9_419923',
      msgId: 21,
      quotaModel: quotaModel,
      paidCoin: 0,
      coin: 10,
    );
    expect(BottlePickHelper.peerUserIdOf(resultModel), '419923');
    expect(BottlePickHelper.conversationIdOf(resultModel), 'bottle_9_419923');
    expect(
      BottlePickHelper.chatLocationOf(resultModel),
      '/conversation/chat/bottle_9_419923',
    );
  });

  test('漂流瓶会话 id 能解析出对方 userid', () {
    final parts = BottleChatId.parse('bottle_123_419923');
    expect(parts?.bid, 123);
    expect(parts?.peerUserId, '419923');
    expect(BottleChatId.peerUserIdOf('bottle_123_419923'), '419923');
    expect(BottleChatId.peerUserIdOf('49'), '49');
    expect(BottleChatId.isBottle('49'), isFalse);
  });
}
