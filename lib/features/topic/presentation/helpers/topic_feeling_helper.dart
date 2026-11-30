import 'dart:async';

import 'package:all_flutter0709/features/topic/data/feeling_anonymous_preference.dart';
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

class _FeelingUndoBatch {
  const _FeelingUndoBatch({required this.tempId, required this.count});

  final String tempId;
  final int count;
}

/// 客户端表态的乐观更新入口。未来接接口时在这里请求并校准服务端结果。
abstract final class TopicFeelingHelper {
  static const TopicRepository _repository = TopicRepository();
  static const Uuid _uuid = Uuid();

  static final StreamController<TopicFeelingEvent> _controller =
      StreamController<TopicFeelingEvent>.broadcast(sync: true);
  static final Map<String, List<_FeelingUndoBatch>> _undoBatchesByKey =
      <String, List<_FeelingUndoBatch>>{};
  static final Map<String, Future<void>> _queues = <String, Future<void>>{};
  static final Map<String, ({List<FeelingModel> list, int total})> _latest =
      <String, ({List<FeelingModel> list, int total})>{};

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

  /// 点击已经展示的 tag：本次运行有可撤销记录时取消最近一笔，否则新增一次。
  static Future<void> toggleFeeling(
    TopicModel topicModel,
    FeelingModel feelingModel,
  ) {
    final key = _key(topicModel.tid, feelingModel.id);
    return _enqueue(key, () async {
      final current = _currentTopic(topicModel);
      final batches = _undoBatchesByKey[key];
      if (batches != null && batches.isNotEmpty) {
        await _performRemove(current, feelingModel, batches);
      } else {
        final next = List<FeelingModel>.of(current.feelingModelList);
        final index = next.indexWhere((item) => item.id == feelingModel.id);
        if (index == -1) {
          return;
        }
        final old = next[index];
        next[index] = old.copyWith(count: old.count + 1);
        await _performAdd(
          current,
          feelingModel,
          optimisticList: List<FeelingModel>.unmodifiable(next),
        );
      }
    });
  }

  /// 长按连击松手：乐观 +n，静默请求；失败保持本地数字。
  static Future<void> addCombo(
    TopicModel topicModel,
    FeelingModel feelingModel,
    int count,
  ) {
    if (count < 1) {
      return Future<void>.value();
    }
    final key = _key(topicModel.tid, feelingModel.id);
    return _enqueue(key, () {
      final current = _currentTopic(topicModel);
      final next = List<FeelingModel>.of(current.feelingModelList);
      final index = next.indexWhere((item) => item.id == feelingModel.id);
      if (index == -1) {
        return Future<void>.value();
      }
      final old = next[index];
      next[index] = old.copyWith(count: old.count + count);
      return _performAdd(
        current,
        feelingModel,
        delta: count,
        optimisticList: List<FeelingModel>.unmodifiable(next),
        silentFailure: true,
        withTapAnimation: false,
      );
    });
  }

  static Future<void> _performAdd(
    TopicModel topicModel,
    FeelingModel feelingModel, {
    required List<FeelingModel> optimisticList,
    int delta = 1,
    bool silentFailure = false,
    bool withTapAnimation = true,
  }) async {
    final key = _key(topicModel.tid, feelingModel.id);
    final beforeList = topicModel.feelingModelList;
    final beforeTotal = topicModel.feelingCount;
    final tempId = _uuid.v4();
    final batches =
        _undoBatchesByKey.putIfAbsent(key, () => <_FeelingUndoBatch>[]);
    batches.add(_FeelingUndoBatch(tempId: tempId, count: delta));
    _emit(
      topicModel.tid,
      optimisticList,
      beforeTotal + delta,
      animatedFeelingId: withTapAnimation ? feelingModel.id : null,
      animationNonce: withTapAnimation ? ++_animationNonce : null,
    );

    try {
      final anonymous = FeelingAnonymousPreference.isLoaded
          ? FeelingAnonymousPreference.valueOrDefault()
          : await FeelingAnonymousPreference.load();
      final result = await _repository.updateFeeling(
        tid: topicModel.tid,
        fid: feelingModel.id,
        action: 'add',
        tempId: tempId,
        count: delta,
        anonymous: anonymous,
      );
      _emit(
        topicModel.tid,
        _replaceCount(optimisticList, feelingModel, result.count),
        result.feelingCount,
      );
    } catch (_) {
      if (silentFailure) {
        return;
      }
      batches.removeLast();
      if (batches.isEmpty) {
        _undoBatchesByKey.remove(key);
      }
      _emit(topicModel.tid, beforeList, beforeTotal, cancelAnimation: true);
      rethrow;
    }
  }

  static Future<void> _performRemove(
    TopicModel topicModel,
    FeelingModel feelingModel,
    List<_FeelingUndoBatch> batches,
  ) async {
    final key = _key(topicModel.tid, feelingModel.id);
    final beforeList = topicModel.feelingModelList;
    final beforeTotal = topicModel.feelingCount;
    final batch = batches.removeLast();
    final delta = batch.count;
    final currentCount = _countOf(beforeList, feelingModel);
    final optimisticList = _replaceCount(
      beforeList,
      feelingModel,
      currentCount - delta,
    );
    _emit(
      topicModel.tid,
      optimisticList,
      beforeTotal > delta ? beforeTotal - delta : 0,
      cancelAnimation: true,
    );

    try {
      final result = await _repository.updateFeeling(
        tid: topicModel.tid,
        fid: feelingModel.id,
        action: 'remove',
        tempId: batch.tempId,
        count: delta,
      );
      if (batches.isEmpty) {
        _undoBatchesByKey.remove(key);
      }
      _emit(
        topicModel.tid,
        _replaceCount(optimisticList, feelingModel, result.count),
        result.feelingCount,
      );
    } catch (_) {
      batches.add(batch);
      _emit(topicModel.tid, beforeList, beforeTotal);
      rethrow;
    }
  }

  /// 同一条动态上一次表态已经发出的列表优先，避免队列里的后一次用旧快照盖掉前一次。
  static TopicModel _currentTopic(TopicModel topicModel) {
    final latest = _latest[topicModel.tid];
    if (latest == null) {
      return topicModel;
    }
    return topicModel.copyWith(
      feelingModelList: latest.list,
      feelingCount: latest.total,
    );
  }

  static int _countOf(List<FeelingModel> list, FeelingModel feeling) {
    final index = list.indexWhere((item) => item.id == feeling.id);
    if (index == -1) {
      return feeling.count;
    }
    return list[index].count;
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
    _latest[tid] = (list: feelingModelList, total: feelingCount);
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
      _undoBatchesByKey.clear();
      _latest.clear();
      return;
    }
    final prefixes = tids.map((tid) => '$tid|').toList(growable: false);
    final tidSet = tids.toSet();
    _undoBatchesByKey.removeWhere((key, _) => prefixes.any(key.startsWith));
    _latest.removeWhere((tid, _) => tidSet.contains(tid));
  }
}