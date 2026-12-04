import 'package:all_flutter0709/features/gift/presentation/widgets/gift_sheet_right_swipe_dismiss.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

void main() {
  Future<void> openSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () {
                  showCustomModalBottomSheet<void>(
                    context: context,
                    containerWidget: (context, animation, child) => child,
                    builder: (context) {
                      return GiftSheetRightSwipeDismiss(
                        child: Material(
                          child: SizedBox(
                            height: 360,
                            child: Column(
                              children: [
                                const Text('礼物面板'),
                                Expanded(
                                  child: ListView.builder(
                                    controller: ModalScrollController.of(
                                      context,
                                    ),
                                    itemCount: 40,
                                    itemBuilder: (context, index) {
                                      return SizedBox(
                                        height: 48,
                                        child: Text('礼物 $index'),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                child: const Text('打开'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
  }

  ScrollPosition listPosition(WidgetTester tester) {
    return tester.state<ScrollableState>(find.byType(Scrollable)).position;
  }

  testWidgets('列表离开顶部后右滑仍让面板跟手向下，拖够后关闭', (tester) async {
    await openSheet(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scrolledOffset = listPosition(tester).pixels;
    expect(scrolledOffset, greaterThan(20));

    final origin = tester.getTopLeft(find.text('礼物面板'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    // 第一下越过手势门槛，后面的位移由面板跟随。
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(150, 0));
    await tester.pump();

    final moved = tester.getTopLeft(find.text('礼物面板'));
    expect(moved.dx, closeTo(origin.dx, 1));
    expect(moved.dy, greaterThan(origin.dy + 100));
    expect(listPosition(tester).pixels, scrolledOffset);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('礼物面板'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('右滑不够会回弹，向左滑不会移动', (tester) async {
    await openSheet(tester);
    final origin = tester.getTopLeft(find.text('礼物面板'));

    final leftGesture = await tester.startGesture(
      tester.getCenter(find.text('礼物面板')),
    );
    await leftGesture.moveBy(const Offset(-30, 0));
    await leftGesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.text('礼物面板')), origin);
    await leftGesture.up();
    await tester.pumpAndSettle();

    final rightGesture = await tester.startGesture(
      tester.getCenter(find.text('礼物面板')),
    );
    await rightGesture.moveBy(const Offset(30, 0));
    await rightGesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('礼物面板')).dy,
      greaterThan(origin.dy + 30),
    );
    await rightGesture.up();
    await tester.pumpAndSettle();

    expect(find.text('礼物面板'), findsOneWidget);
    expect(tester.getTopLeft(find.text('礼物面板')), origin);
  });

  testWidgets('列表在顶部时原有下拉关闭仍然有效', (tester) async {
    await openSheet(tester);
    final origin = tester.getTopLeft(find.text('礼物面板'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ListView)),
    );
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(0, 280));
    await tester.pump();

    expect(
      tester.getTopLeft(find.text('礼物面板')).dy,
      greaterThan(origin.dy + 80),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('礼物面板'), findsNothing);
  });

  testWidgets('点击遮罩仍然能关闭', (tester) async {
    await openSheet(tester);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('礼物面板'), findsNothing);
  });
}
