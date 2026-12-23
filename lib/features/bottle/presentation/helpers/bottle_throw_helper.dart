import 'package:flutter/widgets.dart';

/// 扔瓶输入校验和落海动画时长。无论有没有图片、视频或语音，正文都至少 2 个字。
class BottleThrowHelper {
  BottleThrowHelper._();

  /// 瓶子正文最少字数。
  static const int minCharacterCount = 2;

  /// 输入上限，对照竞品输入框。
  static const int maxCharacterCount = 200;

  /// 成功后弹框缩小消失的时长，对照参考视频。
  static const dialogCloseDuration = Duration(milliseconds: 420);

  /// 瓶子从空中落入海面的时长，对照参考视频。
  static const dropDuration = Duration(milliseconds: 900);

  /// 去掉首尾空白后的字数。
  static int characterCount(String text) => text.trim().characters.length;

  /// 是否可以点「扔到海里」。
  static bool canThrow({required String text}) {
    final count = characterCount(text);
    return count >= minCharacterCount && count <= maxCharacterCount;
  }

  /// 正文不足最少字数时的提示。
  static String get minCharacterTip => '不少于 $minCharacterCount 个字';
}
