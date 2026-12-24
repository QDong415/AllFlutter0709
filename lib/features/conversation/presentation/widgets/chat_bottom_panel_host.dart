import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_panel_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_emoji_panel.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_input_bar.dart';
import 'package:chat_bottom_container/chat_bottom_container.dart';
import 'package:flutter/material.dart';

/// 聊天页底部容器：键盘占位 / 表情 / 拓展面板。
class ChatBottomPanelHost extends StatelessWidget {
  const ChatBottomPanelHost({
    super.key,
    required this.controller,
    required this.inputFocusNode,
    required this.onPanelTypeChange,
    required this.onSendImage,
    required this.onSendGift,
    required this.onEmojiTap,
    required this.onEmojiDelete,
    this.showGift = true,
    this.showReveal = false,
    this.selfRevealed = false,
    this.onReveal,
  });

  final ChatBottomPanelContainerController<ChatPanelType> controller;
  final FocusNode inputFocusNode;
  final void Function(ChatBottomPanelType panelType, ChatPanelType? data)
  onPanelTypeChange;
  final VoidCallback onSendImage;
  final VoidCallback onSendGift;
  final ValueChanged<String> onEmojiTap;
  final VoidCallback onEmojiDelete;
  final bool showGift;
  final bool showReveal;
  final bool selfRevealed;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    return ChatBottomPanelContainer<ChatPanelType>(
      controller: controller,
      inputFocusNode: inputFocusNode,
      panelBgColor: QInputBarColors.extendBackground(context.palette),
      onPanelTypeChange: onPanelTypeChange,
      otherPanelWidget: (type) {
        if (type == null) {
          return const SizedBox.shrink();
        }
        final height = controller.keyboardHeight > 0
            ? controller.keyboardHeight
            : 280.0;
        switch (type) {
          case ChatPanelType.emoji:
            return ChatEmojiPanel(
              height: height,
              onEmojiTap: onEmojiTap,
              onDelete: onEmojiDelete,
            );
          case ChatPanelType.tool:
            return SizedBox(
              width: double.infinity,
              height: height,
              child: ChatFuncPanel(
                onSendImage: onSendImage,
                onSendGift: onSendGift,
                showGift: showGift,
                showReveal: showReveal,
                selfRevealed: selfRevealed,
                onReveal: onReveal,
              ),
            );
          case ChatPanelType.none:
          case ChatPanelType.keyboard:
            return const SizedBox.shrink();
        }
      },
    );
  }
}
