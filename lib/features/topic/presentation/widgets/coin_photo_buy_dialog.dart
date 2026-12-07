import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/feeling_lcd_text.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 未购买用户点开金币照片时的购买框，版式对齐 Android `dialog_redpacket`。
class CoinPhotoBuyDialog extends StatefulWidget {
  const CoinPhotoBuyDialog({
    super.key,
    required this.coin,
    required this.tid,
    required this.originName,
  });

  /// 这张图要的金币。数字会从 0 滚到这个值。
  final int coin;

  /// 动态 id。
  final String tid;

  /// 原图对象名，购买成功后写入本机已购名单。
  final String originName;

  @override
  State<CoinPhotoBuyDialog> createState() => _CoinPhotoBuyDialogState();
}

class _CoinPhotoBuyDialogState extends State<CoinPhotoBuyDialog> {
  bool _buying = false;

  Future<void> _buy() async {
    if (_buying) {
      return;
    }
    setState(() => _buying = true);
    try {
      final coin = await CoinPhotoPurchaseStore.buy(
        tid: widget.tid,
        originName: widget.originName,
      );
      if (!mounted) {
        return;
      }
      final container = ProviderScope.containerOf(context, listen: false);
      final account = container.read(accountProvider);
      if (account != null && account.coin != coin) {
        await container
            .read(accountProvider.notifier)
            .setAccount(account.copyWith(coin: coin));
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        AppToast.show(context, '$error');
        setState(() => _buying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.coin < 0 ? 0 : widget.coin;
    final dialogWidth = MediaQuery.sizeOf(context).width * 0.8;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width * 0.1,
      ),
      child: SizedBox(
        width: dialogWidth,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/icons/topic/red_envelope_bg.png'),
              fit: BoxFit.fill,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '给TA送点金币才可以看到照片哦',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFF6DBBC), fontSize: 18),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/topic/mission_coin.png',
                      width: 28,
                      height: 28,
                    ),
                    const SizedBox(width: 8),
                    _LcdRollNumber(value: price),
                    const SizedBox(width: 6),
                    const Text(
                      '金币',
                      style: TextStyle(color: Color(0xFFF7F17E), fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: _buying ? null : () => _buy(),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF7F17E),
                    foregroundColor: const Color(0xFFFC6F1D),
                    disabledBackgroundColor: const Color(0xFFF7F17E),
                    disabledForegroundColor: const Color(0xFFFC6F1D),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _buying ? '正在购买' : '立即赠送',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 液晶数字从 0 向上滚到目标金币。
class _LcdRollNumber extends StatefulWidget {
  const _LcdRollNumber({required this.value});

  final int value;

  @override
  State<_LcdRollNumber> createState() => _LcdRollNumberState();
}

class _LcdRollNumberState extends State<_LcdRollNumber>
    with SingleTickerProviderStateMixin {
  static const double _fontSize = 48;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.value > 0) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _slotHeight {
    final outline = _fontSize * 3.2 / 72;
    final pad = outline + 1;
    final painter = TextPainter(
      text: const TextSpan(
        text: '0',
        style: TextStyle(
          fontFamily: 'DovDigital',
          fontSize: _fontSize,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return painter.height + pad * 2;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.value;
    final slot = _slotHeight;
    final width = FeelingLcdText.widthOf('$count', _fontSize);
    return ClipRect(
      child: SizedBox(
        width: width,
        height: slot,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = Curves.easeOutCubic.transform(_controller.value);
            return Transform.translate(
              offset: Offset(0, -progress * count * slot),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var number = 0; number <= count; number++)
                    SizedBox(
                      height: slot,
                      child: Center(
                        child: FeelingLcdText(
                          label: '$number',
                          fontSize: _fontSize,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
