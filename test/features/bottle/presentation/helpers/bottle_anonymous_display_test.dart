import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('已有匿名名时沿用，真实昵称改成占位', () {
    expect(BottleAnonymousDisplay.nameOf('匿名漂流瓶153012'), '匿名漂流瓶153012');
    expect(BottleAnonymousDisplay.nameOf('林九'), '匿名漂流瓶');
    expect(BottleAnonymousDisplay.nameOf(''), '匿名漂流瓶');
  });

  test('bottle 会话需要隐藏真实资料', () {
    expect(BottleAnonymousDisplay.hidesIdentity('bottle_9_49'), isTrue);
    expect(BottleAnonymousDisplay.hidesIdentity('49'), isFalse);
  });
}
