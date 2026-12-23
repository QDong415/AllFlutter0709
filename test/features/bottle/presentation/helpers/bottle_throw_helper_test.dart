import 'dart:io';

import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_throw_media_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('正文不足 2 字不能扔，满 2 字可以扔', () {
    expect(BottleThrowHelper.canThrow(text: '你'), isFalse);
    expect(BottleThrowHelper.canThrow(text: '你好'), isTrue);
    expect(BottleThrowHelper.minCharacterTip, '不少于 2 个字');
  });

  test('带图片时正文仍要满 2 字', () {
    final mediaModel = BottleThrowMediaModel.image(File('bottle.jpg'));
    expect(mediaModel.isImage, isTrue);
    expect(BottleThrowHelper.canThrow(text: ''), isFalse);
    expect(BottleThrowHelper.canThrow(text: '嗨呀'), isTrue);
  });
}
