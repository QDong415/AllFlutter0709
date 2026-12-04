import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/features/topic/data/feeling_long_press_preference.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FeelingLongPressPreference.bootstrap(await SharedPreferences.getInstance());
  });

  testWidgets('新增表态只展示五项并在第零位播放放大动画', (tester) async {
    const current = <FeelingModel>[
      FeelingModel(image: 'assets/emoji/reaction/1_撇嘴.png', count: 1),
      FeelingModel(image: 'assets/emoji/reaction/2_色.png', count: 2),
      FeelingModel(image: 'assets/emoji/reaction/3_发呆.png', count: 3),
      FeelingModel(image: 'assets/emoji/reaction/4_得意.png', count: 4),
      FeelingModel(image: 'assets/emoji/reaction/5_流泪.png', count: 5),
    ];
    const updated = <FeelingModel>[
      FeelingModel(image: 'assets/emoji/reaction/14_微笑.png', count: 1),
      ...current,
    ];

    await tester.pumpWidget(_app(current));
    await tester.pumpWidget(
      _app(updated, animatedFeelingId: '14', animationNonce: 1),
    );
    final itemSize = tester.getSize(find.byKey(const ValueKey('14')));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(TopicFeelingTagItemView), findsNWidgets(5));
    expect(find.byKey(const ValueKey('5')), findsNothing);

    final scale = tester.widget<ScaleTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('14')),
        matching: find.byType(ScaleTransition),
      ),
    );
    expect(scale.scale.value, greaterThan(1));
    expect(tester.getSize(find.byKey(const ValueKey('14'))), itemSize);
    expect(find.text('微笑'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('微笑'),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 900));
    expect(scale.scale.value, closeTo(2.2, 0.001));
    expect(tester.getSize(find.byKey(const ValueKey('14'))), itemSize);

    await tester.pump(const Duration(milliseconds: 1700));
    expect(scale.scale.value, closeTo(1, 0.001));
  });

  testWidgets('名称气泡结束后提示长按冲击波', (tester) async {
    const feelings = [
      FeelingModel(image: 'assets/emoji/reaction/14_微笑.png', count: 1),
    ];
    await tester.pumpWidget(_app(feelings));
    await tester.pumpWidget(
      _app(feelings, animatedFeelingId: '14', animationNonce: 1),
    );
    expect(find.text('长按冲击波'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2700));
    await tester.pump(const Duration(milliseconds: 200));

    final text = tester.widget<Text>(find.text('长按冲击波'));
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans[0].text, '长按');
    expect(spans[0].style?.color, Colors.black);
    expect(spans[1].text, '冲击波');
    expect(spans[1].style?.color, AppColors.primary);
  });

  testWidgets('已经长按过就不再提示冲击波', (tester) async {
    SharedPreferences.setMockInitialValues({
      'topic_feeling_long_pressed': true,
    });
    FeelingLongPressPreference.bootstrap(await SharedPreferences.getInstance());
    const feelings = [
      FeelingModel(image: 'assets/emoji/reaction/14_微笑.png', count: 1),
    ];
    await tester.pumpWidget(_app(feelings));
    await tester.pumpWidget(
      _app(feelings, animatedFeelingId: '14', animationNonce: 1),
    );

    await tester.pump(const Duration(milliseconds: 2900));

    expect(find.text('长按冲击波'), findsNothing);
  });

  testWidgets('表态名称变长时气泡按九宫格拉宽', (tester) async {
    const shortName = '微笑';
    const longName = '这是一段比较长的表态名称';
    final shortWidth = await _bubbleWidth(tester, shortName);
    final longWidth = await _bubbleWidth(tester, longName);

    expect(shortWidth, 83);
    expect(longWidth, greaterThan(shortWidth));
    expect(tester.takeException(), isNull);
  });
}

Future<double> _bubbleWidth(WidgetTester tester, String name) async {
  final feelings = [
    FeelingModel(
      image: 'assets/emoji/reaction/14_微笑.png',
      count: 1,
      name: name,
    ),
  ];
  await tester.pumpWidget(_app(feelings));
  await tester.pumpWidget(
    _app(feelings, animatedFeelingId: '14', animationNonce: 1),
  );
  await tester.pump();
  return tester.getSize(_bubbleImage()).width;
}

Finder _bubbleImage() {
  return find.byWidgetPredicate(
    (widget) => widget is Image && widget.centerSlice != null,
  );
}

Widget _app(
  List<FeelingModel> feelings, {
  String? animatedFeelingId,
  int animationNonce = 0,
}) {
  return MaterialApp(
    home: Scaffold(
      body: TopicFeelingBar(
        key: const ValueKey('feeling-bar'),
        feelingModelList: feelings,
        animatedFeelingId: animatedFeelingId,
        animationNonce: animationNonce,
      ),
    ),
  );
}
