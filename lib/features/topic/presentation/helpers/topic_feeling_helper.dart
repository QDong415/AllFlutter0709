import 'dart:async';

import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';

class TopicFeelingEvent {
  const TopicFeelingEvent({
    required this.tid,
    required this.feelingModelList,
    required this.animatedFeelingId,
    required this.animationNonce,
  });

  final String tid;
  final List<FeelingModel> feelingModelList;
  final String animatedFeelingId;
  final int animationNonce;
}

/// 客户端表态的乐观更新入口。未来接接口时在这里请求并校准服务端结果。
abstract final class TopicFeelingHelper {
  static final StreamController<TopicFeelingEvent> _controller =
      StreamController<TopicFeelingEvent>.broadcast(sync: true);

  static Stream<TopicFeelingEvent> get stream => _controller.stream;

  static const animationDelay = Duration(milliseconds: 100);

  static int _animationNonce = 0;

  static void addReaction(TopicModel topicModel, ReactionEmojiModel reaction) {
    _emit(
      topicModel,
      FeelingModel.addReaction(topicModel.feelingModelList, reaction),
      reaction.id,
    );
  }

  static void addFeeling(TopicModel topicModel, FeelingModel feelingModel) {
    final result = List<FeelingModel>.of(topicModel.feelingModelList);
    final index = result.indexWhere((item) => item.id == feelingModel.id);
    if (index == -1) {
      return;
    }
    final old = result[index];
    result[index] = old.copyWith(count: old.count + 1);
    _emit(topicModel, List<FeelingModel>.unmodifiable(result), feelingModel.id);
  }

  static void _emit(
    TopicModel topicModel,
    List<FeelingModel> feelingModelList,
    String animatedFeelingId,
  ) {
    _controller.add(
      TopicFeelingEvent(
        tid: topicModel.tid,
        feelingModelList: feelingModelList,
        animatedFeelingId: animatedFeelingId,
        animationNonce: ++_animationNonce,
      ),
    );
  }
}
