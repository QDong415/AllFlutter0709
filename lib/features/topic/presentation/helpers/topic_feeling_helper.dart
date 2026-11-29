import 'dart:async';

import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:uuid/uuid.dart';

class TopicFeelingEvent {
  const TopicFeelingEvent({
    required this.tid,
    required this.feelingModelList,
    required this.feelingCount,
    this.animatedFeelingId,
    this.animationNonce,
    this.cancelAnimation = false,
  });

  final String tid;
  final List<FeelingModel> feelingModelList;
  final int feelingCount;
  final String? animatedFeelingId;
  final int? animationNonce;
  final bool cancelAnimation;
}

/// 客户端表态的乐观更新入口。未来接接口时在这里请求并校准服务端结果。
abstract final class TopicFeelingHelper {
  static const TopicRepository _repository = TopicRepository();
  static const Uuid _uuid = Uuid();

  static final StreamController<TopicFeelingEvent> _controller =
      StreamController<TopicFeelingEvent>.broadcast(sync: true);
  static final Map<String, List<String>> _tempIdsByKey =
      <String, List<String>>{};
  static final Map<String, Future<void>> _queues = <String, Future<void>>{};

  static Stream<TopicFeelingEvent> get stream => _controller.stream;

  static const animationDelay = Duration(milliseconds: 100);

  static int _animationNonce = 0;

  static Future<void> addReaction(
    TopicModel topicModel,
    ReactionEmojiModel reaction,
  ) {
    final key = _key(topicModel.tid, reaction.id);
    return _enqueue(
      key,
      () => _performAdd(
        topicModel,
        FeelingModel.fromReaction(reaction),
        optimisticList: FeelingModel.addReaction(
          topicModel.feelingModelList,
          reaction,
        ),
      ),
    );
  }

  /// 点击已经展示的 tag：本次运行有可撤销记录时取消最近一次，否则新增一次。
  static Future<void> toggleFeeling(
    TopicModel topicModel,
    FeelingModel feelingModel,
  ) {
    final key = _key(topicModel.tid, feelingModel.id);
    return _enqueue(key, () async {
      final tempIds = _tempIdsByKey[key];
      if (tempIds != null && tempIds.isNotEmpty) {
        await _performRemove(topicModel, feelingModel, tempIds);
      } else {
        final next = List<FeelingModel>.of(topicModel.feelingModelList);
        final index = next.indexWhere((item) => item.id == feelingModel.id);
        if (index == -1) {
          return;
        }
        final old = next[index];
        next[index] = old.copyWith(count: old.count + 1);
        await _performAdd(
          topicModel,
          feelingModel,
          optimisticList: List<FeelingModel>.unmodifiable(next),
        );
      }
    });
  }

  static Future<void> _performAdd(
    TopicModel topicModel,
    FeelingModel feelingModel, {
    required List<FeelingModel> optimisticList,
  }) async {
    final key = _key(topicModel.tid, feelingModel.id);
    final beforeList = topicModel.feelingModelList;
    final beforeTotal = topicModel.feelingCount;
    final tempId = _uuid.v4();
    final tempIds = _tempIdsByKey.putIfAbsent(key, () => <String>[]);
    tempIds.add(tempId);
    _emit(
      topicModel.tid,
      optimisticList,
      beforeTotal + 1,
      animatedFeelingId: feelingModel.id,
      animationNonce: ++_animationNonce,
    );

    try {
      final result = await _repository.updateFeeling(
        tid: topicModel.tid,
        fid: feelingModel.id,
        action: 'add',
        tempId: tempId,
      );
      _emit(
        topicModel.tid,
        _replaceCount(optimisticList, feelingModel, result.count),
        result.feelingCount,
      );
    } catch (_) {
      tempIds.remove(tempId);
      if (tempIds.isEmpty) {
        _tempIdsByKey.remove(key);
      }
      _emit(topicModel.tid, beforeList, beforeTotal, cancelAnimation: true);
      rethrow;
    }
  }

  static Future<void> _performRemove(
    TopicModel topicModel,
    FeelingModel feelingModel,
    List<String> tempIds,
  ) async {
    final key = _key(topicModel.tid, feelingModel.id);
    final beforeList = topicModel.feelingModelList;
    final beforeTotal = topicModel.feelingCount;
    final tempId = tempIds.removeLast();
    final optimisticList = _replaceCount(
      beforeList,
      feelingModel,
      feelingModel.count - 1,
    );
    _emit(
      topicModel.tid,
      optimisticList,
      beforeTotal > 0 ? beforeTotal - 1 : 0,
      cancelAnimation: true,
    );

    try {
      final result = await _repository.updateFeeling(
        tid: topicModel.tid,
        fid: feelingModel.id,
        action: 'remove',
        tempId: tempId,
      );
      if (tempIds.isEmpty) {
        _tempIdsByKey.remove(key);
      }
      _emit(
        topicModel.tid,
        _replaceCount(optimisticList, feelingModel, result.count),
        result.feelingCount,
      );
    } catch (_) {
      tempIds.add(tempId);
      _emit(topicModel.tid, beforeList, beforeTotal);
      rethrow;
    }
  }

  static List<FeelingModel> _replaceCount(
    List<FeelingModel> current,
    FeelingModel fallback,
    int count,
  ) {
    final result = List<FeelingModel>.of(current);
    final index = result.indexWhere((item) => item.id == fallback.id);
    if (count <= 0) {
      if (index >= 0) {
        result.removeAt(index);
      }
    } else if (index >= 0) {
      result[index] = result[index].copyWith(count: count);
    } else {
      result.insert(0, fallback.copyWith(count: count));
    }
    return List<FeelingModel>.unmodifiable(result);
  }

  static void _emit(
    String tid,
    List<FeelingModel> feelingModelList,
    int feelingCount, {
    String? animatedFeelingId,
    int? animationNonce,
    bool cancelAnimation = false,
  }) {
    _controller.add(
      TopicFeelingEvent(
        tid: tid,
        feelingModelList: feelingModelList,
        feelingCount: feelingCount,
        animatedFeelingId: animatedFeelingId,
        animationNonce: animationNonce,
        cancelAnimation: cancelAnimation,
      ),
    );
  }

  static String _key(String tid, String fid) => '$tid|$fid';

  static Future<T> _enqueue<T>(String key, Future<T> Function() operation) {
    final completer = Completer<T>();
    final previous = _queues[key] ?? Future<void>.value();
    late final Future<void> current;
    current = previous
        .catchError((_) {})
        .then((_) async {
          try {
            completer.complete(await operation());
          } catch (error, stackTrace) {
            completer.completeError(error, stackTrace);
          }
        })
        .whenComplete(() {
          if (identical(_queues[key], current)) {
            _queues.remove(key);
          }
        });
    _queues[key] = current;
    return completer.future;
  }

  /// 刷新后清空仅存在于当前内存会话里的撤销凭证。
  static void clearTemporaryActions({Iterable<String>? tids}) {
    if (tids == null) {
      _tempIdsByKey.clear();
      return;
    }
    final prefixes = tids.map((tid) => '$tid|').toList(growable: false);
    _tempIdsByKey.removeWhere((key, _) => prefixes.any(key.startsWith));
  }
}
