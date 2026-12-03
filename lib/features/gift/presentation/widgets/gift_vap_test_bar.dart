import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_vap_effect_helper.dart';
import 'package:flutter/material.dart';

/// 「我的」页临时一排礼物按钮，点按后下载并全屏播放。
class GiftVapTestBar extends StatelessWidget {
  const GiftVapTestBar({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '临时礼物特效',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapTestItemList),
          const SizedBox(height: 10),
          Text(
            '对得上现有礼物',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapMatchedTestItemList),
          const SizedBox(height: 10),
          Text(
            '花海瀑布明珠城堡烟花游艇',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapSceneryTestItemList),
          const SizedBox(height: 10),
          Text(
            '常见通用礼物',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCommonTestItemList),
          const SizedBox(height: 10),
          Text(
            '常见通用礼物 2',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCommonTestItemList2),
          const SizedBox(height: 10),
          Text(
            '常见通用礼物 3',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCommonTestItemList3),
          const SizedBox(height: 10),
          Text(
            '常见通用礼物 4',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCommonTestItemList4),
          const SizedBox(height: 10),
          Text(
            '么么哒糖果抱抱奶茶',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapSnackTestItemList),
        ],
      ),
    );
  }
}

/// 横向滚动的一排临时礼物按钮。
class _GiftVapTestRow extends StatelessWidget {
  const _GiftVapTestRow({required this.itemList});

  final List<GiftVapEffectItem> itemList;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in itemList)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton(
                onPressed: () => GiftVapEffectHelper.instance.play(item),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.bodyText,
                  side: BorderSide(color: palette.divider),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(item.name),
              ),
            ),
        ],
      ),
    );
  }
}
