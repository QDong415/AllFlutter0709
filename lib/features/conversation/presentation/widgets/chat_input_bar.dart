import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/emoji/qq_emoji_span.dart';
import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:extended_text_field/extended_text_field.dart';
import 'package:flutter/material.dart';

/// QInputBarView 资源（来自 QKeyboardEmotionView）。
abstract final class ChatInputAssets {
  static const voice = 'assets/icons/chat/qinput/q_chat_voice.png';
  static const voiceDark = 'assets/icons/chat/qinput/q_chat_voice_dark.png';
  static const keyboard = 'assets/icons/chat/qinput/q_chat_keyboard.png';
  static const keyboardDark =
      'assets/icons/chat/qinput/q_chat_keyboard_dark.png';
  static const emoji = 'assets/icons/chat/qinput/q_chat_emoji.png';
  static const emojiDark = 'assets/icons/chat/qinput/q_chat_emoji_dark.png';
  static const extend = 'assets/icons/chat/qinput/q_chat_extend.png';
  static const extendDark = 'assets/icons/chat/qinput/q_chat_extend_dark.png';
  static const morePic = 'assets/icons/chat/qinput/message_more_pic.png';
  static const morePicDark =
      'assets/icons/chat/qinput/message_more_pic_dark.png';
  static const recordNormal = 'assets/icons/chat/qinput/q_white_input_btn.png';
  static const recordNormalDark =
      'assets/icons/chat/qinput/q_white_input_btn_dark.png';
  static const recordPressed =
      'assets/icons/chat/qinput/q_white_input_press_btn.png';
  static const recordPressedDark =
      'assets/icons/chat/qinput/q_white_input_press_btn_dark.png';
}

/// QInputBarViewConfiguration 色，随壳层明暗切换。
abstract final class QInputBarColors {
  /// q_input_gray_bg
  static Color barBackground(AppPalette palette) => palette.toolbar;

  /// q_border223
  static Color barBorder(AppPalette palette) => palette.divider;

  /// q_black_gray
  static Color text(AppPalette palette) => palette.ink;

  /// q_input
  static Color textViewBackground(AppPalette palette) =>
      palette.inputBackground;

  /// q_input_extend_bg
  static Color extendBackground(AppPalette palette) =>
      palette.inputExtendBackground;

  /// q_black_white
  static Color recordTitle(AppPalette palette) => palette.titleText;
}

/// 对齐 QInputBarView.m 的尺寸常量。
abstract final class QInputBarMetrics {
  static const barMinHeight = 58.0;
  static const textMinHeight = 42.0;
  static const textMaxHeight = 147.0;
  static const horizontalPadding = 6.0;
  static const itemHorizontalSpace = 6.0;
  static const switchButtonSize = 40.0;
  static const textViewHorizontalMargin = 8.0;

  /// 右侧动作位宽度：发送按钮宽，「+」靠右后左侧自然留出原 8 间距。
  static const rightActionWidth = switchButtonSize + 8;

  static double get verticalPadding =>
      (barMinHeight - switchButtonSize) / 2; // 9
}

