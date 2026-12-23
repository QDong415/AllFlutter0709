import 'package:all_flutter0709/features/bottle/presentation/bottle_page.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_floating_bottle.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('阳光海面能画出天空、海水和漂流瓶', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BottlePage(weather: BottleWeather.light)),
    );
    await tester.pump();
    expect(find.byType(BottleScene), findsOneWidget);
    expect(find.byType(BottleFloatingBottle), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    expect(find.text('阳光'), findsNothing);
    expect(find.text('雨'), findsNothing);
    expect(find.byKey(const Key('bottle-action-pick')), findsOneWidget);
    expect(find.byKey(const Key('bottle-action-throw')), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('点扔个瓶子打开弹框，不足 2 字时扔到海里只提示', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BottlePage(weather: BottleWeather.light)),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('bottle-action-throw')));
    await tester.pump();
    await tester.pump(BottleThrowHelper.dialogCloseDuration);
    expect(find.text('此刻心情'), findsOneWidget);
    expect(find.text('别人怎么写'), findsNothing);
    expect(find.text('匿名投瓶'), findsOneWidget);
    expect(find.text('扔到海里'), findsOneWidget);
    expect(find.text('发图片/视频'), findsOneWidget);
    expect(find.text('按住说话'), findsOneWidget);
    expect(find.text('本次免费'), findsNothing);
    expect(find.text('漂流瓶'), findsNothing);
    expect(find.text('密语瓶'), findsNothing);

    await tester.tap(find.byKey(const Key('bottle-throw-submit')));
    await tester.pump();
    expect(find.text('不少于 2 个字'), findsOneWidget);
    expect(find.text('此刻心情'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('bottle-throw-input')),
      '嗯嗯我们的我',
    );
    await tester.pump();
    expect(find.text('嗯嗯我们的我'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottle-throw-close')));
    await tester.pump();
    await tester.pump(BottleThrowHelper.dialogCloseDuration);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('此刻心情'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('键盘弹出后扔瓶弹框仍完整露出扔到海里', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      const MaterialApp(home: BottlePage(weather: BottleWeather.light)),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('bottle-action-throw')));
    await tester.pump();
    await tester.pump(BottleThrowHelper.dialogCloseDuration);

    tester.view.viewInsets = const FakeViewPadding(bottom: 1008);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('此刻心情'), findsOneWidget);
    expect(find.text('匿名投瓶'), findsOneWidget);
    expect(find.text('扔到海里'), findsOneWidget);
    final throwButtonRect = tester.getRect(find.text('扔到海里'));
    final keyboardTop =
        (tester.view.physicalSize.height - tester.view.viewInsets.bottom) /
        tester.view.devicePixelRatio;
    expect(throwButtonRect.bottom, lessThan(keyboardTop));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('点捞一捞会播放捞网动画，未捞到前不减角标', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BottlePage(weather: BottleWeather.light)),
    );
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.byKey(const Key('bottle-pick-net')), findsNothing);

    await tester.tap(find.byKey(const Key('bottle-action-pick')));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.byKey(const Key('bottle-pick-net')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('扔瓶落海动画结束后海面上有两只瓶子', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BottleScene(throwing: true)),
    );
    await tester.pump();
    expect(find.byKey(const Key('bottle-throw-drop')), findsOneWidget);
    expect(find.byType(BottleFloatingBottle), findsOneWidget);

    await tester.pump(BottleThrowHelper.dropDuration);
    await tester.pumpWidget(
      const MaterialApp(home: BottleScene(extraBottle: true)),
    );
    await tester.pump();
    expect(find.byKey(const Key('bottle-throw-drop')), findsNothing);
    expect(find.byType(BottleFloatingBottle), findsNWidgets(2));
    expect(find.byKey(const Key('bottle-floating-extra')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
