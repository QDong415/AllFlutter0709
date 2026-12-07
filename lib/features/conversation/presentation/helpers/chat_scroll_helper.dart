import 'dart:async';

import 'package:flutter/material.dart';

/// 聊天气泡列表滚动（配合 `ListView(reverse: true)`：offset 0 = 视觉底部）。
class ChatScrollHelper {
  ChatScrollHelper(this.scrollController);

  final ScrollController scrollController;

  int _lastItemCount = 0;
  int _lastTextLength = 0;

  /// 是否贴在底部附近（允许少量偏差）。
  bool get isNearBottom {
    if (!scrollController.hasClients) {
      return true;
    }
    return scrollController.position.pixels <= 48;
  }

  /// 滚到视觉底部；reverse 列表下即为 offset 0，一律 jump，避免发消息时动画抖动。
  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) {
        return;
      }
      final target = scrollController.position.minScrollExtent;
      if ((scrollController.position.pixels - target).abs() < 0.5) {
        return;
      }
      scrollController.jumpTo(target);
    });
  }

  /// 新消息到达：仅在原本贴底时跟到底，避免打断用户上翻历史。
  void scrollIfNewMessages(int itemCount) {
    if (itemCount <= _lastItemCount) {
      _lastItemCount = itemCount;
      return;
    }
    final shouldFollow = isNearBottom || _lastItemCount == 0;
    _lastItemCount = itemCount;
    if (shouldFollow) {
      scrollToBottom();
    }
  }

  /// 强制跟到底（自己发送消息时）。
  void forceScrollToBottom({required int itemCount}) {
    _lastItemCount = itemCount;
    scrollToBottom();
  }

  /// 自己发送新消息时平滑跟到底部。
  void animateToBottom({
    Duration duration = const Duration(milliseconds: 180),
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) {
        return;
      }
      final target = scrollController.position.minScrollExtent;
      if ((scrollController.position.pixels - target).abs() < 0.5) {
        return;
      }
      unawaited(
        scrollController.animateTo(
          target,
          duration: duration,
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  /// 原消息已在可视区域时不动；否则平滑滚到目标。
  ///
  /// 引用定位期间列表会临时放大缓存，因此屏幕外目标也能取得 [targetKey]。
  Future<bool> revealItem({required GlobalKey targetKey}) {
    final completer = Completer<bool>();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!scrollController.hasClients) {
        completer.complete(false);
        return;
      }
      final targetContext = targetKey.currentContext;
      if (targetContext == null) {
        completer.complete(false);
        return;
      }
      if (!_isVisible(targetContext)) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: 0.35,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
      completer.complete(true);
    });
    return completer.future;
  }

  bool _isVisible(BuildContext targetContext) {
    final targetBox = targetContext.findRenderObject() as RenderBox?;
    final scrollable = Scrollable.maybeOf(targetContext);
    final viewportBox = scrollable?.context.findRenderObject() as RenderBox?;
    if (targetBox == null ||
        viewportBox == null ||
        !targetBox.hasSize ||
        !viewportBox.hasSize) {
      return false;
    }
    final targetRect = targetBox.localToGlobal(Offset.zero) & targetBox.size;
    final viewportRect =
        viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
    return targetRect.overlaps(viewportRect);
  }

  /// 输入框字数变化；换行增高时跟底。
  void onTextChanged({required int length, required bool hasFocus}) {
    if (length == _lastTextLength) {
      return;
    }
    _lastTextLength = length;
    if (hasFocus) {
      scrollToBottom();
    }
  }
}
