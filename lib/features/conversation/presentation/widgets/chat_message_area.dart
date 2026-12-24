import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/mappers/chat_item_mapper.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_message_interaction.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_message_list_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 聊天消息区域：监听当前会话、映射展示项并统一分发气泡交互。
class ChatMessageArea extends StatefulWidget {
  const ChatMessageArea({
    super.key,
    required this.messagesListenable,
    required this.myAvatar,
    required this.peerAvatar,
    this.myGender = 0,
    required this.scrollController,
    required this.onRefresh,
    required this.onRetry,
    required this.onTap,
    required this.onItemsChanged,
    required this.onMessageTap,
    required this.onMessageLongPress,
    required this.onAvatarTap,
    this.onQuoteTap,
    this.playingMessageId,
    this.quoteScrollItemId,
    this.quoteScrollKey,
    this.selectedMessageId,
    this.speechLoadingMessageId,
    this.onSpeechTap,
    this.onTipsTap,
    this.appearingMessageId,
    this.flashingMessageId,
    this.flashRevision = 0,
  });

  final ValueListenable<AsyncValue<List<ConversationMessage>>>
  messagesListenable;
  final String myAvatar;
  final String peerAvatar;
  final int myGender;
  final ScrollController scrollController;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onTap;
  final ValueChanged<int> onItemsChanged;
  final void Function(MessageItem message, List<ChatItem> itemList)
  onMessageTap;
  final ValueChanged<ChatBubbleLongPressDetails> onMessageLongPress;
  final ValueChanged<MessageItem> onAvatarTap;

  /// 点文字气泡里的引用块。
  final ValueChanged<ChatQuote>? onQuoteTap;
  final String? playingMessageId;

  /// 正在滚动定位的消息 id。
  final String? quoteScrollItemId;

  /// 定位目标的 key。
  final Key? quoteScrollKey;
  final String? selectedMessageId;
  final String? speechLoadingMessageId;
  final ValueChanged<TextMessage>? onSpeechTap;
  final ValueChanged<TipsItem>? onTipsTap;

  /// 刚插入、需要播放入场动画的消息 id。
  final String? appearingMessageId;

  /// 点引用后需要闪烁整行背景的消息 id。
  final String? flashingMessageId;
  final int flashRevision;

  @override
  State<ChatMessageArea> createState() => _ChatMessageAreaState();
}

class _ChatMessageAreaState extends State<ChatMessageArea> {
  final Set<String> _knownMessageIdentitySet = <String>{};
  final Set<String> _deferredIncomingIdentitySet = <String>{};
  var _hasInitialSnapshot = false;
  ConversationMessage? _newestKnownMessage;
  String? _incomingAppearingMessageId;

  @override
  void initState() {
    super.initState();
    widget.messagesListenable.addListener(_handleMessagesChanged);
    widget.scrollController.addListener(_handleScroll);
    _handleMessagesChanged();
  }

