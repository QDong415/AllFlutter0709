import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_notice_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_chat_tag.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_notice_media_preview.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_catalog.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:flutter/material.dart';

/// 聊天里居中的漂流瓶提示卡片。匿名和公开瓶共用这一套。
class BottleNoticeCell extends StatelessWidget {
  const BottleNoticeCell({super.key, required this.noticeModel});

  /// 这条提示要展示的瓶子内容和说明。
  final BottleNoticeModel noticeModel;

  static const _cardColor = Color(0xFFE7F6FF);
  static const _cardBorder = Color(0xFFB7E3F8);
  static const _titleColor = Color(0xFF2A7EAE);
  static const _contentColor = Color(0xFF24556E);
  static const bottleAsset = 'assets/bottle/bottle.png';

  static const _moodSize = 88.0;
  static const _moodOpacity = 0.22;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = palette.brightness == Brightness.dark;
    final emojiModel = noticeModel.fid > 0
        ? ReactionEmojiCatalog.findById('${noticeModel.fid}')
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: DecoratedBox(
            key: const Key('bottle-notice-cell'),
            decoration: BoxDecoration(
              color: dark ? palette.card : _cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: dark ? palette.divider : _cardBorder),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          bottleAsset,
                          width: 22,
                          height: 52,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                        const SizedBox(height: 6),
                        if (noticeModel.anonymous)
                          Text(
                            noticeModel.title,
                            style: TextStyle(
                              color: dark ? palette.titleText : _titleColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          )
                        else
                          const BottleChatTag(),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          decoration: BoxDecoration(
                            color: dark
                                ? palette.plainBackground
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              if (noticeModel.displayContent.isNotEmpty)
                                Text(
                                  noticeModel.displayContent,
                                  textAlign: TextAlign.center,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: dark
                                        ? palette.bodyText
                                        : _contentColor,
                                    fontSize: 15,
                                    height: 1.35,
                                  ),
                                ),
                              if (noticeModel.hasMedia) ...[
                                if (noticeModel.displayContent.isNotEmpty)
                                  const SizedBox(height: 10),
                                BottleNoticeMediaPreview(
                                  noticeModel: noticeModel,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          noticeModel.caption,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.secondaryText,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (emojiModel != null)
                    Positioned(
                      top: 2,
                      right: 4,
                      child: _BottleNoticeMoodOverlay(emojiModel: emojiModel),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 提示卡右上角的扔瓶表态。半透明，优先播放动图，不拦截点击。
class _BottleNoticeMoodOverlay extends StatelessWidget {
  const _BottleNoticeMoodOverlay({required this.emojiModel});

  final ReactionEmojiModel emojiModel;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: BottleNoticeCell._moodOpacity,
        child: Image.asset(
          emojiModel.previewAsset,
          key: const Key('bottle-notice-mood'),
          width: BottleNoticeCell._moodSize,
          height: BottleNoticeCell._moodSize,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
