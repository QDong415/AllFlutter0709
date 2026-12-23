import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_chat_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('消息区变矮时背景仍按原来的高度铺开', (tester) async {
    final hostKey = GlobalKey<_BackgroundHostState>();
    await tester.pumpWidget(
      MaterialApp(
        home: _BackgroundHost(key: hostKey, height: 600),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(Image)), const Size(300, 600));

    hostKey.currentState!.shrinkTo(320);
    await tester.pump();

    expect(tester.getSize(find.byType(Image)), const Size(300, 600));
    expect(tester.getSize(find.byType(BottleChatBackground)), const Size(300, 320));
  });
}

class _BackgroundHost extends StatefulWidget {
  const _BackgroundHost({super.key, required this.height});

  final double height;

  @override
  State<_BackgroundHost> createState() => _BackgroundHostState();
}

class _BackgroundHostState extends State<_BackgroundHost> {
  late double _height = widget.height;

  void shrinkTo(double height) {
    setState(() => _height = height);
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: 300,
        height: _height,
        child: const BottleChatBackground(),
      ),
    );
  }
}
