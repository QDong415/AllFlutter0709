import 'dart:async';
import 'dart:io';

import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/core/emoji/qq_emoji_catalog.dart';
import 'package:all_flutter0709/core/account/user_type.dart';
import 'package:all_flutter0709/core/push/chat_push_log.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_display.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_chat_background.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_reveal_dialog.dart';
import 'package:all_flutter0709/features/conversation/data/conversation_repository.dart';
import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_summary.dart';
import 'package:all_flutter0709/features/conversation/presentation/conversation_controller.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_ai_speech_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_novelai_retry_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_ai_typing_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_bubble_menu_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_history_load_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_image_preview_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_panel_helper.dart';
import 'package:all_flutter0709/features/gift/presentation/controllers/gift_send_coordinator.dart';
import 'package:all_flutter0709/features/gift/presentation/gift_send_animation.dart';
import 'package:all_flutter0709/features/gift/presentation/gift_sheet.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_video_preview_page.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_scroll_helper.dart';
import 'package:all_flutter0709/core/vip/vip_chat_limit_exception.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_send_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_album_pick_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/vip_chat_guard.dart';
import 'package:all_flutter0709/features/user/data/user_repository.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_voice_play_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_voice_record_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/mappers/chat_item_mapper.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_bottom_panel_host.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_input_bar.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_message_area.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/conversation_chat_app_bar.dart';
import 'package:all_flutter0709/features/user/data/user_remark_store.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:flutter/foundation.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';

/// 单聊页；未登录时拦截并跳转登录，不加载会话消息。
class ConversationChatPage extends ConsumerStatefulWidget {
  const ConversationChatPage({
    super.key,
    required this.chatId,
    this.initialPeerName,
    this.initialPeerAvatar,
    this.initialPeerUserType,
  });

  final String chatId;

  /// 路由预填的对方昵称（例如从个人主页「私信」进入）。
  final String? initialPeerName;

  /// 路由预填的对方头像。
  final String? initialPeerAvatar;

  /// 路由预填的对方账号类型。
  final int? initialPeerUserType;

  @override
  ConsumerState<ConversationChatPage> createState() =>
      _ConversationChatPageState();
}

class _ConversationChatPageState extends ConsumerState<ConversationChatPage> {
  final _scrollController = ScrollController();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  final _sendHelper = ChatSendHelper();
  final _imagePreviewHelper = const ChatImagePreviewHelper();
  final _aiTypingHelper = ChatAiTypingHelper();
  late final ChatScrollHelper _scrollHelper;
  late final ChatVoiceRecordHelper _voiceRecordHelper;
  late final ChatVoicePlayHelper _voicePlayHelper;
  late final ChatPanelHelper _panelHelper;
  late final ChatBubbleMenuHelper _bubbleMenuHelper;
  late final ChatHistoryLoadHelper _historyLoadHelper;

  /// 在 dispose 里不能依赖 ref，提前拿到 controller 以便可靠清除 active 会话。
  ConversationController? _conversationController;
  StreamSubscription<GiftSendEvent>? _giftSendSubscription;

  /// 备注变化时刷新标题。Provider 本身不会在 notifyListeners 时重建页面。
  UserRemarkStore? _remarkStore;

  /// 对方昵称。路由没带名字时，用会话列表里的昵称，备注在标题处另算。
  String get _peerName {
    if (_anonymousBottleChat) {
      if (BottleRevealStore.peerRevealed(widget.chatId)) {
        final realName = BottleRevealStore.peerNameOf(widget.chatId);
        if (realName.isNotEmpty) {
          return realName;
        }
      }
      final routedName = widget.initialPeerName?.trim() ?? '';
      if (routedName.isNotEmpty) {
        return BottleAnonymousDisplay.nameOf(routedName);
      }
      final conversationList =
          _conversationController?.conversationsState.value ??
          const <ConversationSummary>[];
      for (final item in conversationList) {
        if (item.conversationId == widget.chatId &&
            item.name.trim().isNotEmpty) {
          return BottleAnonymousDisplay.nameOf(item.name);
        }
      }
      return BottleAnonymousDisplay.fallbackName;
    }
    final routedName = widget.initialPeerName?.trim() ?? '';
    if (routedName.isNotEmpty) {
      return routedName;
    }
    final conversationList =
        _conversationController?.conversationsState.value ??
        const <ConversationSummary>[];
    for (final item in conversationList) {
      if (item.conversationId == widget.chatId && item.name.trim().isNotEmpty) {
        return item.name.trim();
      }
    }
    return '用户$_peerUserId';
  }

  String get _peerAvatar {
    if (_anonymousBottleChat) {
      final realAvatar = BottleRevealStore.peerAvatarOf(widget.chatId);
      if (realAvatar.isNotEmpty) {
        return realAvatar;
      }
      return BottleAnonymousDisplay.avatarOf(_resolvedPeerGender);
    }
    final routedAvatar = widget.initialPeerAvatar?.trim() ?? '';
    if (routedAvatar.isNotEmpty) {
      return routedAvatar;
    }
    final conversationList =
        _conversationController?.conversationsState.value ??
        const <ConversationSummary>[];
    for (final item in conversationList) {
      if (item.conversationId == widget.chatId &&
          item.avatar.trim().isNotEmpty) {
        return item.avatar.trim();
      }
    }
    return '';
  }

