import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_throw_helper.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_throw_media_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_throw_media_preview.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:flutter/material.dart';

/// 扔瓶白色输入区：此刻心情、正文、附件预留位和日期。高度固定，选附件后弹框不增高。
class BottleThrowEditor extends StatelessWidget {
  const BottleThrowEditor({
    super.key,
    required this.controller,
    required this.moodEmojiModel,
    required this.mediaModel,
    required this.dateLabel,
    required this.onChanged,
    required this.onPickMood,
    required this.onClearMedia,
    required this.onClose,
    this.submitting = false,
  });

  final TextEditingController controller;
  final ReactionEmojiModel? moodEmojiModel;
  final BottleThrowMediaModel? mediaModel;
  final String dateLabel;
  final ValueChanged<String> onChanged;
  final VoidCallback onPickMood;
  final VoidCallback onClearMedia;
  final VoidCallback onClose;

  /// 提交中时在白底输入区中间转圈，对照参考视频。
  final bool submitting;

  static const editorHeight = 204.0;
  static const mediaSlotHeight = 56.0;
  static const _hintColor = Color(0xFFBEBEBE);
  static const _dateColor = Color(0xFF999999);

  @override
  Widget build(BuildContext context) {
    final hasMedia = mediaModel != null;
    return Container(
      height: editorHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          if (moodEmojiModel != null)
            Positioned(
              right: 4,
              bottom: 2,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.22,
                  child: Image.asset(
                    moodEmojiModel!.previewAsset,
                    width: 112,
                    height: 112,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      key: const Key('bottle-throw-mood'),
                      onTap: submitting ? null : onPickMood,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          const Text(
                            '此刻心情',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF333333),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _BottleThrowMoodIcon(moodEmojiModel: moodEmojiModel),
                        ],
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      key: const Key('bottle-throw-close'),
                      onTap: submitting ? null : onClose,
                      child: Image.asset(
                        'assets/bottle/throw_close.png',
                        width: 18,
                        height: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TextField(
                    key: const Key('bottle-throw-input'),
                    controller: controller,
                    onChanged: onChanged,
                    enabled: !submitting,
                    maxLength: BottleThrowHelper.maxCharacterCount,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFF333333),
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      counterText: '',
                      hintText: hasMedia
                          ? '请至少写 2 个字'
                          : '或许你只想找人说说话，找个话题？\n或者先介绍下你自己',
                      hintStyle: const TextStyle(
                        fontSize: 15,
                        color: _hintColor,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: mediaSlotHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: mediaModel == null
                              ? const SizedBox.shrink()
                              : BottleThrowMediaPreview(
                                  mediaModel: mediaModel!,
                                  onClear: submitting ? () {} : onClearMedia,
                                ),
                        ),
                      ),
                      Text(
                        dateLabel,
                        style: const TextStyle(fontSize: 12, color: _dateColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (submitting)
            const Center(
              child: SizedBox(
                key: Key('bottle-throw-loading'),
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Color(0xFF7EC8F0),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 此刻心情右侧图标。未选时用空心情图，选中后显示该表态。
class _BottleThrowMoodIcon extends StatelessWidget {
  const _BottleThrowMoodIcon({required this.moodEmojiModel});

  final ReactionEmojiModel? moodEmojiModel;

  @override
  Widget build(BuildContext context) {
    final emojiModel = moodEmojiModel;
    if (emojiModel == null) {
      return Image.asset(
        'assets/bottle/throw_mood_null.png',
        width: 25,
        height: 25,
      );
    }
    return Image.asset(
      emojiModel.previewAsset,
      width: 25,
      height: 25,
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
  }
}
