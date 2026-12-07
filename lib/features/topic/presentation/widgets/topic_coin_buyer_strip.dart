import 'dart:async';

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_user_avatar.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/models/coin_photo_buyer_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_coin_buyer_page.dart';
import 'package:flutter/material.dart';

/// 动态详情里的「XX 人购买」。没人买、或当前用户不该看时不占高度。
class TopicCoinBuyerStrip extends StatefulWidget {
  const TopicCoinBuyerStrip({super.key, required this.tid});

  final String tid;

  @override
  State<TopicCoinBuyerStrip> createState() => _TopicCoinBuyerStripState();
}

class _TopicCoinBuyerStripState extends State<TopicCoinBuyerStrip> {
  final TopicRepository _repository = const TopicRepository();
  CoinPhotoBuyerPreview? _preview;
  int _loadSerial = 0;
  StreamSubscription<CoinPhotoPurchasedEvent>? _purchaseSubscription;

  @override
  void initState() {
    super.initState();
    _purchaseSubscription = CoinPhotoPurchaseStore.purchasedStream.listen((
      event,
    ) {
      if (event.tid != widget.tid.trim()) {
        return;
      }
      unawaited(_load());
    });
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant TopicCoinBuyerStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tid != widget.tid) {
      _preview = null;
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final tid = widget.tid.trim();
    if (tid.isEmpty) {
      return;
    }
    final serial = ++_loadSerial;
    try {
      final preview = await _repository.fetchCoinBuyerPreview(tid: tid);
      if (!mounted || serial != _loadSerial) {
        return;
      }
      setState(() => _preview = preview);
    } catch (_) {
      if (!mounted || serial != _loadSerial) {
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    if (preview == null || !preview.visible || preview.count <= 0) {
      return const SizedBox.shrink();
    }
    final palette = context.palette;
    final buyers = preview.buyerList;
    final title = preview.onlyYou
        ? '${preview.count} 人购买（仅你可见）'
        : '${preview.count} 人购买';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openTopicCoinBuyerPage(context, tid: widget.tid),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: palette.titleText,
                    ),
                  ),
                ),
                if (buyers.isNotEmpty)
                  SizedBox(
                    height: 28,
                    width: buyers.length * 18.0 + 10,
                    child: Stack(
                      children: [
                        for (var i = 0; i < buyers.length; i++)
                          Positioned(
                            left: i * 18.0,
                            child: _BuyerAvatar(url: buyers[i].avatarUrl),
                          ),
                      ],
                    ),
                  ),
                Icon(Icons.chevron_right, size: 20, color: palette.chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuyerAvatar extends StatelessWidget {
  const _BuyerAvatar({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.palette.card, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: GiftUserAvatar(url: url, size: 28),
    );
  }
}
