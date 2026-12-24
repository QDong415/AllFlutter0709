import 'package:all_flutter0709/features/bottle/presentation/models/bottle_notice_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_chat_tag.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_notice_cell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('匿名漂流瓶提示卡片展示瓶子和匿名说明', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: true,
              bottleContent: '夜里的海风',
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('bottle-notice-cell')), findsOneWidget);
    expect(find.text('匿名漂流瓶'), findsOneWidget);
    expect(find.text('夜里的海风'), findsOneWidget);
    expect(find.text('有人捞起了你的瓶子\n双方都看不到对方的头像昵称'), findsOneWidget);
    expect(find.byType(BottleChatTag), findsNothing);
  });

  testWidgets('公开漂流瓶提示卡片展示来源标签和打开说明', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: false,
              bottleContent: '海边走走',
              pickerName: '林九',
              throwerName: '木光',
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('bottle-notice-cell')), findsOneWidget);
    expect(find.byType(BottleChatTag), findsOneWidget);
    expect(find.text('海边走走'), findsOneWidget);
    expect(find.text('「林九」打开了「木光」发的瓶子'), findsOneWidget);
  });

  testWidgets('匿名捞瓶人提示卡片展示捞起说明', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: true,
              bottleContent: '夜里的海风',
              pickerView: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('你捞起了一只匿名漂流瓶'), findsOneWidget);
    expect(find.text('有人捞起了你的瓶子\n双方都看不到对方的头像昵称'), findsNothing);
  });

  testWidgets('语音瓶提示卡片展示可点击的语音条', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: false,
              bottleContent: '',
              pickerName: '林九',
              throwerName: '木光',
              bottleSubtype: 3,
              filename: 'voice.wav',
              mediaMap: <String, dynamic>{'duration': 3},
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('bottle-notice-voice')), findsOneWidget);
    expect(find.text('3"'), findsOneWidget);
    expect(find.text('漂流瓶'), findsNothing);
  });

  testWidgets('有表态时提示卡右上角展示半透明表情', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: false,
              bottleContent: '海边走走',
              pickerName: '林九',
              throwerName: '木光',
              fid: 66,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('bottle-notice-mood')), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.byKey(const Key('bottle-notice-mood')),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.22);
  });

  testWidgets('没有表态时提示卡不展示表情', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BottleNoticeCell(
            noticeModel: BottleNoticeModel(
              anonymous: false,
              bottleContent: '海边走走',
              pickerName: '林九',
              throwerName: '木光',
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('bottle-notice-mood')), findsNothing);
  });
}
