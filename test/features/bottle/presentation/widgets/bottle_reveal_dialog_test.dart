import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_reveal_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('自我现身确认框展示说明和两个按钮', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                showBottleRevealDialog(context);
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('自我现身'), findsOneWidget);
    expect(find.text('现身之后，你再发出的消息会显示真实头像，对方也能看到。'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('现身'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottle-reveal-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('自我现身'), findsNothing);
  });
}
