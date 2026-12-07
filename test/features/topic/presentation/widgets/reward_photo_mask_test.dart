import 'dart:convert';
import 'dart:typed_data';

import 'package:all_flutter0709/features/topic/presentation/widgets/reward_photo_mask.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('列表蒙版与放大窥视都能完成布局', (tester) async {
    final bytes = Uint8List.fromList(base64Decode(_pngBase64));

    await tester.pumpWidget(
      _host(RewardPhotoMask(image: MemoryImage(bytes), peeking: false)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(RewardPhotoMask), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(RewardPhotoMask(image: MemoryImage(bytes), peeking: true)),
    );
    await tester.pump(const Duration(milliseconds: 480));
    await tester.pump(const Duration(milliseconds: 480));
    expect(tester.takeException(), isNull);
  });
}

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 180, height: 240, child: child),
      ),
    ),
  );
}

const String _pngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
