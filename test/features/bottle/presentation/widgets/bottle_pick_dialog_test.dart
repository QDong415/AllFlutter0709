import 'dart:async';

import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_pay_dialog.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_result_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('免费次数用完后弹出支付确认', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickPayDialog(context, coinCost: 5);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('今日免费捞瓶次数已用完'), findsOneWidget);
    expect(find.text('再捞一次需要支付 5 金币'), findsOneWidget);
    expect(find.text('支付 5 金币'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottle-pick-pay-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('今日免费捞瓶次数已用完'), findsNothing);
  });

  testWidgets('捞到瓶子后先展示内容和回复按钮', (tester) async {
    const resultModel = BottlePickResultModel(
      bid: 8,
      subtype: 1,
      content: '海边的风吹过来了',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: false,
      peerUserId: '12',
      peerName: '木光',
      peerAvatar: '',
      msgId: 3,
      quotaModel: BottleQuotaModel(
        pickFreeLimit: 3,
        pickTodayCount: 1,
        pickFreeLeft: 2,
        pickNeedPay: false,
        pickCoinCost: 5,
        throwDailyLimit: 10,
        throwTodayCount: 0,
        throwLeft: 10,
      ),
      paidCoin: 0,
      coin: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickResultDialog(context, resultModel: resultModel);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('捞到一只漂流瓶'), findsNothing);
    expect(find.byKey(const Key('bottle-pick-result-close')), findsNothing);
    expect(find.text('木光'), findsOneWidget);
    expect(find.text('海边的风吹过来了'), findsOneWidget);
    expect(find.text('扔回海里'), findsOneWidget);
    expect(find.text('回复'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottle-pick-result-reply')));
    await tester.pumpAndSettle();
    expect(find.text('木光'), findsNothing);
  });

  testWidgets('回复 loading 时扔回海里不能点', (tester) async {
    const resultModel = BottlePickResultModel(
      bid: 8,
      subtype: 1,
      content: '海边的风吹过来了',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: false,
      peerUserId: '12',
      peerName: '木光',
      peerAvatar: '',
      msgId: 3,
      quotaModel: BottleQuotaModel(
        pickFreeLimit: 3,
        pickTodayCount: 1,
        pickFreeLeft: 2,
        pickNeedPay: false,
        pickCoinCost: 5,
        throwDailyLimit: 10,
        throwTodayCount: 0,
        throwLeft: 10,
      ),
      paidCoin: 0,
      coin: 10,
    );
    final replyHold = Completer<void>();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickResultDialog(
                  context,
                  resultModel: resultModel,
                  onReply: () => replyHold.future,
                );
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottle-pick-result-reply')));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('回复'), findsNothing);
    await tester.tap(find.byKey(const Key('bottle-pick-result-throw-back')));
    await tester.pump();
    expect(find.text('木光'), findsOneWidget);

    replyHold.complete();
    await tester.pumpAndSettle();
    expect(find.text('木光'), findsNothing);
  });

  testWidgets('点扔回海里会关掉结果弹框', (tester) async {
    const resultModel = BottlePickResultModel(
      bid: 8,
      subtype: 1,
      content: '海边的风吹过来了',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: false,
      peerUserId: '12',
      peerName: '木光',
      peerAvatar: '',
      msgId: 0,
      quotaModel: BottleQuotaModel(
        pickFreeLimit: 3,
        pickTodayCount: 1,
        pickFreeLeft: 2,
        pickNeedPay: false,
        pickCoinCost: 5,
        throwDailyLimit: 10,
        throwTodayCount: 0,
        throwLeft: 10,
      ),
      paidCoin: 0,
      coin: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickResultDialog(context, resultModel: resultModel);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottle-pick-result-throw-back')));
    await tester.pumpAndSettle();
    expect(find.text('木光'), findsNothing);
    expect(find.text('扔回海里'), findsNothing);
  });

  testWidgets('匿名瓶结果弹框展示带时分秒的匿名昵称', (tester) async {
    const resultModel = BottlePickResultModel(
      bid: 9,
      subtype: 1,
      content: '夜里的海风',
      filename: '',
      extend: '',
      fid: 0,
      anonymous: true,
      peerUserId: '419923',
      peerName: '匿名漂流瓶090705',
      peerAvatar: '',
      peerGender: 2,
      bottleChat: 'bottle_9_419923',
      msgId: 4,
      quotaModel: BottleQuotaModel(
        pickFreeLimit: 3,
        pickTodayCount: 1,
        pickFreeLeft: 2,
        pickNeedPay: false,
        pickCoinCost: 5,
        throwDailyLimit: 10,
        throwTodayCount: 0,
        throwLeft: 10,
      ),
      paidCoin: 0,
      coin: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickResultDialog(context, resultModel: resultModel);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('匿名漂流瓶090705'), findsOneWidget);
    expect(find.text('夜里的海风'), findsOneWidget);
  });

  testWidgets('语音瓶结果弹框展示可点击的语音条', (tester) async {
    const resultModel = BottlePickResultModel(
      bid: 9,
      subtype: 3,
      content: '不用看来来来掘金',
      filename: '1797999753854.wav',
      extend: '{"duration":"3"}',
      fid: 0,
      anonymous: false,
      peerUserId: '802075',
      peerName: '2093木光',
      peerAvatar: '',
      msgId: 0,
      quotaModel: BottleQuotaModel(
        pickFreeLimit: 3,
        pickTodayCount: 1,
        pickFreeLeft: 2,
        pickNeedPay: false,
        pickCoinCost: 5,
        throwDailyLimit: 10,
        throwTodayCount: 0,
        throwLeft: 10,
      ),
      paidCoin: 0,
      coin: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottlePickResultDialog(context, resultModel: resultModel);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('不用看来来来掘金'), findsOneWidget);
    expect(find.byKey(const Key('bottle-pick-result-voice')), findsOneWidget);
    expect(find.text('3"'), findsOneWidget);
  });
}
