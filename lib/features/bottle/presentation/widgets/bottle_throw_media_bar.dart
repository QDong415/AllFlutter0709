import 'package:flutter/material.dart';

/// 扔瓶附件入口：发图片/视频、按住说话。预览放在白底左下角。
class BottleThrowMediaBar extends StatelessWidget {
  const BottleThrowMediaBar({
    super.key,
    required this.isRecording,
    required this.willCancelRecording,
    required this.onPickMedia,
    required this.onVoicePointerDown,
    required this.onVoicePointerMove,
    required this.onVoicePointerUp,
    required this.onVoicePointerCancel,
  });

  final bool isRecording;
  final bool willCancelRecording;
  final VoidCallback onPickMedia;
  final ValueChanged<Offset> onVoicePointerDown;
  final ValueChanged<Offset> onVoicePointerMove;
  final VoidCallback onVoicePointerUp;
  final VoidCallback onVoicePointerCancel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _BottleThrowMediaAction(
          key: const Key('bottle-throw-album'),
          icon: Icons.photo_outlined,
          label: '发图片/视频',
          onTap: onPickMedia,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _BottleThrowVoiceHoldButton(
            isRecording: isRecording,
            willCancelRecording: willCancelRecording,
            onPointerDown: onVoicePointerDown,
            onPointerMove: onVoicePointerMove,
            onPointerUp: onVoicePointerUp,
            onPointerCancel: onVoicePointerCancel,
          ),
        ),
      ],
    );
  }
}

/// 发图片/视频入口。
class _BottleThrowMediaAction extends StatelessWidget {
  const _BottleThrowMediaAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFF3DB8FF)),
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF3DB8FF)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 按住说话。按下开始录音，上滑取消。
class _BottleThrowVoiceHoldButton extends StatefulWidget {
  const _BottleThrowVoiceHoldButton({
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
  State<_BottleThrowVoiceHoldButton> createState() =>
      _BottleThrowVoiceHoldButtonState();
}

class _BottleThrowVoiceHoldButtonState
    extends State<_BottleThrowVoiceHoldButton> {
  int? _pointer;

  @override
  Widget build(BuildContext context) {
    final title = widget.willCancelRecording
        ? '松开取消'
        : (widget.isRecording ? '松开结束' : '按住说话');
    return Listener(
      key: const Key('bottle-throw-voice'),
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
      child: Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: widget.isRecording ? const Color(0xFFD7F0FF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none,
              size: 16,
              color: widget.willCancelRecording
                  ? const Color(0xFFD93025)
                  : const Color(0xFF3DB8FF),
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: widget.willCancelRecording
                    ? const Color(0xFFD93025)
                    : const Color(0xFF3DB8FF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
