import 'dart:async';

import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_notice_model.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_voice_play_helper.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_voice_play_icon.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_picture_grid.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_video_preview_page.dart';
import 'package:all_flutter0709/shared/media/gallery_preview_item.dart';
import 'package:all_flutter0709/shared/media/open_image_gallery_preview.dart';
import 'package:all_flutter0709/shared/media/preview_save_source.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 漂流瓶提示卡片里的图片、视频封面或语音条。
class BottleNoticeMediaPreview extends StatefulWidget {
  const BottleNoticeMediaPreview({super.key, required this.noticeModel});

  /// 这条提示卡上的附件。
  final BottleNoticeModel noticeModel;

  @override
  State<BottleNoticeMediaPreview> createState() =>
      _BottleNoticeMediaPreviewState();
}

class _BottleNoticeMediaPreviewState extends State<BottleNoticeMediaPreview> {
  ChatVoicePlayHelper? _voicePlayHelper;
  var _voicePlaying = false;

  BottleNoticeModel get noticeModel => widget.noticeModel;

  ChatVoicePlayHelper get _playHelper {
    return _voicePlayHelper ??= ChatVoicePlayHelper(
      onUpdate: () {
        if (!mounted) {
          return;
        }
        setState(() {
          _voicePlaying = _voicePlayHelper?.playingMessageId != null;
        });
      },
    );
  }

  @override
  void dispose() {
    final helper = _voicePlayHelper;
    if (helper != null) {
      unawaited(helper.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (noticeModel.isVoice) {
      return GestureDetector(
        key: const Key('bottle-notice-voice'),
        onTap: _toggleVoice,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7FF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_voicePlaying)
                const ChatVoicePlayIcon(
                  isRight: false,
                  isPlaying: true,
                  color: Color(0xFF3DB8FF),
                )
              else
                const Icon(Icons.mic, size: 16, color: Color(0xFF3DB8FF)),
              const SizedBox(width: 6),
              Text(
                '${noticeModel.voiceSeconds}"',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF3DB8FF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = TopicPictureGrid.resolveSinglePictureSize(
          width: noticeModel.mediaWidth,
          height: noticeModel.mediaHeight,
          maxWidth: constraints.maxWidth,
        );
        final imageUrl = _previewUrl;
        return Align(
          alignment: Alignment.center,
          child: GestureDetector(
            key: const Key('bottle-notice-media'),
            onTap: () => _openPreview(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TopicPictureGrid.radius),
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: imageUrl == null
                    ? const ColoredBox(
                        color: Color(0xFFEAF7FF),
                        child: Icon(Icons.image, color: Color(0xFF3DB8FF)),
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                          ),
                          if (noticeModel.isVideo)
                            const Center(
                              child: Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleVoice() async {
    final audioUrl =
        ValueUtil.getVideoUrlByFileName(noticeModel.filename)?.trim() ?? '';
    if (audioUrl.isEmpty) {
      AppToast.show(context, '语音播放失败');
      return;
    }
    try {
      await _playHelper.toggle(
        messageId: 'bottle-notice-${noticeModel.msgId}',
        audioUrl: audioUrl,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      AppToast.show(context, '语音播放失败');
    }
  }

  Future<void> _openPreview(BuildContext context) async {
    if (noticeModel.isImage) {
      final imageUrl = ValueUtil.getQiniuUrlByFileName(
        noticeModel.filename,
        keepOriginal: true,
      );
      if (imageUrl == null || imageUrl.isEmpty) {
        return;
      }
      await openImageGalleryPreview(
        context,
        itemList: [
          GalleryImagePreviewItem(
            imageProvider: CachedNetworkImageProvider(imageUrl),
            saveSource: PreviewSaveFromUrl(imageUrl),
          ),
        ],
        initialIndex: 0,
      );
      return;
    }
    if (noticeModel.isVideo) {
      final videoUrl =
          ValueUtil.getVideoUrlByFileName(noticeModel.filename) ?? '';
      if (videoUrl.isEmpty) {
        return;
      }
      await TopicVideoPreviewPage.open(context: context, videoUrl: videoUrl);
    }
  }

  String? get _previewUrl {
    if (noticeModel.isImage) {
      return ValueUtil.getQiniuUrlByFileName(
        noticeModel.filename,
        keepOriginal: true,
      );
    }
    if (noticeModel.isVideo) {
      final cover = noticeModel.videoCover;
      if (cover.isEmpty) {
        return null;
      }
      return ValueUtil.getQiniuUrlByFileName(cover, keepOriginal: true);
    }
    return null;
  }
}
