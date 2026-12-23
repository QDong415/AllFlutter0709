import 'package:flutter/material.dart';

/// 漂流瓶会话来源标签，贴在名字后面。高度接近人名，宽高比固定。
class BottleChatTag extends StatelessWidget {
  const BottleChatTag({super.key, this.compact = false});

  /// 会话列表等窄空间用更小尺寸。
  final bool compact;

  static const asset = 'assets/bottle/chat_source_tag.png';

  /// 原图 195×66，按高度等比缩放。
  static const aspectRatio = 195 / 66;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 16.0 : 18.0;
    return Image.asset(
      key: const Key('bottle-chat-tag'),
      asset,
      width: height * aspectRatio,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
}
