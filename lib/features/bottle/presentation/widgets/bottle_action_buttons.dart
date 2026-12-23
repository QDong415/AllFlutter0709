import 'package:all_flutter0709/features/bottle/presentation/models/bottle_weather.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_sea_layer.dart';
import 'package:flutter/material.dart';

/// 漂流瓶页右侧操作按钮：捞一捞、扔个瓶子。
class BottleActionButtons extends StatelessWidget {
  const BottleActionButtons({
    super.key,
    required this.weather,
    this.pickCount = previewPickCount,
    this.throwCount = previewThrowCount,
    this.onPickTap,
    this.onThrowTap,
  });

  /// 当前天气。有对应按钮图时跟随切换。
  final BottleWeather weather;

  /// 捞一捞剩余免费次数。减到 0 时隐藏角标。
  final int pickCount;

  /// 今天还能扔几只瓶子。减到 0 时隐藏角标。
  final int throwCount;

  /// 点击「捞一捞」。为空时按钮只展示。
  final VoidCallback? onPickTap;

  /// 点击「扔个瓶子」。为空时按钮只展示。
  final VoidCallback? onThrowTap;

  /// 每天免费捞瓶上限，和服务器 BOTTLE_PICK_FREE_DAILY 一致。
  static const int previewPickCount = 3;

  /// 每天最多扔瓶上限，和服务器 BOTTLE_THROW_DAILY_LIMIT 一致。
  static const int previewThrowCount = 10;

  static const double _buttonWidth = 65;
  static const double _buttonHeight = 74;
  static const double _buttonGap = 24;
  static const double _rightInset = 12;

  /// 扔个瓶子底部与海平线之间留出的空隙，对照参考视频。
  static const double _gapAboveHorizon = 36;

  @override
  Widget build(BuildContext context) {
    final theme = BottleWeatherTheme.of(weather);
    final size = MediaQuery.sizeOf(context);
    final horizon = BottleSeaLayer.horizonOf(size);
    const stackHeight = _buttonHeight * 2 + _buttonGap;
    // 参考视频：扔个瓶子停在海面上方，捞一捞在它上面。
    final top = (horizon - stackHeight - _gapAboveHorizon).clamp(
      0.0,
      size.height,
    );
    return Positioned(
      top: top,
      right: _rightInset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _BottleActionButton(
            key: const Key('bottle-action-pick'),
            asset: theme.pickAsset,
            semanticLabel: '捞一捞',
            badgeCount: pickCount,
            onTap: onPickTap,
          ),
          const SizedBox(height: _buttonGap),
          _BottleActionButton(
            key: const Key('bottle-action-throw'),
            asset: theme.throwAsset,
            semanticLabel: '扔个瓶子',
            badgeCount: throwCount,
            onTap: onThrowTap,
          ),
        ],
      ),
    );
  }
}

/// 单个气泡按钮，文案已经画在素材图里。
class _BottleActionButton extends StatelessWidget {
  const _BottleActionButton({
    super.key,
    required this.asset,
    required this.semanticLabel,
    required this.badgeCount,
    this.onTap,
  });

  final String asset;
  final String semanticLabel;
  final int badgeCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: BottleActionButtons._buttonWidth,
          height: BottleActionButtons._buttonHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: _BottleActionBadge(count: badgeCount),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 按钮右上角剩余次数角标，颜色对照参考视频。
class _BottleActionBadge extends StatelessWidget {
  const _BottleActionBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFF4D6A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
