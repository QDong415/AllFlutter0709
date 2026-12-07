import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_history_load_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('触顶期间只查一次，并等待手指松开后提交', (tester) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    var loadCount = 0;
    var pageCommitted = false;
    final loadingStateList = <bool>[];
    final helper = ChatHistoryLoadHelper(
      scrollController: scrollController,
      hasOlderMessages: () => true,
      loadOlderMessages: (beforeCommit) async {
        loadCount++;
        expect(beforeCommit, isNotNull);
        await beforeCommit;
        pageCommitted = true;
      },
      onLoadingChanged: loadingStateList.add,
    )..attach();
    addTearDown(helper.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          height: 240,
          child: ListView.builder(
            controller: scrollController,
            reverse: true,
            itemExtent: 48,
            itemCount: 30,
            itemBuilder: (_, index) => Text('$index'),
          ),
        ),
      ),
    );

    helper.onPointerDown();
    scrollController.jumpTo(scrollController.position.maxScrollExtent - 10);
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();

    expect(loadCount, 1);
    expect(pageCommitted, isFalse);

    await tester.pump(const Duration(milliseconds: 121));
    expect(loadingStateList, <bool>[true]);

    helper.onPointerUp();
    await tester.pump();

    expect(pageCommitted, isTrue);
    expect(loadingStateList, <bool>[true, false]);
  });
}
