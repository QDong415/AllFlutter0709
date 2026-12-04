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
          const SizedBox(height: 10),
          Text(
            '女王加冕凤冠',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCrownTestItemList),
          const SizedBox(height: 10),
          Text(
            '墨镜雨伞情书',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapDailyTestItemList),
          const SizedBox(height: 10),
          Text(
            '布丁冰淇淋西瓜',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapShortTestItemList),
          const SizedBox(height: 10),
          Text(
            '矮画面吃喝',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapShortFoodTestItemList),
          const SizedBox(height: 10),
          Text(
            '矮画面小物',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapShortDailyTestItemList),
          const SizedBox(height: 10),
          Text(
            '小狗',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapDogTestItemList),
          const SizedBox(height: 10),
          Text(
            '女鞋榜',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapShoeTestItemList),
          const SizedBox(height: 10),
          Text(
            '矮画面好玩',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapShortFunTestItemList),
          const SizedBox(height: 10),
          Text(
            '全屏好玩',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapFunFullTestItemList),
          const SizedBox(height: 10),
          Text(
            '生活吃喝再一批',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapLifeFoodTestItemList),
          const SizedBox(height: 10),
          Text(
            '生活萌宠小物',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapLifeCuteTestItemList),
          const SizedBox(height: 10),
          Text(
            '跑车',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapCarTestItemList),
          const SizedBox(height: 10),
          Text(
            '飞机',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapPlaneTestItemList),
          const SizedBox(height: 10),
          Text(
            '热气球',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapBalloonTestItemList),
          const SizedBox(height: 10),
          Text(
            '马年',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapHorseTestItemList),
          const SizedBox(height: 10),
          Text(
            '舞台',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapStageTestItemList),
          const SizedBox(height: 10),
          Text(
            '浮夸大礼',
            style: TextStyle(fontSize: 13, color: palette.secondaryText),
          ),
          const SizedBox(height: 8),
          _GiftVapTestRow(itemList: giftVapGrandTestItemList),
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
