import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_input_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('普通聊天扩展面板不展示自我现身', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatFuncPanel(onSendImage: () {}, onSendGift: () {}),
        ),
      ),
    );
    expect(find.text('图片'), findsOneWidget);
    expect(find.text('礼物'), findsOneWidget);
    expect(find.text('自我现身'), findsNothing);
  });

  testWidgets('匿名瓶扩展面板在图片右边展示自我现身', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatFuncPanel(
            onSendImage: () {},
            onSendGift: () {},
            showGift: false,
            showReveal: true,
            onReveal: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('图片'), findsOneWidget);
    expect(find.text('礼物'), findsNothing);
    expect(find.text('自我现身'), findsOneWidget);
    await tester.tap(find.text('自我现身'));
    expect(tapped, isTrue);
  });
}