  int get _peerUserType => widget.initialPeerUserType ?? 0;

  /// 普通私聊就是 chatId；漂流瓶会话从 bottle_{bid}_{userid} 解析对方。
  String get _peerUserId => BottleChatId.peerUserIdOf(widget.chatId);

  ConversationSummary? get _conversationSummary {
    final conversationList =
        _conversationController?.conversationsState.value ??
        const <ConversationSummary>[];
    for (final item in conversationList) {
      if (item.conversationId == widget.chatId) {
        return item;
      }
    }
    return null;
  }

  /// 匿名漂流瓶会话：双方都看不到对方真实资料。
  bool get _anonymousBottleChat {
    return BottleChatId.isBottle(widget.chatId);
  }

  /// 当前账号在这条会话里展示的自己头像。匿名瓶把真实头像交给气泡，由现身标记决定是否露出。
  String _displayMyAvatar() {
    final accountModel = ref.read(accountProvider);
    if (_anonymousBottleChat) {
      return accountModel?.avatar ?? '';
    }
    return BottleAnonymousAvatar.selfAvatarOf(
      anonymousBottleChat: false,
      gender: accountModel?.gender ?? 0,
      realAvatar: accountModel?.avatar ?? '',
    );
  }

  int get _resolvedPeerGender {
    if (_peerGender != 0) {
      return _peerGender;
    }
    final summaryGender = _conversationSummary?.peerGender ?? 0;
    if (summaryGender != 0) {
      return summaryGender;
    }
    for (final message in _currentMessages()) {
      if (message.peerGender != 0) {
        return message.peerGender;
      }
    }
    return 0;
  }

  bool get _peerIsAi => UserType.isAi(_peerUserType);

  bool _isVoiceMode = false;
  bool _isSubmitting = false;
  String? _speechLoadingId;
  bool _speechBusy = false;
  final ChatAiSpeechHelper _aiSpeechHelper = const ChatAiSpeechHelper();
  final ChatNovelAiRetryHelper _novelAiRetryHelper =
      const ChatNovelAiRetryHelper();
  int _peerGender = 0;

  /// 下一条文字要带上的引用。发图片或语音不会清掉。
  ChatQuote? _pendingQuote;

  /// 正在滚过去的原消息 id。非空时列表会把这条建出来。
  String? _quoteScrollItemId;
  final _quoteScrollKey = GlobalKey();

  /// 点引用后正在闪烁整行背景的原消息。
  String? _flashingMessageId;
  int _flashRevision = 0;

  /// 点击发送后刚插入、正在播放入场动画的消息。
  String? _appearingMessageId;
  bool _showHistoryLoading = false;

  VipChatGuard get _vipChatGuard => VipChatGuard(appConfig: AppConfig.instance);

