import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_pick_media_preview.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_catalog.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 捞到瓶子后先展示内容。点回复返回 true，点遮罩或扔回海里返回 false。
///
/// [onReply] 不为空时，点回复会先进入 loading，等回调完成再关弹框。
Future<bool> showBottlePickResultDialog(
  BuildContext context, {
  required BottlePickResultModel resultModel,
  Future<void> Function()? onReply,
}) async {
  final reply = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: const Color(0xB3142C48),
    builder: (dialogContext) =>
        BottlePickResultDialog(resultModel: resultModel, onReply: onReply),
  );
  return reply == true;
}

/// 捞瓶结果弹框：对方、心情、正文和附件。回复进入聊天，扔回海里返回 false。
class BottlePickResultDialog extends StatefulWidget {
  const BottlePickResultDialog({
    super.key,
    required this.resultModel,
    this.onReply,
  });

  /// 刚捞到的瓶子。
  final BottlePickResultModel resultModel;

  /// 点回复后要做的请求。为空时立刻关弹框。
  final Future<void> Function()? onReply;

  static const _cardColor = Color(0xFFE0F4FF);
  static const _replyColor = Color(0xFF3DB8FF);

  @override
  State<BottlePickResultDialog> createState() => _BottlePickResultDialogState();
}

class _BottlePickResultDialogState extends State<BottlePickResultDialog> {
  var _replying = false;

  Future<void> _onReplyTap() async {
    if (_replying) {
      return;
    }
    final onReply = widget.onReply;
    if (onReply == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _replying = true);
    try {
      await onReply();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _replying = false);
    }
  }

  void _onThrowBackTap() {
    if (_replying) {
      return;
    }
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final resultModel = widget.resultModel;
    final emojiModel = resultModel.fid > 0
        ? ReactionEmojiCatalog.findById('${resultModel.fid}')
        : null;
    return PopScope(
      canPop: !_replying,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: BottlePickResultDialog._cardColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BottlePickSenderRow(resultModel: resultModel),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 132),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (emojiModel != null) ...[
                            Image.asset(
                              emojiModel.previewAsset,
                              width: 28,
                              height: 28,
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (resultModel.content.trim().isNotEmpty)
                            Text(
                              resultModel.content,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF333333),
                                height: 1.45,
                              ),
                            ),
                          if (_hasMedia(resultModel)) ...[
                            if (resultModel.content.trim().isNotEmpty)
                              const SizedBox(height: 10),
                            BottlePickMediaPreview(resultModel: resultModel),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _BottlePickResultButton(
                    key: const Key('bottle-pick-result-throw-back'),
                    label: '扔回海里',
                    filled: false,
                    onTap: _replying ? null : _onThrowBackTap,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BottlePickResultButton(
                    key: const Key('bottle-pick-result-reply'),
                    label: '回复',
                    filled: true,
                    loading: _replying,
                    onTap: _replying ? null : _onReplyTap,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _hasMedia(BottlePickResultModel resultModel) {
    return resultModel.subtype == ConversationMessageType.image.subtype ||
        resultModel.subtype == ConversationMessageType.voice.subtype ||
        resultModel.subtype == ConversationMessageType.video.subtype;
  }
}

/// 瓶子来源：公开瓶显示头像昵称，匿名瓶显示匿名漂流瓶。
class _BottlePickSenderRow extends StatelessWidget {
  const _BottlePickSenderRow({required this.resultModel});

  final BottlePickResultModel resultModel;

  @override
  Widget build(BuildContext context) {
    final anonymous = resultModel.anonymous;
    final name = anonymous
        ? (resultModel.peerName.trim().isEmpty
              ? '匿名漂流瓶'
              : resultModel.peerName.trim())
        : (resultModel.peerName.trim().isEmpty
              ? '漂流瓶'
              : resultModel.peerName.trim());
    final avatarUrl = anonymous
        ? null
        : ValueUtil.getQiniuUrlByFileName(
            resultModel.peerAvatar,
            thumbnail: true,
          );
    return Row(
      children: [
        ClipOval(
          child: SizedBox(
            width: 32,
            height: 32,
            child: anonymous
                ? Image.asset(
                    BottleAnonymousAvatar.assetOf(resultModel.peerGender),
                    fit: BoxFit.cover,
                  )
                : avatarUrl == null || avatarUrl.isEmpty
                ? const ColoredBox(
                    color: Color(0xFFBEE7FF),
                    child: Icon(Icons.person, size: 18, color: Colors.white),
                  )
                : CachedNetworkImage(imageUrl: avatarUrl, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
        ),
      ],
    );
  }
}

/// 结果弹框底部按钮。
class _BottlePickResultButton extends StatelessWidget {
  const _BottlePickResultButton({
    super.key,
    required this.label,
    required this.filled,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final bool filled;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: filled
            ? BottlePickResultDialog._replyColor
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(23),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(23),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: filled ? Colors.white : const Color(0xFF4D6B7C),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
