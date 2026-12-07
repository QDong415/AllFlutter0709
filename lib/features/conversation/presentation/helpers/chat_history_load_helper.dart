import 'dart:async';

import 'package:flutter/material.dart';

/// 协调聊天列表触顶分页：单飞查询，并在手指松开后才提交历史消息。
class ChatHistoryLoadHelper {
  ChatHistoryLoadHelper({
    required this.scrollController,
    required this.hasOlderMessages,
    required this.loadOlderMessages,
    required this.onLoadingChanged,
  });

  final ScrollController scrollController;
  final bool Function() hasOlderMessages;
  final Future<void> Function(Future<void>? beforeCommit) loadOlderMessages;
  final ValueChanged<bool> onLoadingChanged;

  static const _topThreshold = 24.0;
  static const _loadingDelay = Duration(milliseconds: 120);

  bool _isPointerDown = false;
  bool _isUserScrollSession = false;
  bool _isLoading = false;
  bool _isLoadingVisible = false;
  bool _isDisposed = false;
  Completer<void>? _releaseCompleter;
  Timer? _loadingTimer;

  /// 开始监听列表位置。
  void attach() {
    scrollController.addListener(_handleScroll);
  }

  /// 用户开始触摸消息列表。
  void onPointerDown() {
    _isPointerDown = true;
    _isUserScrollSession = true;
  }

  /// 用户松手；允许已经查完的历史页提交到列表。
  void onPointerUp() {
    _isPointerDown = false;
    _releasePendingPage();
  }

  /// 手势取消等同于松手，不能让分页任务永久等待。
  void onPointerCancel() {
    onPointerUp();
  }

  /// 惯性滚动结束时补查一次顶部，覆盖松手后才滚到顶的场景。
  void onScrollEnd() {
    if (_isUserScrollSession) {
      _tryLoadOlder();
    }
    _isUserScrollSession = false;
  }

  /// 释放滚动监听和仍在等待松手的任务。
  void dispose() {
    _isDisposed = true;
    scrollController.removeListener(_handleScroll);
    _loadingTimer?.cancel();
    _releasePendingPage();
  }

  void _handleScroll() {
    if (_isUserScrollSession) {
      _tryLoadOlder();
    }
  }

  void _tryLoadOlder() {
    if (_isLoading || !scrollController.hasClients) {
      return;
    }
    final position = scrollController.position;
    final distanceToTop = position.maxScrollExtent - position.pixels;
    if (distanceToTop > _topThreshold) {
      return;
    }
    if (!hasOlderMessages()) {
      return;
    }
    unawaited(_loadOlder());
  }

  Future<void> _loadOlder() async {
    _isLoading = true;
    final releaseCompleter = _isPointerDown ? Completer<void>() : null;
    _releaseCompleter = releaseCompleter;
    _loadingTimer = Timer(_loadingDelay, () {
      if (!_isLoading || _isDisposed) {
        return;
      }
      _isLoadingVisible = true;
      onLoadingChanged(true);
    });
    try {
      await loadOlderMessages(releaseCompleter?.future);
    } finally {
      _loadingTimer?.cancel();
      _loadingTimer = null;
      _releaseCompleter = null;
      _isLoading = false;
      if (_isLoadingVisible && !_isDisposed) {
        _isLoadingVisible = false;
        onLoadingChanged(false);
      }
    }
  }

  void _releasePendingPage() {
    final completer = _releaseCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}
