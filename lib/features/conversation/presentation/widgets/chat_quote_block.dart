import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/emoji/qq_emoji_span.dart';
import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_bubble_metrics.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 贴在气泡外面的引用条，样式对齐微信：灰底一行「名字：摘要」。
class ChatQuoteBlock extends StatelessWidget {
  const ChatQuoteBlock({super.key, required this.quote, this.onTap});

  final ChatQuote quote;

  /// 已撤回时不传。文字滚到原文，图片由外层打开画廊。
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = palette.brightness == Brightness.light;
    // 浅色对齐微信引用条：底 #E1E1E1，字 #666666。
    final quoteColor = isLight ? const Color(0xFFE1E1E1) : palette.card;
    final textColor = isLight ? const Color(0xFF666666) : palette.secondaryText;
    final style = TextStyle(
      color: textColor,
      fontSize: 13,
      height: 1.25,
    );
    final thumbUrl = quote.revoked
        ? null
        : ValueUtil.getQiniuUrlByFileName(quote.thumb, thumbnail: true);
    final label = quote.outsideLabel;

    final body = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: ChatBubbleMetrics.maxBubbleWidth(context),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: quoteColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            8,
            thumbUrl == null ? 6 : 4,
            4,
            thumbUrl == null ? 6 : 4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (label.isNotEmpty)
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: buildQqEmojiInlineSpans(
                        text: label,
                        style: style,
                      ),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
              if (thumbUrl != null) ...[
                if (label.isNotEmpty) const SizedBox(width: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: CachedNetworkImage(
                    imageUrl: thumbUrl,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (onTap == null) {
      return body;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
  }
}
