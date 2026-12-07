import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swift_transitions/swift_transitions.dart';

void main() {
  testWidgets('侧滑松手后，露出的一级列表立刻可以滚动，二级页不会跳回', (tester) async {
    final ScrollController controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          platform: TargetPlatform.iOS,
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: <TargetPlatform, PageTransitionsBuilder>{
              TargetPlatform.iOS: SwiftPageTransitionsBuilder(),
            },
          ),
        ),
        home: ListView.builder(
          controller: controller,
          itemCount: 40,
          itemBuilder: (BuildContext context, int index) {
            return SizedBox(height: 80, child: Text('item $index'));
          },
        ),
      ),
    );

    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator),
    );
    navigator.push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const Scaffold(body: Text('第二页'));
        },
      ),
    );
    await tester.pumpAndSettle();

    // 从屏幕中间起手，验证使用的是全屏侧滑，而不是官方左缘手势。
    final TestGesture swipe = await tester.startGesture(const Offset(300, 300));
    await swipe.moveBy(const Offset(400, 0));
    await tester.pump();
    expect(navigator.userGestureInProgress, isTrue);
    expect(navigator.userGestureSettling, isFalse);

    final TestGesture blocked = await tester.startGesture(
      const Offset(30, 300),
    );
    await blocked.moveBy(const Offset(0, -200));
    await tester.pump();
    expect(controller.offset, 0);
    await blocked.up();

    final double before = tester.getTopLeft(find.text('第二页')).dx;
    await swipe.up();
    await tester.pump();
    final double after = tester.getTopLeft(find.text('第二页')).dx;
    expect(after, greaterThanOrEqualTo(before - 1));
    expect(navigator.userGestureInProgress, isTrue);
    expect(navigator.userGestureSettling, isTrue);

    final TestGesture scroll = await tester.startGesture(const Offset(30, 300));
    await scroll.moveBy(const Offset(0, -120));
    await scroll.moveBy(const Offset(0, -120));
    await tester.pump();
    expect(controller.offset, greaterThan(0));
    await scroll.up();
    await tester.pumpAndSettle();
    expect(navigator.userGestureInProgress, isFalse);
    expect(navigator.userGestureSettling, isFalse);
  });
}
