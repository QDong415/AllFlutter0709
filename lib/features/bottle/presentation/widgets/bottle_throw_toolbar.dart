import 'package:flutter/material.dart';

/// 输入区下方：右侧匿名投瓶。点整颗胶囊即可开关。
class BottleThrowToolbar extends StatelessWidget {
  const BottleThrowToolbar({
    super.key,
    required this.anonymous,
    required this.onAnonymousChanged,
  });

  final bool anonymous;
  final ValueChanged<bool> onAnonymousChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        key: const Key('bottle-throw-anonymous'),
        onTap: () => onAnonymousChanged(!anonymous),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 26,
          padding: const EdgeInsets.fromLTRB(10, 0, 4, 0),
          decoration: BoxDecoration(
            color: anonymous ? const Color(0xFF3DB8FF) : Colors.white,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '匿名投瓶',
                style: TextStyle(
                  fontSize: 12,
                  color: anonymous ? Colors.white : const Color(0xFF666666),
                ),
              ),
              const SizedBox(width: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: anonymous ? Colors.white : const Color(0xFFE6E6E6),
                  shape: BoxShape.circle,
                ),
                child: anonymous
                    ? const Icon(
                        Icons.check,
                        size: 12,
                        color: Color(0xFF3DB8FF),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
