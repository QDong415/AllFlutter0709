import 'package:all_flutter0709/features/bottle/presentation/models/bottle_throw_media_model.dart';
import 'package:flutter/material.dart';

/// 白底左下角的附件预览：图片、视频封面或语音时长。
class BottleThrowMediaPreview extends StatelessWidget {
  const BottleThrowMediaPreview({
    super.key,
    required this.mediaModel,
    required this.onClear,
  });

  final BottleThrowMediaModel mediaModel;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: mediaModel.isVoice ? 88 : 52,
            height: 52,
            child: _previewBody(),
          ),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: GestureDetector(
            key: const Key('bottle-throw-media-clear'),
            onTap: onClear,
            child: Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: Color(0xCC333333),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 11, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _previewBody() {
    if (mediaModel.isVoice) {
      return ColoredBox(
        color: const Color(0xFFEAF7FF),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.mic, size: 16, color: Color(0xFF3DB8FF)),
            const SizedBox(width: 4),
            Text(
              '${mediaModel.durationSeconds}"',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF3DB8FF),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }
    if (mediaModel.isImage && mediaModel.file != null) {
      return Image.file(mediaModel.file!, fit: BoxFit.cover);
    }
    final previewBytes = mediaModel.previewBytes;
    if (previewBytes != null && previewBytes.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(previewBytes, fit: BoxFit.cover),
          const Center(
            child: Icon(Icons.play_circle_fill, color: Colors.white, size: 20),
          ),
        ],
      );
    }
    return const ColoredBox(
      color: Color(0xFFEAF7FF),
      child: Icon(Icons.videocam, color: Color(0xFF3DB8FF)),
    );
  }
}
