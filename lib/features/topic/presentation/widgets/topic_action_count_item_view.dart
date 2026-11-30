import 'package:flutter/material.dart';

/// 动态操作项：线框图标加数字，整块区域可点。
class TopicActionCountItemView extends StatelessWidget {
  const TopicActionCountItemView({
    required this.asset,
    required this.count,
    required this.color,
    this.showCount = true,
    this.onTap,
    super.key,
  });

  static const feelingAsset = 'assets/icons/topic/action_feeling.png';
  static const commentAsset = 'assets/icons/topic/action_comment.png';
  static const shareAsset = 'assets/icons/topic/action_share.png';
  static const giftAsset = 'assets/icons/topic/action_gift.png';
  static const giftActiveAsset = 'assets/icons/topic/action_gift_active.png';

  final String asset;
  final int count;
  final Color color;
  final bool showCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ColorFiltered(
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            child: Image.asset(asset, width: 22, height: 22),
          ),
          if (showCount) ...[
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(fontSize: 15, height: 1, color: color),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return child;
    }
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: child,
      ),
    );
  }
}