/// 聊天底部输入栏：对齐 QInputBarView（语音 | 输入 | 表情 | +/发送）。
///
/// 底部安全区与键盘/面板高度由底部容器承接。
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.isVoiceMode,
    required this.isEmojiPanel,
    required this.isRecording,
    required this.willCancelRecording,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
    required this.onToggleVoiceMode,
    required this.onToggleEmoji,
    required this.onTogglePanel,
    required this.onInputPointerUp,
    required this.onSendText,
    required this.onVoicePointerDown,
    required this.onVoicePointerMove,
    required this.onVoicePointerUp,
    required this.onVoicePointerCancel,
    this.quote,
    this.onCancelQuote,
  });

  final bool isVoiceMode;
  final bool isEmojiPanel;
  final bool isRecording;
  final bool willCancelRecording;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool readOnly;
  final VoidCallback onToggleVoiceMode;
  final VoidCallback onToggleEmoji;
  final VoidCallback onTogglePanel;
  final VoidCallback onInputPointerUp;
  final VoidCallback onSendText;
  final ValueChanged<Offset> onVoicePointerDown;
  final ValueChanged<Offset> onVoicePointerMove;
  final VoidCallback onVoicePointerUp;
  final VoidCallback onVoicePointerCancel;

  /// 待发送文字要带上的引用。发图片或语音不会清掉它。
  final ChatQuote? quote;

  /// 关掉输入栏上的引用条。
  final VoidCallback? onCancelQuote;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hairline = 1 / MediaQuery.devicePixelRatioOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: QInputBarColors.barBackground(palette),
        border: Border(
          top: BorderSide(
            color: QInputBarColors.barBorder(palette),
            width: hairline,
          ),
        ),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (quote != null)
              _QuoteStrip(quote: quote!, onCancel: onCancelQuote),
            Padding(
              padding: EdgeInsets.fromLTRB(
                QInputBarMetrics.horizontalPadding,
                QInputBarMetrics.verticalPadding,
                QInputBarMetrics.horizontalPadding,
                QInputBarMetrics.verticalPadding,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _SwitchIconButton(
                    asset: context.themedAsset(
                      isVoiceMode
                          ? ChatInputAssets.keyboard
                          : ChatInputAssets.voice,
                      isVoiceMode
                          ? ChatInputAssets.keyboardDark
                          : ChatInputAssets.voiceDark,
                    ),
                    onTap: onToggleVoiceMode,
                  ),
                  const SizedBox(
                    width: QInputBarMetrics.textViewHorizontalMargin,
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isVoiceMode
                          ? _VoiceHoldButton(
                              key: const ValueKey('voice_button'),
                              isRecording: isRecording,
                              willCancelRecording: willCancelRecording,
                              onPointerDown: onVoicePointerDown,
                              onPointerMove: onVoicePointerMove,
                              onPointerUp: onVoicePointerUp,
                              onPointerCancel: onVoicePointerCancel,
                            )
                          : _TextInputField(
                              key: const ValueKey('text_input'),
                              controller: controller,
                              focusNode: focusNode,
                              readOnly: readOnly,
                              onSendText: onSendText,
                              onInputPointerUp: onInputPointerUp,
                            ),
                    ),
                  ),
                  const SizedBox(
                    width: QInputBarMetrics.textViewHorizontalMargin,
                  ),
                  _SwitchIconButton(
                    asset: context.themedAsset(
                      isEmojiPanel
                          ? ChatInputAssets.keyboard
                          : ChatInputAssets.emoji,
                      isEmojiPanel
                          ? ChatInputAssets.keyboardDark
                          : ChatInputAssets.emojiDark,
                    ),
                    onTap: onToggleEmoji,
                    usePointerDown: true,
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      final hasText = value.text.trim().isNotEmpty;
                      final Widget action;
                      if (hasText && !isVoiceMode) {
                        action = _SendTextButton(onTap: onSendText);
                      } else {
                        action = _SwitchIconButton(
                          asset: context.themedAsset(
                            ChatInputAssets.extend,
                            ChatInputAssets.extendDark,
                          ),
                          onTap: onTogglePanel,
                          usePointerDown: true,
                        );
                      }
                      return SizedBox(
                        width: QInputBarMetrics.rightActionWidth,
                        height: QInputBarMetrics.switchButtonSize,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: action,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 输入栏上方的引用条。点关闭之前，下一条文字会带上它。
class _QuoteStrip extends StatelessWidget {
  const _QuoteStrip({required this.quote, this.onCancel});

  final ChatQuote quote;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      color: palette.secondaryText,
      fontSize: 13,
      height: 1.2,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.secondaryText.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: buildQqEmojiInlineSpans(
                      text: quote.stripLabel,
                      style: style,
                    ),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCancel,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: palette.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// “+” 扩展面板内容，背景色对齐 q_input_extend_bg。
class ChatFuncPanel extends StatelessWidget {
  const ChatFuncPanel({
    super.key,
    required this.onSendImage,
    required this.onSendGift,
    this.showGift = true,
    this.showReveal = false,
    this.selfRevealed = false,
    this.onReveal,
  });

  final VoidCallback onSendImage;
  final VoidCallback onSendGift;

  /// 匿名漂流瓶会话不展示送礼。
  final bool showGift;

  /// 匿名漂流瓶会话在图片右边展示自我现身。
  final bool showReveal;

  /// 自己已经在这条匿名瓶会话里现身。
  final bool selfRevealed;

  /// 点击自我现身。
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: QInputBarColors.extendBackground(context.palette),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Align(
          alignment: Alignment.topLeft,
          child: Row(
            children: [
              _PanelActionButton(
                asset: context.themedAsset(
                  ChatInputAssets.morePic,
                  ChatInputAssets.morePicDark,
                ),
                label: '图片',
                onTap: onSendImage,
              ),
              if (showGift) ...[
                const SizedBox(width: 22),
                _PanelActionButton(
                  icon: Icons.card_giftcard,
                  label: '礼物',
                  onTap: onSendGift,
                ),
              ],
              if (showReveal) ...[
                const SizedBox(width: 22),
                _PanelActionButton(
                  icon: Icons.visibility_outlined,
                  label: selfRevealed ? '已现身' : '自我现身',
                  onTap: selfRevealed ? () {} : (onReveal ?? () {}),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 40×40 切换按钮（语音 / 键盘 / 表情 / +），对齐 UISwitchButtonWidth。
class _SwitchIconButton extends StatelessWidget {
  const _SwitchIconButton({
    this.asset,
    this.icon,
    required this.onTap,
    this.usePointerDown = false,
  }) : assert(asset != null || icon != null);

  final String? asset;
  final IconData? icon;
  final VoidCallback onTap;
  final bool usePointerDown;

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      width: QInputBarMetrics.switchButtonSize,
      height: QInputBarMetrics.switchButtonSize,
      child: asset != null
          ? Image.asset(asset!, fit: BoxFit.contain)
          : Icon(icon, size: 28, color: QInputBarColors.text(context.palette)),
    );

    if (usePointerDown) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onTap(),
        child: child,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    );
  }
}

/// 右侧「发送」按钮（有文字时替换「+」，对齐 QInputBarView 的 rightSendButton 切换）。
class _SendTextButton extends StatelessWidget {
  const _SendTextButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: QInputBarMetrics.rightActionWidth,
      height: QInputBarMetrics.switchButtonSize,
      child: Align(
        alignment: Alignment.center,
        child: Material(
          color: const Color(0xFF3478F6),
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: const SizedBox(
              width: 40,
              height: 32,
              child: Center(
                child: Text(
                  '发送',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 「按住说话」条，按下即录、松手结束，对齐 Android ACTION_DOWN / UP。
class _VoiceHoldButton extends StatefulWidget {
  const _VoiceHoldButton({
    super.key,
    required this.isRecording,
    required this.willCancelRecording,
    required this.onPointerDown,
    required this.onPointerMove,
    required this.onPointerUp,
    required this.onPointerCancel,
  });

  final bool isRecording;
  final bool willCancelRecording;
  final ValueChanged<Offset> onPointerDown;
  final ValueChanged<Offset> onPointerMove;
  final VoidCallback onPointerUp;
  final VoidCallback onPointerCancel;

  @override
  State<_VoiceHoldButton> createState() => _VoiceHoldButtonState();
}

class _VoiceHoldButtonState extends State<_VoiceHoldButton> {
  int? _pointer;

  @override
  Widget build(BuildContext context) {
    final title = widget.willCancelRecording
        ? '松开手指，取消发送'
        : (widget.isRecording ? '松开 结束' : '按住说话');
    final titleColor = widget.willCancelRecording
        ? const Color(0xFFD93025)
        : QInputBarColors.recordTitle(context.palette);

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_pointer != null) {
          return;
        }
        _pointer = event.pointer;
        widget.onPointerDown(event.position);
      },
      onPointerMove: (event) {
        if (event.pointer != _pointer) {
          return;
        }
        widget.onPointerMove(event.position);
      },
      onPointerUp: (event) {
        if (event.pointer != _pointer) {
          return;
        }
        _pointer = null;
        widget.onPointerUp();
      },
      onPointerCancel: (event) {
        if (event.pointer != _pointer) {
          return;
        }
        _pointer = null;
        widget.onPointerCancel();
      },
      child: SizedBox(
        height: QInputBarMetrics.textMinHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: widget.willCancelRecording
                ? const Color(0xFFFCE8E6)
                : QInputBarColors.textViewBackground(context.palette),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: widget.willCancelRecording
                  ? const Color(0xFFD93025)
                  : QInputBarColors.barBorder(context.palette),
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: titleColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 多行输入框：对齐 UIInputTextViewMinHeight / MaxHeight、圆角与内边距。
class _TextInputField extends StatelessWidget {
  const _TextInputField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
    required this.onSendText,
    required this.onInputPointerUp,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool readOnly;
  final VoidCallback onSendText;
  final VoidCallback onInputPointerUp;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: QInputBarMetrics.textMinHeight,
        maxHeight: QInputBarMetrics.textMaxHeight,
      ),
      child: Listener(
        onPointerUp: (_) => onInputPointerUp(),
        child: ExtendedTextField(
          controller: controller,
          focusNode: focusNode,
          readOnly: readOnly,
          showCursor: true,
          specialTextSpanBuilder: qqEmojiSpanBuilder,
          minLines: 1,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.send,
          // 系统键盘的 send 默认会结束编辑并取消焦点；发送后继续保持键盘。
          onEditingComplete: () {},
          onSubmitted: (_) => onSendText(),
          onTapOutside: (_) {},
          style: TextStyle(
            fontSize: 17.5,
            color: QInputBarColors.text(palette),
            height: 1.25,
          ),
          decoration: InputDecoration(
            hintText: '发消息',
            hintStyle: TextStyle(
              color: palette.secondaryText.withValues(alpha: 0.7),
              fontSize: 17.5,
            ),
            filled: true,
            fillColor: QInputBarColors.textViewBackground(palette),
            isDense: true,
            contentPadding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelActionButton extends StatelessWidget {
  const _PanelActionButton({
    this.asset,
    this.icon,
    required this.label,
    required this.onTap,
  }) : assert(asset != null || icon != null);

  final String? asset;
  final IconData? icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: asset != null
                ? Image.asset(
                    asset!,
                    width: 36,
                    height: 36,
                    fit: BoxFit.contain,
                  )
                : Icon(icon, size: 30, color: const Color(0xFFE85D75)),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
        ],
      ),
    );
  }
}
