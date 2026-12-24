import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_reveal_extend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('空 extend 没有现身标记', () {
    expect(BottleRevealExtend.hasFlag(''), isFalse);
    expect(BottleRevealExtend.hasFlag('{"duration":"3"}'), isFalse);
  });

  test('写入现身标记时保留原来的键', () {
    final extend = BottleRevealExtend.mergeInto('{"width":10,"height":20}');
    expect(BottleRevealExtend.hasFlag(extend), isTrue);
    expect(extend.contains('"width":10'), isTrue);
    expect(extend.contains('"height":20'), isTrue);
  });

  test('重写 extend 时把现身标记带过去', () {
    final oldExtend = BottleRevealExtend.mergeInto('{"duration":"3"}');
    final nextExtend = BottleRevealExtend.preserve(
      oldExtend,
      '{"duration":"3","hadplay":"1"}',
    );
    expect(BottleRevealExtend.hasFlag(nextExtend), isTrue);
    expect(nextExtend.contains('hadplay'), isTrue);
  });
}
