import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:flutter/material.dart';

/// 金币照片的价格，以及是否公开购买人。
class TopicSubmitCoinPriceSection extends StatelessWidget {
  const TopicSubmitCoinPriceSection({
    super.key,
    required this.coin,
    required this.onTap,
    required this.showBuyer,
    required this.onShowBuyerChanged,
  });

  /// 新选的金币照片默认价格。
  static const defaultCoin = 5;

  /// 可选金币档位。
  static const choiceList = <int>[
    1,
    2,
    5,
    8,
    10,
    15,
    20,
    28,
    50,
    66,
    88,
    100,
  ];

  /// 当前价格。
  final int coin;

  /// 点击价格行。
  final VoidCallback onTap;

  /// 公开显示购买人。默认开。
  final bool showBuyer;

  /// 开关变化。
  final ValueChanged<bool> onShowBuyerChanged;

  /// 弹出档位列表。取消时返回空。
  static Future<int?> pick(BuildContext context, {required int current}) {
    final palette = context.palette;
    final titleStyle = TextStyle(fontSize: 16, color: palette.titleText);
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: palette.card,
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.7;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final choice in choiceList)
                  ListTile(
                    title: Center(
                      child: Text(
                        '$choice金币',
                        style: titleStyle.copyWith(
                          color: choice == current
                              ? AppColors.link
                              : palette.titleText,
                          fontWeight: choice == current
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    onTap: () => Navigator.pop(sheetContext, choice),
                  ),
                Divider(height: 1, color: palette.divider),
                ListTile(
                  title: Center(child: Text('取消', style: titleStyle)),
                  onTap: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ColoredBox(
      color: palette.card,
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Text(
                    '图片价格',
                    style: TextStyle(fontSize: 16, color: palette.titleText),
                  ),
                  const Spacer(),
                  Text(
                    '$coin金币',
                    style: TextStyle(fontSize: 16, color: palette.secondaryText),
                  ),
                  Icon(Icons.chevron_right, color: palette.chevron),
                ],
              ),
            ),
          ),
          Divider(height: 0.5, color: palette.divider),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 8),
            child: Row(
              children: [
                Text(
                  '公开显示购买人',
                  style: TextStyle(fontSize: 16, color: palette.titleText),
                ),
                const Spacer(),
                Switch(
                  value: showBuyer,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.link,
                  onChanged: onShowBuyerChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
