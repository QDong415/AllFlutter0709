import 'dart:math' as math;

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_picture_cache.dart';
import 'package:all_flutter0709/shared/widgets/swinging_tooltip_bubble.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 单价已经达到门槛时，点选气泡里的文案。
const String giftDirectBroadcastTooltip = '全服广播';

/// 液晶「x N」前面的普通字。x 画在液晶数字里，这里只留撑宽用的 U+3164。
const String giftBroadcastBeforeLcd = '\u3164';

/// 液晶数字后面的普通字。「即可全服广播」保持气泡原字体。
const String giftBroadcastAfterLcd = ' 即可全服广播\u3164';

/// 单价不到门槛时，返回最少件数。已达到或单价无效时返回 null。
int? giftBroadcastCount(int price) {
  final threshold = AppConfig.instance.giftBroadcastCoinThreshold;
  if (price <= 0 || price >= threshold) {
    return null;
  }
  return (threshold + price - 1) ~/ price;
}

/// 单价不到全服飘窗门槛时，返回「x N 即可全服广播」。
/// N 是让单价 × N 达到门槛的最少件数。已达到或单价无效时返回 null。
String? giftBroadcastTooltip(int price) {
  final count = giftBroadcastCount(price);
  if (count == null) {
    return null;
  }
  return '\u3164x $count 即可全服广播\u3164';
}

/// 这一下发送的金币大于门槛，且这个礼物本次打开还没提示过。
bool shouldShowGiftHomeEffectHint({
  required int spent,
  required bool alreadyShown,
}) {
  return !alreadyShown &&
      spent > AppConfig.instance.giftBroadcastCoinThreshold;
}

/// 两端是 U+3164，用来把气泡撑宽。不要改成普通空格。
const String giftHomeEffectTooltip = '\u3164返回首页看礼物特效\u3164';

/// 送礼面板里的一个礼物。切换选中时，图片做一次缩小版的表态数字弹动。
class GiftSheetTile extends StatefulWidget {
  const GiftSheetTile({
    super.key,
    required this.giftModel,
    required this.selected,
    required this.onTap,
    this.tooltipNonce = 0,
    this.tooltipLabel = '',
    this.tooltipLcd = '',
  });

  final GiftModel giftModel;
  final bool selected;
  final VoidCallback onTap;

  /// 大于 0 且变化时，在礼物图上方播放 [tooltipLabel]。
  final int tooltipNonce;

  /// 气泡文案。和 [tooltipLcd] 都空时不播。
  final String tooltipLabel;

  /// 凑件数气泡里的液晶数字。空字符串表示这句没有液晶字。
  final String tooltipLcd;

  @override
  State<GiftSheetTile> createState() => _GiftSheetTileState();
}

class _GiftSheetTileState extends State<GiftSheetTile>
    with SingleTickerProviderStateMixin {
  /// 晃动衰减完的时长。频率约为表态顶部数字的一半，避免一下闪过去。
  static const _popDuration = Duration(milliseconds: 720);

  late final AnimationController _popController;
  final LayerLink _tooltipLink = LayerLink();
  OverlayEntry? _tooltipEntry;
  int _shownTooltipNonce = 0;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(vsync: this, duration: _popDuration);
  }

  @override
  void didUpdateWidget(covariant GiftSheetTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      _popController.forward(from: 0);
    } else if (!widget.selected && oldWidget.selected) {
      _popController.stop();
      _popController.value = 0;
    }
    if (widget.tooltipNonce != oldWidget.tooltipNonce ||
        widget.tooltipLabel != oldWidget.tooltipLabel ||
        widget.tooltipLcd != oldWidget.tooltipLcd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _syncTooltip();
      });
    }
  }

  @override
  void dispose() {
    _removeTooltip();
    _popController.dispose();
    super.dispose();
  }

  void _syncTooltip() {
    final label = widget.tooltipLabel;
    final lcd = widget.tooltipLcd;
    if (widget.tooltipNonce <= 0 || (label.isEmpty && lcd.isEmpty)) {
      _removeTooltip();
      return;
    }
    if (widget.tooltipNonce == _shownTooltipNonce) {
      return;
    }
    _removeTooltip();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }
    final nonce = widget.tooltipNonce;
    _shownTooltipNonce = nonce;
    final entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          left: 0,
          top: 0,
          child: CompositedTransformFollower(
            link: _tooltipLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.bottomLeft,
            offset: const Offset(-6, -12),
            child: SwingingTooltipBubble(
              nonce: nonce,
              label: label,
              lcdLabel: lcd,
              textBeforeLcd: lcd.isEmpty ? '' : giftBroadcastBeforeLcd,
              textAfterLcd: lcd.isEmpty ? '' : giftBroadcastAfterLcd,
              swing: false,
              onCompleted: () {
                if (!mounted || widget.tooltipNonce != nonce) {
                  return;
                }
                _removeTooltip();
              },
            ),
          ),
        );
      },
    );
    _tooltipEntry = entry;
    overlay.insert(entry);
  }

  void _removeTooltip() {
    _tooltipEntry?.remove();
    _tooltipEntry = null;
    _shownTooltipNonce = 0;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final giftModel = widget.giftModel;
    final selected = widget.selected;
    return GestureDetector(
      onTap: widget.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? (palette.brightness == Brightness.dark
                    ? const Color(0x33E85D75)
                    : const Color(0xFFFFF3F5))
              : (palette.brightness == Brightness.dark
                    ? palette.pressed
                    : const Color(0xFFF7F7F7)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFFE85D75) : Colors.transparent,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              Expanded(
                child: CompositedTransformTarget(
                  link: _tooltipLink,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: _poppingPicture(palette)),
                      if (giftModel.hasEffect)
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: _GiftEffectBadge(),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                giftModel.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: palette.titleText),
              ),
              Text(
                '${giftModel.price}金币',
                style: TextStyle(
                  fontSize: 11,
                  color: palette.brightness == Brightness.dark
                      ? palette.secondaryText
                      : const Color(0xFF888888),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _poppingPicture(AppPalette palette) {
    final picture = _picture(palette);
    return AnimatedBuilder(
      animation: _popController,
      builder: (context, child) {
        if (!_popController.isAnimating) {
          return child!;
        }
        final seconds =
            _popController.value * _popDuration.inMilliseconds / 1000;
        final punch = (1 - seconds * 4.5).clamp(0.0, 1.0);
        final shake = (1 - seconds * 1.5).clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(
            math.sin(seconds * 13.5) * shake * 3.5,
            math.cos(seconds * 9.5) * shake * 2.2,
          ),
          child: Transform.rotate(
            angle: math.sin(seconds * 11) * shake * 7 * math.pi / 180,
            child: Transform.scale(scale: 1 + punch * 0.34, child: child),
          ),
        );
      },
      child: picture,
    );
  }

  Widget _picture(AppPalette palette) {
    final giftModel = widget.giftModel;
    if (giftModel.pictureUrl.isEmpty) {
      return Icon(Icons.card_giftcard, color: palette.secondaryText);
    }
    return CachedNetworkImage(
      imageUrl: giftModel.pictureUrl,
      cacheManager: GiftPictureCache.manager,
      fit: BoxFit.contain,
      errorWidget: (context, url, error) =>
          Icon(Icons.card_giftcard, color: palette.secondaryText),
    );
  }
}

/// 礼物图右下角的「动效」小标。
class _GiftEffectBadge extends StatelessWidget {
  const _GiftEffectBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC1A1A1A),
        borderRadius: BorderRadius.circular(3),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: Text(
          '动效',
          style: TextStyle(
            fontSize: 8,
            height: 1.1,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