  @override
  void didUpdateWidget(ChatMessageArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_handleScroll);
      widget.scrollController.addListener(_handleScroll);
    }
    if (oldWidget.messagesListenable == widget.messagesListenable) {
      return;
    }
    oldWidget.messagesListenable.removeListener(_handleMessagesChanged);
    widget.messagesListenable.addListener(_handleMessagesChanged);
    _knownMessageIdentitySet.clear();
    _deferredIncomingIdentitySet.clear();
    _hasInitialSnapshot = false;
    _newestKnownMessage = null;
    _incomingAppearingMessageId = null;
    _handleMessagesChanged();
  }

  @override
  void dispose() {
    widget.messagesListenable.removeListener(_handleMessagesChanged);
    widget.scrollController.removeListener(_handleScroll);
    super.dispose();
  }

  void _handleMessagesChanged() {
    final state = widget.messagesListenable.value;
    if (state is! AsyncData<List<ConversationMessage>>) {
      return;
    }
    final messageList = state.value;
    final identitySet = messageList.map(_identityOf).toSet();
    _deferredIncomingIdentitySet.retainAll(identitySet);
    if (!_hasInitialSnapshot) {
      _knownMessageIdentitySet
        ..clear()
        ..addAll(identitySet);
      _newestKnownMessage = messageList.isEmpty ? null : messageList.last;
      _hasInitialSnapshot = true;
      return;
    }

    final previousNewestMessage = _newestKnownMessage;
    ConversationMessage? newestIncoming;
    final newIncomingIdentityList = <String>[];
    for (final message in messageList) {
      final identity = _identityOf(message);
      if (!_knownMessageIdentitySet.contains(identity) &&
          !message.isSender &&
          !message.isRecall &&
          !message.isTips &&
          !message.isBottleNotice &&
          previousNewestMessage != null &&
          _compareOrder(message, previousNewestMessage) > 0) {
        newestIncoming = message;
        newIncomingIdentityList.add(identity);
      }
    }
    _knownMessageIdentitySet
      ..clear()
      ..addAll(identitySet);
    _newestKnownMessage = messageList.isEmpty ? null : messageList.last;
    if (newestIncoming == null || !mounted) {
      return;
    }

    final messageId = newestIncoming.itemId;
    if (!_isNearBottom) {
      setState(() {
        _deferredIncomingIdentitySet.addAll(newIncomingIdentityList);
        _incomingAppearingMessageId = null;
      });
      return;
    }
    setState(() => _incomingAppearingMessageId = messageId);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (!mounted || _incomingAppearingMessageId != messageId) {
        return;
      }
      setState(() => _incomingAppearingMessageId = null);
    });
  }

  String _identityOf(ConversationMessage message) {
    return '${message.isSender ? 'out' : 'in'}_${message.itemId}';
  }

  int _compareOrder(ConversationMessage left, ConversationMessage right) {
    final timeResult = left.createTimeSeconds.compareTo(
      right.createTimeSeconds,
    );
    if (timeResult != 0) {
      return timeResult;
    }
    return (left.localId ?? 0).compareTo(right.localId ?? 0);
  }

  bool get _isNearBottom {
    if (!widget.scrollController.hasClients) {
      return true;
    }
    return widget.scrollController.position.pixels <= 48;
  }

  void _handleScroll() {
    if (_deferredIncomingIdentitySet.isEmpty ||
        !widget.scrollController.hasClients ||
        widget.scrollController.position.pixels > 0.5) {
      return;
    }
    setState(() => _deferredIncomingIdentitySet.clear());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AsyncValue<List<ConversationMessage>>>(
      valueListenable: widget.messagesListenable,
      builder: (context, state, _) {
        final messageList = state is AsyncData<List<ConversationMessage>>
            ? state.value
            : const <ConversationMessage>[];
        final visibleMessageList = _deferredIncomingIdentitySet.isEmpty
            ? messageList
            : messageList
                  .where(
                    (message) => !_deferredIncomingIdentitySet.contains(
                      _identityOf(message),
                    ),
                  )
                  .toList();
        final itemList = buildChatItems(
          visibleMessageList,
          myAvatar: widget.myAvatar,
          peerAvatar: widget.peerAvatar,
          myGender: widget.myGender,
        );
        if (state.hasValue && itemList.isNotEmpty) {
          widget.onItemsChanged(itemList.length);
        }
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.onTap,
          child: ChatMessageListView(
            state: state,
            items: itemList,
            scrollController: widget.scrollController,
            playingMessageId: widget.playingMessageId,
            selectedMessageId: widget.selectedMessageId,
            speechLoadingMessageId: widget.speechLoadingMessageId,
            onSpeechTap: widget.onSpeechTap,
            onTipsTap: widget.onTipsTap,
            quoteScrollItemId: widget.quoteScrollItemId,
            quoteScrollKey: widget.quoteScrollKey,
            appearingMessageId:
                widget.appearingMessageId ?? _incomingAppearingMessageId,
            flashingMessageId: widget.flashingMessageId,
            flashRevision: widget.flashRevision,
            onRefresh: widget.onRefresh,
            onRetry: widget.onRetry,
            actions: ChatMessageActions(
              onMessageTap: (message) => widget.onMessageTap(message, itemList),
              onMessageLongPress: widget.onMessageLongPress,
              onAvatarTap: widget.onAvatarTap,
              onQuoteTap: widget.onQuoteTap,
            ),
          ),
        );
      },
    );
  }
}
