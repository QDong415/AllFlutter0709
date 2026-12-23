import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('海浪大约 2.4 秒起伏一次，振幅随屏幕高度变化', () {
    expect(BottleSeaLayer.progressOf(0), 0);
    expect(BottleSeaLayer.progressOf(2.4), 1);

    const size = Size(390, 844);
    expect(
      BottleSeaLayer.amplitudeOf(size),
      closeTo(844 * BottleSeaLayer.amplitudeFactor, 0.001),
    );
  });
}
