import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// 匿名漂流瓶聊天消息区背景。
///
/// 键盘、表情或拓展面板升起时，消息区会变矮。背景按收起时的高度铺满，
/// 只裁掉底部，避免 [BoxFit.cover] 重新居中裁切导致画面上移。
class BottleChatBackground extends StatefulWidget {
  const BottleChatBackground({super.key});

  static const asset = 'assets/bottle/chat_bg.webp';

  /// 黑夜模式用的暗色波纹背景。
  static const darkAsset = 'assets/bottle/chat_bg_dark.webp';

  @override
  State<BottleChatBackground> createState() => _BottleChatBackgroundState();
}

class _BottleChatBackgroundState extends State<BottleChatBackground> {
  double _stableWidth = 0;
  double _stableHeight = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (width != _stableWidth) {
          _stableWidth = width;
          _stableHeight = height;
        } else if (height > _stableHeight) {
          _stableHeight = height;
        }
        final paintHeight = _stableHeight > 0 ? _stableHeight : height;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: width,
            maxWidth: width,
            minHeight: paintHeight,
            maxHeight: paintHeight,
            child: Image.asset(
              context.themedAsset(
                BottleChatBackground.asset,
                BottleChatBackground.darkAsset,
              ),
              fit: BoxFit.cover,
              width: width,
              height: paintHeight,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
            ),
          ),
        );
      },
    );
  }
}