  @override
  void initState() {
    super.initState();
    unawaited(_loadPeerGender());
    _scrollHelper = ChatScrollHelper(_scrollController);
    _panelHelper = ChatPanelHelper(
      inputFocusNode: _focusNode,
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
    );
    _voicePlayHelper = ChatVoicePlayHelper(
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
    );
    _voiceRecordHelper = ChatVoiceRecordHelper(
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
      onSend: _sendVoice,
      onTip: (text) {
        if (mounted) {
          _showSnackBar(text);
        }
      },
      onHidePanel: _panelHelper.hidePanel,
      isBusy: () => _isSubmitting,
    );
    _bubbleMenuHelper = ChatBubbleMenuHelper(
      onUpdate: () {
        if (mounted) {
          setState(() {});
        }
      },
      deleteMessage: (message) {
        return ref
            .read(conversationControllerProvider)
            .deleteMessage(
              conversationId: widget.chatId,
              clientMessageId: message.clientMessageId,
              msgId: message.msgId,
            );
      },
      recallMessage: (message) {
        return ref
            .read(conversationControllerProvider)
            .recallMessage(
              conversationId: widget.chatId,
              clientMessageId: message.clientMessageId,
              msgId: message.msgId,
            );
      },
      stopIfPlaying: (messageId) async {
        if (_voicePlayHelper.playingMessageId != messageId) {
          return;
        }
        await _voicePlayHelper.stop();
      },
      onTip: (text) {
        if (mounted) {
          _showSnackBar(text);
        }
      },
      quoteMessage: _beginQuote,
    );
    _conversationController = ref.read(conversationControllerProvider);
    _conversationController!.addListener(_onConversationChanged);
    if (BottleChatId.isBottle(widget.chatId)) {
      BottleRevealStore.instance.addListener(_onConversationChanged);
    }
    _historyLoadHelper = ChatHistoryLoadHelper(
      scrollController: _scrollController,
      hasOlderMessages: () {
        return _conversationController!.hasOlderMessages(widget.chatId);
      },
      loadOlderMessages: (beforeCommit) {
        return _conversationController!.loadOlderMessages(
          widget.chatId,
          beforeCommit: beforeCommit,
        );
      },
      onLoadingChanged: (visible) {
        if (mounted) {
          setState(() => _showHistoryLoading = visible);
        }
      },
    )..attach();
    _giftSendSubscription = ref
        .read(giftSendCoordinatorProvider)
        .events
        .listen(_onGiftSendEvent);
    _remarkStore = ref.read(userRemarkStoreProvider);
    _remarkStore!.addListener(_onConversationChanged);
    _focusNode.addListener(_handleFocusChange);
    _textController.addListener(_handleTextChanged);
    ChatNovelAiRetryHelper.finishedTick.addListener(_onNovelAiRetryFinished);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // 未登录时 push 登录页；勿再 pop，否则会把刚打开的登录页关掉。
      if (!context.ensureLoggedIn()) {
        return;
      }
      unawaited(_conversationController!.openConversation(widget.chatId));
      if (BottleChatId.isBottle(widget.chatId)) {
        unawaited(BottleRevealStore.ingestIncoming(_currentMessages()));
      }
    });
  }

  @override
  void dispose() {
    _giftSendSubscription?.cancel();
    _historyLoadHelper.dispose();
    unawaited(_voicePlayHelper.dispose());
    unawaited(_voiceRecordHelper.dispose());
    _conversationController
      ?..removeListener(_onConversationChanged)
      ..closeConversation(widget.chatId);
    if (BottleChatId.isBottle(widget.chatId)) {
      BottleRevealStore.instance.removeListener(_onConversationChanged);
    }
    _remarkStore?.removeListener(_onConversationChanged);
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _textController
      ..removeListener(_handleTextChanged)
      ..dispose();
    ChatNovelAiRetryHelper.finishedTick.removeListener(_onNovelAiRetryFinished);
    _scrollController.dispose();
    super.dispose();
  }

  void _onConversationChanged() {
    if (mounted) {
      setState(() {});
    }
    if (_anonymousBottleChat) {
      unawaited(BottleRevealStore.ingestIncoming(_currentMessages()));
    }
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _scrollHelper.scrollToBottom();
    }
  }

  void _handleTextChanged() {
    _scrollHelper.onTextChanged(
      length: _textController.text.length,
      hasFocus: _focusNode.hasFocus,
    );
  }

  /// 收起键盘与自定义面板，并取消气泡长按选中。
  void _resetInputState() {
    _panelHelper.hidePanel();
    _bubbleMenuHelper.hide();
  }

  /// 打开对方个人主页。主页展示昵称，不用备注。
  /// 匿名瓶要等对方现身之后才能进。
  void _openPeerProfile() {
    if (_anonymousBottleChat &&
        !BottleRevealStore.peerRevealed(widget.chatId)) {
      return;
    }
    _resetInputState();
    openUserDetailPage(
      context,
      userId: _peerUserId,
      name: _peerName,
      avatar: _peerAvatar,
      userType: _peerUserType,
    );
  }

  /// 气泡点按：图片预览；语音播放下一步挂在 [VoiceMessage] 分支。
  /// 长按「引用」：记下快照，并回到键盘输入。
  void _beginQuote(MessageItem item) {
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final raw = _rawMessageForQuote(msgId: item.msgId, isSender: item.isRight);
    final quote = raw == null
        ? null
        : ChatQuote.fromMessage(
            message: raw,
            myUserId: account.userId,
            myName: account.name,
            anonymousSelfName: _anonymousBottleChat ? '我' : null,
            anonymousPeerName: _anonymousBottleChat ? _peerName : null,
          );
    if (quote == null) {
      _showSnackBar('无法引用');
      return;
    }
    setState(() {
      _pendingQuote = quote;
      _isVoiceMode = false;
    });
    _panelHelper.updatePanelType(ChatPanelType.keyboard);
    _focusNode.requestFocus();
  }

  /// 点引用块：图片打开画廊，其他类型滚到原气泡。已撤回的不进来。
  Future<void> _openQuote(ChatQuote quote) async {
    if (quote.revoked) {
      return;
    }
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final messageList = _currentMessages();
    final target = ChatQuote.findTarget(
      quote: quote,
      messageList: messageList,
      myUserId: account.userId,
    );
    if (target == null) {
      if (!quote.opensImage) {
        _showSnackBar('无法定位到原消息');
      }
      return;
    }
    final itemList = buildChatItems(
      messageList,
      myAvatar: _displayMyAvatar(),
      peerAvatar: _peerAvatar,
      myGender: ref.read(accountProvider)?.gender ?? 0,
    );
    if (target.isImage) {
      for (final item in itemList) {
        if (item is ImageMessage && item.id == target.itemId) {
          _imagePreviewHelper.open(
            context: context,
            tappedItem: item,
            items: itemList,
          );
          return;
        }
      }
      return;
    }
    if (!itemList.any(
      (item) => item is MessageItem && item.id == target.itemId,
    )) {
      _showSnackBar('无法定位到原消息');
      return;
    }
    setState(() => _quoteScrollItemId = target.itemId);
    final found = await _scrollHelper.revealItem(targetKey: _quoteScrollKey);
    if (!mounted) {
      return;
    }
    if (!found) {
      setState(() => _quoteScrollItemId = null);
      _showSnackBar('无法定位到原消息');
      return;
    }
    _flashMessageRow(target.itemId);
  }

  void _flashMessageRow(String messageId) {
    final revision = _flashRevision + 1;
    setState(() {
      _quoteScrollItemId = null;
      _flashingMessageId = messageId;
      _flashRevision = revision;
    });
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted || _flashRevision != revision) {
        return;
      }
      setState(() => _flashingMessageId = null);
    });
  }

  ConversationMessage? _rawMessageForQuote({
    required int msgId,
    required bool isSender,
  }) {
    for (final message in _currentMessages()) {
      if (message.msgId == msgId &&
          message.isSender == isSender &&
          !message.isRecall) {
        return message;
      }
    }
    return null;
  }

  List<ConversationMessage> _currentMessages() {
    final state = ref
        .read(conversationControllerProvider)
        .messagesStateOf(widget.chatId);
    if (state is! AsyncData<List<ConversationMessage>>) {
      return const <ConversationMessage>[];
    }
    return state.value;
  }

  void _handleMessageTap(MessageItem message, List<ChatItem> itemList) {
    _resetInputState();
    switch (message) {
      case ImageMessage():
        if (message.hasLive && !message.canPlayLive) {
          AppToast.show(
            context,
            message.deliveryStatus == MessageDeliveryStatus.sending
                ? '实况处理中'
                : '实况无法播放',
          );
          break;
        }
        _imagePreviewHelper.open(
          context: context,
          tappedItem: message,
          items: itemList,
        );
      case VideoMessage():
        _openVideo(message);
      case VoiceMessage():
        unawaited(_playVoice(message));
      case TopicMessage(:final tid):
        if (tid.isEmpty) {
          break;
        }
        unawaited(context.push('${AppRoutes.topic}/detail/$tid'));
      case TextMessage():
      case GiftMessage():
        break;
    }
  }

  /// Android 系统返回：录音、气泡菜单、表情/拓展面板，或系统键盘仍在屏幕上时先收起。
  ///
  /// 键盘已经收起后不再拦截。系统返回收起键盘时输入框焦点经常还在，
  /// 若继续拦截，下一次返回只会取消焦点，页面要再按一次才退出。
  bool get _blockAndroidBack {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    if (_voiceRecordHelper.isRecording || _bubbleMenuHelper.isVisible) {
      return true;
    }
    if (_panelHelper.currentPanelType == ChatPanelType.keyboard) {
      return MediaQuery.viewInsetsOf(context).bottom > 0;
    }
    return _panelHelper.isPanelOrKeyboardVisible;
  }

  void _toggleVoiceMode() {
    if (_voiceRecordHelper.isRecording || _isSubmitting) {
      return;
    }

    final nextVoiceMode = !_isVoiceMode;
    setState(() {
      _isVoiceMode = nextVoiceMode;
    });
    if (nextVoiceMode) {
      _panelHelper.hidePanel();
    } else {
      _panelHelper.updatePanelType(ChatPanelType.keyboard);
    }
    _scrollHelper.scrollToBottom();
  }

  void _toggleEmoji() {
    if (_voiceRecordHelper.isRecording || _isSubmitting) {
      return;
    }
    if (_isVoiceMode) {
      setState(() {
        _isVoiceMode = false;
      });
    }
    _panelHelper.handleEmojiBtnClick();
    _scrollHelper.scrollToBottom();
  }

  void _togglePanel() {
    if (_voiceRecordHelper.isRecording || _isSubmitting) {
      return;
    }
    if (_panelHelper.currentPanelType == ChatPanelType.tool) {
      if (_isVoiceMode) {
        _panelHelper.hidePanel();
      } else {
        _panelHelper.updatePanelType(ChatPanelType.keyboard);
      }
    } else {
      _panelHelper.updatePanelType(ChatPanelType.tool);
    }
    _scrollHelper.scrollToBottom();
  }

  void _insertEmoji(String emoji) {
    _panelHelper.insertText(textController: _textController, text: emoji);
  }

  void _deleteEmoji() {
    _textController.value = QqEmojiEditing.deleteBackward(
      _textController.value,
    );
  }

  Future<void> _loadPeerGender() async {
    if (_peerIsAi) {
      return;
    }
    if (_anonymousBottleChat) {
      final gender = _resolvedPeerGender;
      if (gender != 0 && mounted) {
        setState(() => _peerGender = gender);
      }
      return;
    }
    try {
      final profile = await const UserRepository().getUserProfile(
        toUserId: _peerUserId,
      );
      if (!mounted) {
        return;
      }
      setState(() => _peerGender = profile.gender);
    } catch (_) {}
  }

  void _showVipTip(String? tip) {
    if (tip == null || tip.isEmpty || !mounted) {
      return;
    }
    AppToast.show(context, tip);
  }

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSubmitting) {
      return;
    }
    if (ChatSendHelper.isTextTooLong(text)) {
      AppToast.show(context, '消息最多${ChatSendHelper.maxTextCharacterCount}字');
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final quote = _pendingQuote;
    setState(() {
      _isSubmitting = true;
      _pendingQuote = null;
    });

    try {
      final vipTip = await _sendHelper.sendText(
        controller: ref.read(conversationControllerProvider),
        conversationId: widget.chatId,
        text: text,
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
        extend: quote?.mergeIntoExtend('') ?? '',
        onBubbleInserted: _onTextBubbleInserted,
      );
      _textController.clear();
      _startAiTypingIfNeeded();
      _showVipTip(vipTip);
    } on VipChatLimitException catch (error) {
      if (mounted) {
        await handleVipChatLimitException(context, error);
      }
    } catch (error) {
      _showSnackBar(error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _onTextBubbleInserted(String messageId) {
    if (!mounted) {
      return;
    }
    setState(() => _appearingMessageId = messageId);
    _scrollHelper.animateToBottom();
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (!mounted || _appearingMessageId != messageId) {
        return;
      }
      setState(() => _appearingMessageId = null);
    });
  }

  Future<void> _revealSelf() async {
    if (!_anonymousBottleChat ||
        BottleRevealStore.selfRevealed(widget.chatId)) {
      return;
    }
    final confirmed = await showBottleRevealDialog(context);
    if (!confirmed || !mounted) {
      return;
    }
    await BottleRevealStore.markSelfRevealed(widget.chatId);
    if (!mounted) {
      return;
    }
    _panelHelper.hidePanel();
    AppToast.show(context, '已现身，之后发出的消息会显示真实头像');
  }

  Future<void> _sendGift() async {
    if (_isSubmitting) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final selfId = ref.read(accountProvider)?.userId;
    if (_anonymousBottleChat) {
      return;
    }
    if (selfId != null && selfId == _peerUserId) {
      AppToast.show(context, '不能给自己送礼');
      return;
    }
    _panelHelper.hidePanel();
    await showGiftSheet(
      context,
      toUserId: _peerUserId,
      type: 4,
      chat: GiftChatContext(
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
        conversationId: widget.chatId,
      ),
      onCombo: (giftModel, count) {
        if (!mounted) {
          return;
        }
        unawaited(
          playGiftSendAnimation(
            context,
            pictureUrl: giftModel.pictureUrl,
            count: count,
          ),
        );
      },
    );
  }

  void _onGiftSendEvent(GiftSendEvent event) {
    if (!mounted ||
        event.command.type != 4 ||
        event.command.toUserId != _peerUserId) {
      return;
    }
    if (!event.isSuccess) {
      _showSnackBar(event.error.toString().replaceFirst('Exception: ', ''));
      return;
    }
    if (event.chatMessageError != null) {
      _showSnackBar('礼物已送出，消息发送失败');
      return;
    }
    _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
    _showVipTip(event.chatVipTip);
  }

  Future<void> _sendImage() async {
    if (_isSubmitting) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    if (!_peerIsAi) {
      if (!await applyVipSendEvaluation(
        context,
        _vipChatGuard.beforePickImage(account, peerUserId: _peerUserId),
      )) {
        return;
      }
    }

    if (!mounted) {
      return;
    }
    final picked = await _sendHelper.pickAlbumMedia(context);
    if (!mounted || picked == null) {
      return;
    }
    switch (picked) {
      case ChatAlbumImage(:final file):
        await _sendPickedImage(file);
      case ChatAlbumVideo():
        _panelHelper.hidePanel();
        unawaited(_sendPickedVideo(picked.asset));
      case ChatAlbumLiveImage():
        _panelHelper.hidePanel();
        unawaited(_sendPickedLiveImage(picked.asset));
    }
  }

  Future<void> _sendPickedLiveImage(AssetEntity asset) async {
    try {
      final vipTip = await _sendHelper.sendLiveImage(
        controller: ref.read(conversationControllerProvider),
        conversationId: widget.chatId,
        asset: asset,
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
        onBubbleInserted: () {
          if (!mounted) {
            return;
          }
          _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
        },
      );
      if (!mounted) {
        return;
      }
      _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
      _startAiTypingIfNeeded();
      _showVipTip(vipTip);
    } on VipChatLimitException catch (error) {
      if (mounted) {
        await handleVipChatLimitException(context, error);
      }
    } catch (error, stackTrace) {
      ChatSendLog.d('页面发实况图失败: $error');
      ChatSendLog.d('$stackTrace');
      if (mounted) {
        _showSnackBar(error.toString());
      }
    }
  }

  Future<void> _sendPickedImage(File imageFile) async {
    final imageSize = await _sendHelper.readImageSize(imageFile);

    setState(() {
      _isSubmitting = true;
    });
    _panelHelper.hidePanel();

    try {
      final vipTip = await _sendHelper.sendImage(
        controller: ref.read(conversationControllerProvider),
        conversationId: widget.chatId,
        imageFile: imageFile,
        imageSize: imageSize,
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
      );
      _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
      _startAiTypingIfNeeded();
      _showVipTip(vipTip);
    } on VipChatLimitException catch (error) {
      if (mounted) {
        await handleVipChatLimitException(context, error);
      }
    } catch (error, stackTrace) {
      ChatSendLog.d('页面发图失败: $error');
      ChatSendLog.d('$stackTrace');
      _showSnackBar(error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  ConversationMessage? _rawMessageByClientId(int clientMessageId) {
    final async = _conversationController
        ?.messagesListenableOf(widget.chatId)
        .value;
    final list = async?.asData?.value;
    if (list == null) {
      return null;
    }
    for (final item in list) {
      if (item.clientMessageId == clientMessageId) {
        return item;
      }
    }
    return null;
  }

  void _openVideo(VideoMessage message) {
    final local = message.videoPath?.trim() ?? '';
    final hasLocal = local.isNotEmpty && File(local).existsSync();
    final videoUrl = message.videoUrl?.trim() ?? '';
    final raw = _rawMessageByClientId(message.clientMessageId);
    final filename = raw?.filename.trim() ?? '';
    final extend = raw?.extend.trim() ?? '';
    final videoHttpUrl = ValueUtil.getVideoUrlByFileName(
      filename.isEmpty ? null : filename,
    );
    final imageHttpUrl = ValueUtil.getQiniuUrlByFileName(
      filename.isEmpty ? null : filename,
      keepOriginal: true,
    );
    ChatVideoLog.d(
      '点击视频 msgId=${message.msgId} clientId=${message.clientMessageId} '
      'status=${message.deliveryStatus} '
      'local=$local hasLocal=$hasLocal '
      'videoUrl=${videoUrl.isEmpty ? "(空)" : videoUrl} '
      'filename=$filename subtype=${raw?.messageType.subtype} '
      'extend=$extend',
    );
    ChatVideoLog.d(
      '拼址对照 storageHttp=${AppConfig.instance.cloudStorageHttp} '
      'videoHttp=${AppConfig.instance.cloudStorageVideoHttp} '
      '当前播放址(keepOriginal)=$imageHttpUrl '
      '视频域名址(getVideoUrlByFileName)=$videoHttpUrl',
    );
    if (message.deliveryStatus == MessageDeliveryStatus.sending && !hasLocal) {
      ChatVideoLog.d('未打开预览：发送中且本地文件未就绪');
      AppToast.show(context, '视频处理中');
      return;
    }
    if (!hasLocal &&
        (message.deliveryStatus != MessageDeliveryStatus.sent ||
            videoUrl.isEmpty)) {
      ChatVideoLog.d('未打开预览：无本地且远端不可用 sent=${message.deliveryStatus}');
      AppToast.show(context, '视频无法播放');
      return;
    }
    unawaited(
      TopicVideoPreviewPage.open(
        context: context,
        filePath: hasLocal ? local : null,
        videoUrl: videoUrl,
      ),
    );
  }

  Future<void> _sendPickedVideo(AssetEntity asset) async {
    try {
      final vipTip = await _sendHelper.sendVideo(
        controller: ref.read(conversationControllerProvider),
        conversationId: widget.chatId,
        asset: asset,
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
        onBubbleInserted: () {
          if (!mounted) {
            return;
          }
          _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
        },
      );
      if (!mounted) {
        return;
      }
      _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
      _showVipTip(vipTip);
    } on VipChatLimitException catch (error) {
      if (mounted) {
        await handleVipChatLimitException(context, error);
      }
    } catch (error, stackTrace) {
      ChatSendLog.d('页面发视频失败: $error');
      ChatSendLog.d('$stackTrace');
      if (mounted) {
        _showSnackBar(error.toString());
      }
    }
  }

  Future<void> _sendVoice(ChatVoiceStopResult result) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final audioFile = result.file;
    if (audioFile == null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    try {
      final vipTip = await _sendHelper.sendVoice(
        controller: ref.read(conversationControllerProvider),
        conversationId: widget.chatId,
        audioFile: audioFile,
        filename: result.filename,
        durationSeconds: result.durationSeconds,
        peerName: _peerName,
        peerAvatar: _peerAvatar,
        peerUserType: _peerUserType,
        peerGender: _peerGender,
      );
      _scrollHelper.forceScrollToBottom(itemCount: _currentItemCountHint());
      _showVipTip(vipTip);
    } on VipChatLimitException catch (error) {
      if (mounted) {
        await handleVipChatLimitException(context, error);
      }
    } catch (error, stackTrace) {
      ChatSendLog.d('页面发语音失败: $error');
      ChatSendLog.d('$stackTrace');
      _showSnackBar(error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  /// 请求在旧页面发出、人已经回到聊天页时，用这次通知把提示和新图刷出来。
  void _onNovelAiRetryFinished() {
    if (!mounted) {
      return;
    }
    setState(() {});
    unawaited(_conversationController?.syncMessagesFromServer());
  }

  /// 生图失败后的付费入口。服务端按 msgid 取出原来的提示词，走 NovelAI。
  Future<void> _retryImageWithNovelAi(TipsItem item) async {
    if (ChatNovelAiRetryHelper.isInFlight(item.msgId) ||
        item.msgId <= 0 ||
        !item.novelAiRetry) {
      return;
    }
    final account = ref.read(accountProvider);
    if (account == null) {
      return;
    }
    final messages =
        _conversationController
            ?.messagesListenableOf(widget.chatId)
            .value
            .asData
            ?.value ??
        const <ConversationMessage>[];
    ConversationMessage? source;
    for (final message in messages) {
      if (message.msgId == item.msgId) {
        source = message;
        break;
      }
    }
    if (source == null) {
      _showSnackBar('这条还没同步好');
      return;
    }
    setState(() {});
    try {
      await _novelAiRetryHelper.retry(
        msgId: item.msgId,
        userId: account.userId,
        currentExtend: source.extend,
        repository: ref.read(conversationRepositoryProvider),
      );
      if (!mounted) {
        return;
      }
      await _conversationController?.syncMessagesFromServer();
    } catch (error) {
      if (mounted) {
        _showSnackBar(HttpClient.instance.describeError(error));
      }
    } finally {
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// 点喇叭：有沙盒文件就播。没有则等 [ChatAiSpeechHelper] 合成，完成后由本页播放。
  ///
  /// 合成请求不挂在本页上。离开聊天后请求继续写文件；再进来点同一条会接上同一次结果。
  Future<void> _playAiSpeech(TextMessage message) async {
    if (_speechBusy) {
      return;
    }
    if (_voicePlayHelper.playingMessageId == message.id) {
      await _voicePlayHelper.stop();
      return;
    }
    _speechBusy = true;
    try {
      final cached = await _aiSpeechHelper.cachedPath(message.msgId);
      if (!mounted) {
        return;
      }
      if (cached != null) {
        await _voicePlayHelper.toggle(messageId: message.id, filePath: cached);
        return;
      }
      setState(() {
        _speechLoadingId = message.id;
      });
      final path = await _aiSpeechHelper.ensureFile(message.msgId);
      if (!mounted) {
        return;
      }
      await _voicePlayHelper.toggle(messageId: message.id, filePath: path);
    } on ChatAiSpeechRejected {
      if (mounted) {
        _showSnackBar('这句话暂时读不了');
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(HttpClient.instance.describeError(error));
      }
    } finally {
      _speechBusy = false;
      if (mounted && _speechLoadingId == message.id) {
        setState(() {
          _speechLoadingId = null;
        });
      }
    }
  }

  Future<void> _playVoice(VoiceMessage message) async {
    final tappingSame = _voicePlayHelper.playingMessageId == message.id;
    if (!tappingSame && !message.isRight && !message.hadPlay) {
      unawaited(
        ref
            .read(conversationControllerProvider)
            .markVoicePlayed(
              conversationId: widget.chatId,
              msgId: message.msgId,
              durationSeconds: message.seconds,
            ),
      );
    }
    try {
      await _voicePlayHelper.toggle(
        messageId: message.id,
        filePath: message.audioPath,
        audioUrl: message.audioUrl,
      );
    } catch (error) {
      _showSnackBar('语音播放失败');
    }
  }

  void _showSnackBar(String message) {
    AppToast.show(context, message);
  }

  int _currentItemCountHint() {
    final state = ref
        .read(conversationControllerProvider)
        .messagesStateOf(widget.chatId);
    final messages = state is AsyncData<List<ConversationMessage>>
        ? state.value
        : const <ConversationMessage>[];
    return buildChatItems(messages).length;
  }

  int _incomingMessageCount() {
    final state = ref
        .read(conversationControllerProvider)
        .messagesStateOf(widget.chatId);
    final messages = state is AsyncData<List<ConversationMessage>>
        ? state.value
        : const <ConversationMessage>[];
    return messages.where((message) => !message.isSender).length;
  }

  void _startAiTypingIfNeeded() {
    if (!_peerIsAi) {
      return;
    }
    _aiTypingHelper.startWaiting(_incomingMessageCount());
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(conversationControllerProvider);
    ref.watch(accountProvider);
    final myAvatar = _displayMyAvatar();
    final messagesListenable = controller.messagesListenableOf(widget.chatId);
    final conversationName = _anonymousBottleChat
        ? _peerName
        : ref
              .watch(userRemarkStoreProvider)
              .displayName(userId: _peerUserId, nickname: _peerName);

    // Android 系统返回：键盘还在、自定义面板、录音或气泡菜单开着时先收起。
    return PopScope(
      canPop: !_blockAndroidBack,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        if (_bubbleMenuHelper.isVisible) {
          _bubbleMenuHelper.hide();
          return;
        }
        _panelHelper.hidePanel();
      },
      child: Scaffold(
        backgroundColor: context.palette.chatBackground,
        resizeToAvoidBottomInset: false,
        appBar: ConversationChatAppBar(
          messagesListenable: messagesListenable,
          conversationName: conversationName,
          peerIsAi: _peerIsAi,
          aiTypingHelper: _aiTypingHelper,
          onLeadingPressed: () => Navigator.of(context).pop(),
          onPeerPressed: _openPeerProfile,
          showPeerAction: !_anonymousBottleChat,
          isBottleChat: BottleChatId.isBottle(widget.chatId),
        ),
        body: Stack(
          key: _bubbleMenuHelper.overlayStackKey,
          children: [
            Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      if (BottleChatId.isBottle(widget.chatId))
                        const Positioned.fill(child: BottleChatBackground()),
                      Positioned.fill(
                        child: NotificationListener<ScrollEndNotification>(
                          onNotification: (notification) {
                            _historyLoadHelper.onScrollEnd();
                            return false;
                          },
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (_) {
                              _historyLoadHelper.onPointerDown();
                            },
                            onPointerUp: (_) {
                              _historyLoadHelper.onPointerUp();
                            },
                            onPointerCancel: (_) {
                              _historyLoadHelper.onPointerCancel();
                            },
                            child: ChatMessageArea(
                              messagesListenable: messagesListenable,
                              myAvatar: myAvatar,
                              peerAvatar: _peerAvatar,
                              myGender: ref.read(accountProvider)?.gender ?? 0,
                              scrollController: _scrollController,
                              playingMessageId:
                                  _voicePlayHelper.playingMessageId,
                              selectedMessageId:
                                  _bubbleMenuHelper.selectedMessageId,
                              speechLoadingMessageId: _speechLoadingId,
                              onSpeechTap: (message) {
                                _bubbleMenuHelper.hide();
                                unawaited(_playAiSpeech(message));
                              },
                              onTipsTap: (item) {
                                unawaited(_retryImageWithNovelAi(item));
                              },
                              onRefresh: controller.syncMessagesFromServer,
                              onRetry: () {
                                unawaited(controller.syncMessagesFromServer());
                              },
                              // 点列表空白处收键盘；气泡、头像和朗读按钮各自处理点击。
                              onTap: _resetInputState,
                              onItemsChanged: _scrollHelper.scrollIfNewMessages,
                              onMessageTap: _handleMessageTap,
                              onQuoteTap: (quote) {
                                unawaited(_openQuote(quote));
                              },
                              quoteScrollItemId: _quoteScrollItemId,
                              quoteScrollKey: _quoteScrollKey,
                              appearingMessageId: _appearingMessageId,
                              flashingMessageId: _flashingMessageId,
                              flashRevision: _flashRevision,
                              onMessageLongPress: (details) {
                                _bubbleMenuHelper.show(details);
                              },
                              onAvatarTap: (message) {
                                // 右侧为自己，左侧为对方；个人主页内再校验登录。
                                if (message.direction ==
                                    MessageDirection.right) {
                                  _resetInputState();
                                  final account = ref.read(accountProvider);
                                  openUserDetailPage(
                                    context,
                                    userId: account?.userId ?? widget.chatId,
                                    name: account?.name,
                                    avatar: account?.avatar,
                                    userType: account?.userType,
                                  );
                                  return;
                                }
                                _openPeerProfile();
                              },
                            ),
                          ),
                        ),
                      ),
                      if (_showHistoryLoading)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: ColoredBox(
                              color: BottleChatId.isBottle(widget.chatId)
                                  ? Colors.transparent
                                  : context.palette.chatBackground,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 14),
                                child: Center(
                                  child: SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                ChatInputBar(
                  isVoiceMode: _isVoiceMode,
                  isEmojiPanel:
                      _panelHelper.currentPanelType == ChatPanelType.emoji,
                  isRecording: _voiceRecordHelper.isRecording,
                  willCancelRecording: _voiceRecordHelper.willCancel,
                  controller: _textController,
                  focusNode: _focusNode,
                  readOnly: _panelHelper.readOnly,
                  onToggleVoiceMode: _toggleVoiceMode,
                  onToggleEmoji: _toggleEmoji,
                  onTogglePanel: _togglePanel,
                  onInputPointerUp: _panelHelper.handleInputViewOnPointerUp,
                  onSendText: () {
                    unawaited(_sendText());
                  },
                  onVoicePointerDown: (position) {
                    unawaited(_voiceRecordHelper.handlePointerDown(position));
                  },
                  onVoicePointerMove: _voiceRecordHelper.handlePointerMove,
                  onVoicePointerUp: _voiceRecordHelper.handlePointerUp,
                  onVoicePointerCancel: _voiceRecordHelper.handlePointerCancel,
                  quote: _pendingQuote,
                  onCancelQuote: () {
                    setState(() => _pendingQuote = null);
                  },
                ),
                ChatBottomPanelHost(
                  controller: _panelHelper.controller,
                  inputFocusNode: _focusNode,
                  onPanelTypeChange: (panelType, data) {
                    _panelHelper.onPanelTypeChange(panelType, data);
                    _scrollHelper.scrollToBottom();
                  },
                  onSendImage: () {
                    unawaited(_sendImage());
                  },
                  onSendGift: () {
                    unawaited(_sendGift());
                  },
                  showGift: !_anonymousBottleChat,
                  showReveal: _anonymousBottleChat,
                  selfRevealed:
                      _anonymousBottleChat &&
                      BottleRevealStore.selfRevealed(widget.chatId),
                  onReveal: () {
                    unawaited(_revealSelf());
                  },
                  onEmojiTap: _insertEmoji,
                  onEmojiDelete: _deleteEmoji,
                ),
              ],
            ),
            ?_voiceRecordHelper.buildOverlay(),
            ?_bubbleMenuHelper.buildOverlay(),
          ],
        ),
      ),
    );
  }
}
