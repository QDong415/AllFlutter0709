import 'package:all_flutter0709/features/topic/presentation/topic_list_base_state.dart';
import 'package:flutter/material.dart';

/// 我评论过的动态，对齐 Android `TopicMineActivity`。
class MineTopicListPage extends StatefulWidget {
  const MineTopicListPage({super.key});

  @override
  State<MineTopicListPage> createState() => _MineTopicListPageState();
}

class _MineTopicListPageState extends TopicListBaseState<MineTopicListPage> {
  @override
  String get pageTitle => '我评论的';

  @override
  String get emptyText => '还没有评论过动态';

  @override
  Map<String, dynamic>? customParameters() {
    return const <String, dynamic>{'onlycomment': '1'};
  }
}
