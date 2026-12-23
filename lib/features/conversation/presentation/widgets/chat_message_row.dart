import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_message_interaction.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_bubble_metrics.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 消息行壳：头像、左右对齐、发送状态；气泡点按 / 长按统一在这里收。
class ChatMessageRow extends StatelessWidget {
  const ChatMessageRow({
    super.key,
    required this.item,
    required this.bubble,
    this.actions = ChatMessageActions.empty,
    this.speechTrailing,
    this.quote,
  });

  final MessageItem item;
  final Widget bubble;
  final ChatMessageActions actions;

  /// 左侧文字气泡右边的朗读喇叭。
  final Widget? speechTrailing;

  /// 贴在气泡下面的引用条。长按菜单仍只认气泡。
  final Widget? quote;

  bool get _isRight => item.isRight;

  @override
  Widget build(BuildContext context) {
    final bubbleChild = _BubbleGesture(
      item: item,
      onTap: actions.onMessageTap,
      onLongPress: actions.onMessageLongPress,
      child: bubble,
    );

    return Padding(
      padding: const EdgeInsets.only(top: ChatBubbleMetrics.messageSpacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isRight) ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 固定保留状态槽，sending 消失或 failed 出现时气泡不横向跳动。
                    SizedBox(
                      width: 26,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, right: 10),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: _MessageStatusIndicator(
                            key: ValueKey(item.deliveryStatus),
                            status: item.deliveryStatus,
                            uploadProgress: item.uploadProgress,
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: _BubbleWithQuote(
                        alignEnd: true,
                        bubble: bubbleChild,
                        quote: quote,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: ChatBubbleMetrics.avatarGap),
            _ChatAvatar(
              avatarUrl: item.avatarUrl,
              onTap: actions.onAvatarTap == null
                  ? null
                  : () => actions.onAvatarTap!(item),
            ),
            const SizedBox(width: ChatBubbleMetrics.screenPadding),
          ] else ...[
            const SizedBox(width: ChatBubbleMetrics.screenPadding),
            _ChatAvatar(
              avatarUrl: item.avatarUrl,
              onTap: actions.onAvatarTap == null
                  ? null
                  : () => actions.onAvatarTap!(item),
            ),
            const SizedBox(width: ChatBubbleMetrics.avatarGap),
            Flexible(
              child: Align(
                alignment: Alignment.centerLeft,
                child: _BubbleWithQuote(
                  alignEnd: false,
                  bubble: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(child: bubbleChild),
                      if (speechTrailing != null) ...[
                        const SizedBox(width: 6),
                        speechTrailing!,
                      ],
                    ],
                  ),
                  quote: quote,
                ),
              ),
            ),
            SizedBox(
              width: speechTrailing != null
                  ? 8
                  : ChatBubbleMetrics.oppositeReserve,
            ),
          ],
        ],
      ),
    );
  }
}

/// 气泡在上，引用条贴在下面，左右和气泡对齐。
class _BubbleWithQuote extends StatelessWidget {
  const _BubbleWithQuote({
    required this.alignEnd,
    required this.bubble,
    this.quote,
  });

  final bool alignEnd;
  final Widget bubble;
  final Widget? quote;

  @override
  Widget build(BuildContext context) {
    final quoteWidget = quote;
    if (quoteWidget == null) {
      return bubble;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [bubble, const SizedBox(height: 4), quoteWidget],
    );
  }
}

/// 把点按 / 长按挂在气泡上，长按回传屏幕矩形供菜单定位。
class _BubbleGesture extends StatelessWidget {
  const _BubbleGesture({
    required this.item,
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  final MessageItem item;
  final Widget child;
  final ValueChanged<MessageItem>? onTap;
  final ValueChanged<ChatBubbleLongPressDetails>? onLongPress;

  @override
  Widget build(BuildContext context) {
    if (onTap == null && onLongPress == null) {
      return child;
    }

    return Builder(
      builder: (gestureContext) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null ? null : () => onTap!(item),
          onLongPressStart: onLongPress == null
              ? null
              : (details) {
                  HapticFeedback.mediumImpact();
                  final box = gestureContext.findRenderObject() as RenderBox?;
                  final origin = box?.localToGlobal(Offset.zero);
                  final bubbleRect = box == null || origin == null
                      ? Rect.fromLTWH(
                          details.globalPosition.dx,
                          details.globalPosition.dy,
                          0,
                          0,
                        )
                      : origin & box.size;
                  onLongPress!(
                    ChatBubbleLongPressDetails(
                      item: item,
                      globalPosition: details.globalPosition,
                      bubbleRect: bubbleRect,
                    ),
                  );
                },
          child: child,
        );
      },
    );
  }
}

/// 聊天页头像；禁用 CachedNetworkImage 默认淡入，避免进入会话时头像渐变出现。
class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.avatarUrl, this.onTap});

  final String avatarUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatar = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: ChatBubbleMetrics.avatarSize,
        height: ChatBubbleMetrics.avatarSize,
        child: avatarUrl.startsWith('assets/')
            ? Image.asset(avatarUrl, fit: BoxFit.cover)
            : avatarUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: avatarUrl,
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
                placeholderFadeInDuration: Duration.zero,
                placeholder: (_, _) => ColoredBox(
                  color: context.palette.pressed,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: context.palette.secondaryText,
                    size: 22,
                  ),
                ),
                errorWidget: (_, _, _) => ColoredBox(
                  color: context.palette.pressed,
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: context.palette.secondaryText,
                    size: 22,
                  ),
                ),
              )
            : ColoredBox(
                color: context.palette.pressed,
                child: Icon(
                  Icons.person_outline_rounded,
                  color: context.palette.secondaryText,
                  size: 22,
                ),
              ),
      ),
    );

    if (onTap == null) {
      return avatar;
    }
    return GestureDetector(onTap: onTap, child: avatar);
  }
}

class _MessageStatusIndicator extends StatelessWidget {
  const _MessageStatusIndicator({
    super.key,
    required this.status,
    required this.uploadProgress,
  });

  final MessageDeliveryStatus status;
  final int uploadProgress;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sent:
        return const SizedBox.shrink();
      case MessageDeliveryStatus.sending:
        return SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            value: uploadProgress > 0 ? uploadProgress / 100 : null,
            strokeWidth: 1.8,
          ),
        );
      case MessageDeliveryStatus.failed:
        return const Icon(
          Icons.error_outline_rounded,
          size: 18,
          color: Color(0xFFD93025),
        );
    }
  }
}
