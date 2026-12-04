import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_sheet_tile.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/feeling_lcd_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('单价不到 51 时提示最少凑够件数', () {
    expect(giftBroadcastTooltip(10), '\u3164x 6 即可全服广播\u3164');
    expect(giftBroadcastTooltip(50), '\u3164x 2 即可全服广播\u3164');
    expect(giftBroadcastTooltip(1), '\u3164x 51 即可全服广播\u3164');
  });

  test('单价达到 51 时不凑件数，点选文案是全服广播', () {
    expect(giftBroadcastTooltip(51), isNull);
    expect(giftBroadcastTooltip(52), isNull);
    expect(giftBroadcastTooltip(0), isNull);
    expect(giftDirectBroadcastTooltip, '全服广播');
  });

  test('这一下超过 51 且本礼物还没提示过才弹返回首页', () {
    expect(
      shouldShowGiftHomeEffectHint(spent: 52, alreadyShown: false),
      isTrue,
    );
    expect(
      shouldShowGiftHomeEffectHint(spent: 51, alreadyShown: false),
      isFalse,
    );
    expect(
      shouldShowGiftHomeEffectHint(spent: 100, alreadyShown: true),
      isFalse,
    );
    expect(giftHomeEffectTooltip, '\u3164返回首页看礼物特效\u3164');
  });

  testWidgets('有动效文件的礼物在图片右下角显示动效', (tester) async {
    const gift = GiftModel(
      giftId: 3,
      title: '玫瑰',
      picture: '',
      price: 10,
      effectFile: 'rose.mp4',
    );
    await tester.pumpWidget(_tile(gift, selected: false, tooltipNonce: 0));

    expect(find.text('动效'), findsOneWidget);
  });

  testWidgets('点选便宜礼物后在上方弹出凑件数气泡', (tester) async {
    const gift = GiftModel(giftId: 1, title: '玫瑰', picture: '', price: 10);
    await tester.pumpWidget(_tile(gift, selected: false, tooltipNonce: 0));
    expect(find.textContaining('即可全服广播'), findsNothing);

    await tester.pumpWidget(
      _tile(gift, selected: true, tooltipNonce: 1, tooltipLcd: '6'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('即可全服广播'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is FeelingLcdText &&
            widget.label == '6' &&
            widget.leadingTimes,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('单价达到 51 时弹出全服广播', (tester) async {
    const gift = GiftModel(giftId: 2, title: '火箭', picture: '', price: 51);
    await tester.pumpWidget(
      _tile(gift, selected: true, tooltipNonce: 0, tooltipLabel: '全服广播'),
    );
    await tester.pumpWidget(
      _tile(gift, selected: true, tooltipNonce: 1, tooltipLabel: '全服广播'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('全服广播'), findsOneWidget);
    expect(find.textContaining('即可全服广播'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('送出超过 51 后弹出返回首页气泡', (tester) async {
    const gift = GiftModel(giftId: 2, title: '火箭', picture: '', price: 80);
    await tester.pumpWidget(
      _tile(
        gift,
        selected: true,
        tooltipNonce: 0,
        tooltipLabel: giftHomeEffectTooltip,
      ),
    );
    await tester.pumpWidget(
      _tile(
        gift,
        selected: true,
        tooltipNonce: 1,
        tooltipLabel: giftHomeEffectTooltip,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(giftHomeEffectTooltip), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _tile(
  GiftModel gift, {
  required bool selected,
  required int tooltipNonce,
  String? tooltipLabel,
  String tooltipLcd = '',
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 88,
          height: 120,
          child: GiftSheetTile(
            giftModel: gift,
            selected: selected,
            tooltipNonce: tooltipNonce,
            tooltipLabel: tooltipLabel ?? '',
            tooltipLcd: tooltipLcd,
            onTap: () {},
          ),
        ),
      ),
    ),
  );
}
