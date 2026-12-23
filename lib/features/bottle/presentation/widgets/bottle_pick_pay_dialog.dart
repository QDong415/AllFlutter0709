import 'package:flutter/material.dart';

/// 今日免费捞瓶次数用完后，确认支付金币再捞一次。
Future<bool> showBottlePickPayDialog(
  BuildContext context, {
  required int coinCost,
}) async {
  final paid = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: const Color(0xB3142C48),
    builder: (dialogContext) => BottlePickPayDialog(coinCost: coinCost),
  );
  return paid == true;
}

/// 付费捞瓶确认框。确认后由调用方带 pay=1 再请求捞瓶。
class BottlePickPayDialog extends StatelessWidget {
  const BottlePickPayDialog({super.key, required this.coinCost});

  /// 这一次要付的金币。
  final int coinCost;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFE0F4FF),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '今日免费捞瓶次数已用完',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF24506A),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '再捞一次需要支付 $coinCost 金币',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4D6B7C),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _BottlePickPayButton(
                      key: const Key('bottle-pick-pay-cancel'),
                      label: '取消',
                      filled: false,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BottlePickPayButton(
                      key: const Key('bottle-pick-pay-confirm'),
                      label: '支付 $coinCost 金币',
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

/// 付费确认框底部按钮。
class _BottlePickPayButton extends StatelessWidget {
  const _BottlePickPayButton({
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
        color: filled ? const Color(0xFF3DB8FF) : Colors.white,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: filled ? Colors.white : const Color(0xFF4D6B7C),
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
