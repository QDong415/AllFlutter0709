import 'dart:async';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/data/gift_repository.dart';
import 'package:all_flutter0709/features/gift/presentation/controllers/gift_send_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const gift = GiftModel(
    giftId: 7,
    title: '礼物',
    picture: 'gift.png',
    price: 10,
  );

  test('submit 后不依赖 Sheet 仍能完成动态送礼并同步金币', () async {
    final repository = _FakeGiftRepository();
    AccountModel? account = _account(coin: 100);
    GiftSendResult? published;
    final coordinator = GiftSendCoordinator(
      repository: repository,
      readAccount: () => account,
      writeAccount: (next) async => account = next,
      sendChatGift: (_, _) async => null,
      publishTopicGift: (_, result) => published = result,
    );
    addTearDown(coordinator.dispose);

    final eventFuture = coordinator.events.first;
    coordinator.submit(
      const GiftSendCommand(
        toUserId: '2',
        giftModel: gift,
        count: 2,
        type: 1,
        feedId: '99',
      ),
    );
    repository.complete(80);

    final event = await eventFuture;
    expect(event.isSuccess, isTrue);
    expect(event.result?.coin, 80);
    expect(account?.coin, 80);
    expect(published?.count, 2);
  });

  test('聊天礼物扣款成功后由 Coordinator 发送聊天消息', () async {
    final repository = _FakeGiftRepository();
    AccountModel? account = _account(coin: 100);
    var chatSent = false;
    final coordinator = GiftSendCoordinator(
      repository: repository,
      readAccount: () => account,
      writeAccount: (next) async => account = next,
      sendChatGift: (command, result) async {
        chatSent = true;
        expect(command.toUserId, '2');
        expect(result.count, 1);
        return 'vip-tip';
      },
      publishTopicGift: (_, _) {},
    );
    addTearDown(coordinator.dispose);

    final eventFuture = coordinator.events.first;
    coordinator.submit(
      const GiftSendCommand(
        toUserId: '2',
        giftModel: gift,
        count: 1,
        type: 4,
        chat: GiftChatContext(peerName: '对方'),
      ),
    );
    repository.complete(90);

    final event = await eventFuture;
    expect(chatSent, isTrue);
    expect(event.chatVipTip, 'vip-tip');
    expect(event.chatMessageError, isNull);
  });

  test('UI 取消事件订阅后，已入队的送礼仍继续完成', () async {
    final repository = _FakeGiftRepository();
    AccountModel? account = _account(coin: 100);
    final published = Completer<void>();
    final coordinator = GiftSendCoordinator(
      repository: repository,
      readAccount: () => account,
      writeAccount: (next) async => account = next,
      sendChatGift: (_, _) async => null,
      publishTopicGift: (_, _) => published.complete(),
    );
    addTearDown(coordinator.dispose);

    final subscription = coordinator.events.listen((_) {});
    coordinator.submit(
      const GiftSendCommand(
        toUserId: '2',
        giftModel: gift,
        count: 1,
        type: 1,
        feedId: '99',
      ),
    );
    await subscription.cancel();
    repository.complete(90);

    await published.future;
    expect(account?.coin, 90);
  });
}

class _FakeGiftRepository extends GiftRepository {
  final Completer<int> _coinCompleter = Completer<int>();

  void complete(int coin) => _coinCompleter.complete(coin);

  @override
  Future<int> send({
    required String toUserId,
    required int giftId,
    required int count,
    required int type,
    String feedId = '0',
  }) {
    return _coinCompleter.future;
  }
}

AccountModel _account({required int coin}) {
  return AccountModel(
    userId: '1',
    mobile: '',
    name: '',
    avatar: '',
    intro: '',
    gender: 0,
    age: 0,
    cover: '',
    tags: '',
    cityId: '',
    cityName: '',
    cid: '',
    hwid: '',
    followCount: 0,
    fansCount: 0,
    topicCount: 0,
    videoCount: 0,
    follow: 0,
    coin: coin,
  );
}
