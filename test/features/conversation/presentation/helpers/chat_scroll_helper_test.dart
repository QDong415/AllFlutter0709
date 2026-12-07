import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_scroll_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('查看历史时收到新消息不要求列表跟随', (tester) async {
    final controller = ScrollController();

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 300,
          child: ListView.builder(
            controller: controller,
            reverse: true,
            itemExtent: 50,
            itemCount: 30,
            itemBuilder: (_, index) => Text('item $index'),
          ),
        ),
      ),
    );
    final helper = ChatScrollHelper(controller);
    helper.scrollIfNewMessages(30);
    await tester.pump();
    controller.jumpTo(300);
    await tester.pump();

    final oldOffset = controller.offset;
    helper.scrollIfNewMessages(31);
    await tester.pump();

    expect(controller.offset, oldOffset);
  });

  testWidgets('接近底部时收到新消息自动滚到底部', (tester) async {
    final controller = ScrollController();

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 300,
          child: ListView.builder(
            controller: controller,
            reverse: true,
            itemExtent: 50,
            itemCount: 30,
            itemBuilder: (_, index) => Text('item $index'),
          ),
        ),
      ),
    );
    final helper = ChatScrollHelper(controller);
    helper.scrollIfNewMessages(30);
    await tester.pump();
    controller.jumpTo(40);
    await tester.pump();

    helper.scrollIfNewMessages(31);
    await tester.pump();

    expect(controller.offset, 0);
  });
}
