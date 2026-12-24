import 'package:flutter/material.dart';

/// 匿名瓶聊天里确认自我现身。确认返回 true，取消或点遮罩返回 false。
Future<bool> showBottleRevealDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: const Color(0xB3142C48),
    builder: (dialogContext) => const BottleRevealDialog(),
  );
  return confirmed == true;
}

/// 自我现身确认框：说明现身效果，底部取消和现身。
class BottleRevealDialog extends StatelessWidget {
  const BottleRevealDialog({super.key});

  static const _cardColor = Color(0xFFE0F4FF);
  static const _titleColor = Color(0xFF24506A);
  static const _bodyColor = Color(0xFF4D6B7C);
  static const _accentColor = Color(0xFF3DB8FF);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _BottleRevealIcon(),
              const SizedBox(height: 14),
              const Text(
                '自我现身',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _titleColor,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '现身之后，你再发出的消息会显示真实头像，对方也能看到。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: _bodyColor,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _BottleRevealButton(
                      key: const Key('bottle-reveal-cancel'),
                      label: '取消',
                      filled: false,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BottleRevealButton(
                      key: const Key('bottle-reveal-confirm'),
                      label: '现身',
                      filled: true,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 弹框顶部的现身图标。
class _BottleRevealIcon extends StatelessWidget {
  const _BottleRevealIcon();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: BottleRevealDialog._accentColor.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Icon(
          Icons.visibility_rounded,
          size: 28,
          color: BottleRevealDialog._accentColor,
        ),
      ),
    );
  }
}

/// 现身确认框底部按钮。
class _BottleRevealButton extends StatelessWidget {
  const _BottleRevealButton({
    super.key,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: Material(
        color: filled ? BottleRevealDialog._accentColor : Colors.white,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: filled ? Colors.white : BottleRevealDialog._bodyColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
