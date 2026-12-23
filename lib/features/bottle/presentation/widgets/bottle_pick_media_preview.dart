import 'dart:async';
import 'dart:convert';

import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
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

/// 捞瓶结果弹框里的图片、视频封面或语音条。图片和视频按动态单图规则限制最大宽高。
class BottlePickMediaPreview extends StatefulWidget {
  const BottlePickMediaPreview({super.key, required this.resultModel});

  /// 刚捞到的瓶子。
  final BottlePickResultModel resultModel;

  @override
  State<BottlePickMediaPreview> createState() => _BottlePickMediaPreviewState();
}

class _BottlePickMediaPreviewState extends State<BottlePickMediaPreview> {
  ChatVoicePlayHelper? _voicePlayHelper;
  var _voicePlaying = false;

  BottlePickResultModel get resultModel => widget.resultModel;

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
    if (resultModel.subtype == ConversationMessageType.voice.subtype) {
      return GestureDetector(
        key: const Key('bottle-pick-result-voice'),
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
                '$_voiceSeconds"',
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
          width: _mediaWidth,
          height: _mediaHeight,
          maxWidth: constraints.maxWidth,
        );
        final imageUrl = _previewUrl;
        return Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            key: const Key('bottle-pick-result-media'),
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
                          if (resultModel.subtype ==
                              ConversationMessageType.video.subtype)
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
        ValueUtil.getVideoUrlByFileName(resultModel.filename)?.trim() ?? '';
    if (audioUrl.isEmpty) {
      AppToast.show(context, '语音播放失败');
      return;
    }
    try {
      await _playHelper.toggle(
        messageId: 'bottle-${resultModel.bid}',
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
    if (resultModel.subtype == ConversationMessageType.image.subtype) {
      final imageUrl = ValueUtil.getQiniuUrlByFileName(
        resultModel.filename,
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
    if (resultModel.subtype == ConversationMessageType.video.subtype) {
      final videoUrl =
          ValueUtil.getVideoUrlByFileName(resultModel.filename) ?? '';
      if (videoUrl.isEmpty) {
        return;
      }
      await TopicVideoPreviewPage.open(context: context, videoUrl: videoUrl);
    }
  }

  String? get _previewUrl {
    if (resultModel.subtype == ConversationMessageType.image.subtype) {
      return ValueUtil.getQiniuUrlByFileName(
        resultModel.filename,
        keepOriginal: true,
      );
    }
    if (resultModel.subtype == ConversationMessageType.video.subtype) {
      final cover = _extendMap['cover']?.toString().trim() ?? '';
      if (cover.isEmpty) {
        return null;
      }
      return ValueUtil.getQiniuUrlByFileName(cover, keepOriginal: true);
    }
    return null;
  }

  int? get _mediaWidth {
    return int.tryParse('${_extendMap['width'] ?? ''}');
  }

  int? get _mediaHeight {
    return int.tryParse('${_extendMap['height'] ?? ''}');
  }

  int get _voiceSeconds {
    final duration = int.tryParse('${_extendMap['duration'] ?? ''}');
    if (duration != null && duration > 0) {
      return duration;
    }
    return 1;
  }

  Map<String, dynamic> get _extendMap {
    final raw = resultModel.extend.trim();
    if (raw.isEmpty) {
      return const <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry('$key', value));
      }
    } catch (_) {}
    return const <String, dynamic>{};
  }
}
