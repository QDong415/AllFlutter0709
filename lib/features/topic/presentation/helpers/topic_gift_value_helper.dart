import 'dart:async';

import 'package:all_flutter0709/features/gift/data/gift_model.dart';

class TopicGiftValueEvent {
  const TopicGiftValueEvent({
    required this.tid,
    required this.addedValue,
    this.result,
  });

  final String tid;
  final int addedValue;
  final GiftSendResult? result;
}

/// 同步详情页送礼后，当前内存中其他页面的动态礼物金额。
abstract final class TopicGiftValueHelper {
  static final StreamController<TopicGiftValueEvent> _controller =
      StreamController<TopicGiftValueEvent>.broadcast(sync: true);

  static Stream<TopicGiftValueEvent> get stream => _controller.stream;

  static void add({
    required String tid,
    required int value,
    GiftSendResult? result,
  }) {
    final normalizedTid = tid.trim();
    if (normalizedTid.isEmpty || value <= 0) {
      return;
    }
    _controller.add(
      TopicGiftValueEvent(
        tid: normalizedTid,
        addedValue: value,
        result: result,
      ),
    );
  }
}
