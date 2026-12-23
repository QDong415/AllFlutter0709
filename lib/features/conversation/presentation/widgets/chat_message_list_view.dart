import 'dart:math' as math;

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_message_interaction.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_list_item_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 聊天气泡消息列表：加载 / 错误 / 空态 / 消息列表。
///
/// 使用 `reverse: true` 保持新消息贴底滚动体验；
/// 内容较少时通过 [Align] + [shrinkWrap] 顶到视觉上方，避免整页沉底。
class ChatMessageListView extends StatelessWidget {
  const ChatMessageListView({
    super.key,
    required this.state,
    required this.items,
    required this.scrollController,
    required this.onRefresh,
    required this.onRetry,
    this.actions = ChatMessageActions.empty,
    this.playingMessageId,
    this.selectedMessageId,
    this.speechLoadingMessageId,
    this.onSpeechTap,
    this.onTipsTap,
    this.quoteScrollItemId,
    this.quoteScrollKey,
    this.appearingMessageId,
    this.flashingMessageId,
    this.flashRevision = 0,
  });

  final AsyncValue<List<ConversationMessage>> state;
  final List<ChatItem> items;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final ChatMessageActions actions;
  final String? playingMessageId;
  final String? selectedMessageId;
  final String? speechLoadingMessageId;
  final ValueChanged<TextMessage>? onSpeechTap;
  final ValueChanged<TipsItem>? onTipsTap;

  /// 正在滚动定位的消息 id。非空时放大缓存，让目标气泡先被建出来。
  final String? quoteScrollItemId;

  /// 定位目标上的 key，供 [Scrollable.ensureVisible] 使用。
  final Key? quoteScrollKey;

  /// 刚插入、需要播放入场动画的消息 id。
  final String? appearingMessageId;

  /// 点引用后需要闪烁整行背景的消息 id。
  final String? flashingMessageId;
  final int flashRevision;

  @override
  Widget build(BuildContext context) {
    return state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded),
              const SizedBox(height: 12),
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: onRetry, child: const Text('重试')),
            ],
          ),
        ),
      ),
      data: (messages) {
        if (messages.isEmpty) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              controller: scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
              children: const [SizedBox(height: 160)],
            ),
          );
        }

        // reverse 列表在 shrinkWrap=false 时会占满视口，短列表因此沉在底部，
        // 键盘/面板出现时还会跟随底边整体上移；短列表必须 shrinkWrap 后再
        // Align.top，才能固定在顶部。长列表继续 shrinkWrap 虽然显示正确，
        // 但滚动时需要反复计算内容尺寸，因此超过一屏后切回普通懒加载列表。
        // 20 个展示项通常已超过手机一屏，也把 shrinkWrap 的最坏开销限制住。
        final shouldShrinkWrap = items.length <= 20;
        final messageList = ListView.builder(
          controller: scrollController,
          reverse: true,
          shrinkWrap: shouldShrinkWrap,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
          scrollCacheExtent: quoteScrollItemId == null
              ? null
              : const ScrollCacheExtent.pixels(10000000),
          itemCount: items.length,
          itemBuilder: (context, index) {
            // reverse 下列表 index 0 在底部，对应时间正序的最后一条。
            final item = items[items.length - 1 - index];
            final child = ChatListItemWidget(
              key: _itemKey(item, index),
              item: item,
              actions: actions,
              playingMessageId: playingMessageId,
              selectedMessageId: selectedMessageId,
              speechLoadingMessageId: speechLoadingMessageId,
              onSpeechTap: onSpeechTap,
              onTipsTap: onTipsTap,
            );
            if (item is! MessageItem) {
              return child;
            }
            Widget result = child;
            if (item.id == flashingMessageId) {
              result = _MessageRowFlash(
                key: ValueKey('flash_${item.id}_$flashRevision'),
                child: result,
              );
            }
            if (item.id == appearingMessageId) {
              result = _MessageEntrance(
                key: ValueKey('entrance_${item.id}'),
                child: result,
              );
            }
            return result;
          },
        );
        final messageListWithScrollbar = CupertinoScrollbar(
          controller: scrollController,
          child: messageList,
        );

        if (!shouldShrinkWrap) {
          return messageListWithScrollbar;
        }
        return Align(
          alignment: Alignment.topCenter,
          child: messageListWithScrollbar,
        );
      },
    );
  }

  Key _itemKey(ChatItem item, int index) {
    return switch (item) {
      TimeItem() => ValueKey('time_$index'),
      RecallItem(:final id) => ValueKey('recall_$id'),
      TipsItem(:final id) => ValueKey('tips_$id'),
      BottleNoticeItem(:final id) => ValueKey('bottle_$id'),
      MessageItem(:final id) =>
        quoteScrollItemId == id && quoteScrollKey != null
            ? quoteScrollKey!
            : ValueKey('msg_$id'),
    };
  }
}

/// 仿微信：定位到引用原文后，整行 Cell 背景亮起再淡出。
class _MessageRowFlash extends StatelessWidget {
  const _MessageRowFlash({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final highlight = context.palette.secondaryText.withValues(alpha: 0.18);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1120),
      curve: Curves.easeInOut,
      child: child,
      builder: (context, value, child) {
        final strength = math.sin(math.pi * value);
        return ColoredBox(
          color: Color.lerp(Colors.transparent, highlight, strength)!,
          child: child,
        );
      },
    );
  }
}

/// 新消息从输入栏方向轻微上移、淡入并展开，避免气泡瞬间闪现。
class _MessageEntrance extends StatelessWidget {
  const _MessageEntrance({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        return ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: value,
            child: Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - value)),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
