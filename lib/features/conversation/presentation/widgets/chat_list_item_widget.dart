import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_message_interaction.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_ai_speech_icon.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_gift_bubble.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_image_bubble.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_message_row.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_quote_block.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_text_bubble.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_topic_bubble.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_video_bubble.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_voice_bubble.dart';
import 'package:flutter/material.dart';

/// 聊天气泡列表单项：时间 tips、撤回提示或一条消息行。
class ChatListItemWidget extends StatelessWidget {
  const ChatListItemWidget({
    super.key,
    required this.item,
    this.actions = ChatMessageActions.empty,
    this.playingMessageId,
    this.selectedMessageId,
    this.speechLoadingMessageId,
    this.onSpeechTap,
  });

  final ChatItem item;
  final ChatMessageActions actions;
  final String? playingMessageId;
  final String? selectedMessageId;
  final String? speechLoadingMessageId;
  final ValueChanged<TextMessage>? onSpeechTap;

  /// 气泡下方的引用条。已撤回的不能再点。
  Widget? _quoteOf(TextMessage item) {
    final quote = item.quote;
    if (quote == null) {
      return null;
    }
    final onQuoteTap = actions.onQuoteTap;
    return ChatQuoteBlock(
      quote: quote,
      onTap: quote.revoked || onQuoteTap == null
          ? null
          : () => onQuoteTap(quote),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (item) {
      final TimeItem timeItem => _CenterLabel(label: timeItem.label),
      final RecallItem recallItem => _CenterLabel(label: recallItem.label),
      final TipsItem tipsItem => _CenterLabel(label: tipsItem.label),
      final TextMessage textItem => ChatMessageRow(
        item: textItem,
        actions: actions,
        speechTrailing: textItem.canSpeak
            ? ChatAiSpeechIcon(
                isPlaying: playingMessageId == textItem.id,
                isLoading: speechLoadingMessageId == textItem.id,
                onTap: () => onSpeechTap?.call(textItem),
              )
            : null,
        bubble: ChatTextBubble(
          item: textItem,
          isSelected: selectedMessageId == textItem.id,
        ),
        quote: _quoteOf(textItem),
      ),
      final VoiceMessage voiceItem => ChatMessageRow(
        item: voiceItem,
        actions: actions,
        bubble: ChatVoiceBubble(
          item: voiceItem,
          isPlaying: playingMessageId == voiceItem.id,
          isSelected: selectedMessageId == voiceItem.id,
        ),
      ),
      final GiftMessage giftItem => ChatMessageRow(
        item: giftItem,
        actions: actions,
        bubble: ChatGiftBubble(
          item: giftItem,
          isSelected: selectedMessageId == giftItem.id,
        ),
      ),
      final TopicMessage topicItem => ChatMessageRow(
        item: topicItem,
        actions: actions,
        bubble: ChatTopicBubble(
          item: topicItem,
          isSelected: selectedMessageId == topicItem.id,
        ),
      ),
      final ImageMessage imageItem => ChatMessageRow(
        item: imageItem,
        actions: actions,
        bubble: ChatImageBubble(
          item: imageItem,
          isSelected: selectedMessageId == imageItem.id,
        ),
      ),
      final VideoMessage videoItem => ChatMessageRow(
        item: videoItem,
        actions: actions,
        bubble: ChatVideoBubble(
          item: videoItem,
          isSelected: selectedMessageId == videoItem.id,
        ),
      ),
    };
  }
}

/// 水平居中的灰色提示，时间分隔和撤回共用。
class _CenterLabel extends StatelessWidget {
  const _CenterLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: context.palette.secondaryText,
            fontSize: 12,
            height: 1,
          ),
        ),
      ),
    );
  }
}
