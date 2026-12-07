import 'dart:async';

import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/app/theme/app_dimens.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_delete_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_feeling_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_gift_value_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_like_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_share_to_chat_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_audio_list_scroll_notify.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_sheet.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_item_widget.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:all_flutter0709/features/user/presentation/warning_report_page.dart';
import 'package:all_flutter0709/shared/widgets/common_app_bar.dart';
import 'package:all_flutter0709/shared/widgets/page_state_view.dart';
import 'package:all_flutter0709/shared/widgets/app_classic_header.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inview_notifier_list/inview_notifier_list.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';

/// 动态列表页通用基类：刷新 / 加载更多 / 点赞 / 分享等。
///
/// 子类可通过 [fetchTopicPage]、[buildListHeader]、[buildAppBar] 等钩子定制。
abstract class TopicListBaseState<T extends StatefulWidget> extends State<T>
    implements TopicItemActionListener {
  @protected
  final TopicRepository topicRepository = const TopicRepository();

  final List<TopicModel> _topics = <TopicModel>[];
  final Set<String> _likingTopicIds = <String>{};
  final Map<String, String> _animatedFeelingIds = <String, String>{};
  final Map<String, int> _feelingAnimationNonces = <String, int>{};

  int _nextPage = 1;
  bool _hasMore = true;
  PageState _pageState = PageState.loading;

  /// 第一页里第一条普通动态的 tid。只在加载更多时传给接口。
  String? _listAnchorTid;
  StreamSubscription<Tid>? _deletedTidSubscription;
  StreamSubscription<TopicLikeEvent>? _topicLikeSubscription;
  StreamSubscription<TopicFeelingEvent>? _topicFeelingSubscription;
  StreamSubscription<TopicGiftValueEvent>? _topicGiftValueSubscription;
  StreamSubscription<CoinPhotoPurchasedEvent>? _coinPhotoPurchaseSubscription;

  /// 从详情等页面返回后递增，驱动列表内视频重新同步播放。
  int _videoResumeNonce = 0;

  @protected
  List<TopicModel> get topics => _topics;

  @protected
  PageState get pageState => _pageState;

  @protected
  bool get hasMore => _hasMore;

  @protected
  String get pageTitle => '动态 Topic';

  @protected
  String get emptyText => '暂无动态';

  @protected
  String get errorText => '网络异常，请稍后重试';

  /// 是否使用默认 Scaffold + AppBar 布局；个人主页等可设为 false 并自行 [build]。
  @protected
  bool get useDefaultScaffold => true;

  /// 默认 AppBar；返回 null 表示不展示。
  @protected
  PreferredSizeWidget? buildAppBar() {
    return CommonAppBar(title: pageTitle);
  }

  /// 列表顶部 Header；非 null 时列表改为 CustomScrollView。
  @protected
  Widget? buildListHeader() => null;

  @protected
  Map<String, dynamic>? customParameters() {
    return null;
  }

  @override
  void initState() {
    super.initState();
    _deletedTidSubscription = TopicDeleteHelper.controller.stream.listen(
      _removeTopicByTid,
    );
    _topicLikeSubscription = TopicLikeHelper.controller.stream.listen(
      _onTopicLiked,
    );
    _topicFeelingSubscription = TopicFeelingHelper.stream.listen(
      _onTopicFeeling,
    );
    _topicGiftValueSubscription = TopicGiftValueHelper.stream.listen(
      _onTopicGiftValue,
    );
    _coinPhotoPurchaseSubscription = CoinPhotoPurchaseStore.purchasedStream
        .listen((_) {
          if (!mounted) {
            return;
          }
          setState(() {});
        });
    requestList(isRefresh: true);
  }

  @override
  void dispose() {
    _deletedTidSubscription?.cancel();
    _topicLikeSubscription?.cancel();
    _topicFeelingSubscription?.cancel();
    _topicGiftValueSubscription?.cancel();
    _coinPhotoPurchaseSubscription?.cancel();
    super.dispose();
  }

  @protected
  Future<void> requestList({
    required bool isRefresh,
    bool clearFeelingActions = false,
  }) async {
    final requestPage = isRefresh ? 1 : _nextPage;

    try {
      // 下拉刷新对齐 Android requireFirstPageDate：不带 firstid。
      final TopicPageResult result = await topicRepository.getTopicList(
        page: requestPage,
        firstId: isRefresh ? null : _listAnchorTid,
        customParameters: customParameters(),
      );

      if (!mounted) return;

      setState(() {
        if (isRefresh) {
          _topics
            ..clear()
            ..addAll(result.items);
          _nextPage = 2;
          for (final topicModel in result.items) {
            if (topicModel.sort != 0 || topicModel.tid.isEmpty) continue;
            _listAnchorTid = topicModel.tid;
            break;
          }
        } else {
          _topics.addAll(result.items);
          _nextPage++;
        }

        _hasMore = result.hasMore;
        _pageState = _topics.isEmpty ? PageState.empty : PageState.success;
      });
      if (isRefresh && clearFeelingActions) {
        TopicFeelingHelper.clearTemporaryActions();
      }
    } catch (e) {
      if (!mounted) return;

      if (_topics.isEmpty) {
        setState(() {
          _pageState = PageState.error;
        });
      }

      AppToast.show(context, e.toString());
    }
  }

  /// 下拉刷新。
  @protected
  Future<void> onRefreshList() async {
    await requestList(isRefresh: true, clearFeelingActions: true);
  }

  /// 空态或错误态点击刷新：先进入加载中，再请求第一页。
  @protected
  Future<void> refreshFromPlaceholder() async {
    if (!mounted || _pageState == PageState.loading) {
      return;
    }
    setState(() {
      _pageState = PageState.loading;
    });
    await requestList(isRefresh: true, clearFeelingActions: true);
  }

  /// 上拉加载更多。
  @protected
  Future<void> onLoadMoreList() async {
    if (!_hasMore) return;
    await requestList(isRefresh: false);
  }

  void _onTopicLiked(TopicLikeEvent event) {
    if (!mounted) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == event.tid);
    if (index == -1) {
      return;
    }
    final topicModel = _topics[index];
    if (topicModel.isLiked == event.isLiked &&
        topicModel.likeCount == event.likeCount) {
      return;
    }
    setState(() {
      _topics[index] = topicModel.copyWith(
        isLiked: event.isLiked,
        likeCount: event.likeCount,
      );
    });
  }

  void _onTopicFeeling(TopicFeelingEvent event) {
    if (!mounted) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == event.tid);
    if (index == -1) {
      return;
    }
    setState(() {
      _topics[index] = _topics[index].copyWith(
        feelingModelList: event.feelingModelList,
        feelingCount: event.feelingCount,
      );
      if (event.cancelAnimation) {
        _animatedFeelingIds.remove(event.tid);
        _feelingAnimationNonces[event.tid] = 0;
      } else if (event.animatedFeelingId != null &&
          event.animationNonce != null) {
        _animatedFeelingIds[event.tid] = event.animatedFeelingId!;
        _feelingAnimationNonces[event.tid] = event.animationNonce!;
      }
    });
  }

  void _onTopicGiftValue(TopicGiftValueEvent event) {
    if (!mounted) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == event.tid);
    if (index == -1) {
      return;
    }
    setState(() {
      final topic = _topics[index];
      _topics[index] = topic.copyWith(
        giftValue: topic.giftValue + event.addedValue,
      );
    });
  }

  void _removeTopicByTid(Tid tid) {
    if (!mounted) {
      return;
    }
    for (var i = 0; i < _topics.length; i++) {
      if (_topics[i].tid != tid) {
        continue;
      }
      setState(() {
        _topics.removeAt(i);
        if (_topics.isEmpty) {
          _pageState = PageState.empty;
        }
      });
      break;
    }
  }

  String _videoInViewId(TopicModel topicModel) => 'video-${topicModel.tid}';

  List<String> _initialVideoInViewIds() {
    for (final topicModel in _topics) {
      if (topicModel.hasVideo) {
        return <String>[_videoInViewId(topicModel)];
      }
    }
    return const <String>[];
  }

  bool _isCenterInView(
    double deltaTop,
    double deltaBottom,
    double viewPortDimension,
  ) {
    return deltaTop < (0.5 * viewPortDimension) &&
        deltaBottom > (0.5 * viewPortDimension);
  }

  /// 构建单条动态（含视频 InView 自动播）；子类自定义列表时也可复用。
  @protected
  Widget buildTopicListItem(int index) {
    final topicModel = _topics[index];
    final item = topicModel.hasVideo
        ? InViewNotifierWidget(
            id: _videoInViewId(topicModel),
            builder: (context, isInView, _) {
              return TopicItemWidget(
                topicModel: topicModel,
                listener: this,
                playVideo: isInView,
                videoResumeNonce: _videoResumeNonce,
                animatedFeelingId: _animatedFeelingIds[topicModel.tid],
                feelingAnimationNonce:
                    _feelingAnimationNonces[topicModel.tid] ?? 0,
              );
            },
          )
        : TopicItemWidget(
            topicModel: topicModel,
            listener: this,
            videoResumeNonce: _videoResumeNonce,
            animatedFeelingId: _animatedFeelingIds[topicModel.tid],
            feelingAnimationNonce: _feelingAnimationNonces[topicModel.tid] ?? 0,
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        item,
        if (index < _topics.length - 1)
          ColoredBox(
            color: context.palette.bodyBackground,
            child: const SizedBox(height: 10, width: double.infinity),
          ),
      ],
    );
  }

  /// 动态列表 sliver（含 InView）；便于嵌在自定义 [CustomScrollView] 中。
  @protected
  Widget buildTopicListSliver({EdgeInsetsGeometry? padding}) {
    final list = SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        return buildTopicListItem(index);
      }, childCount: _topics.length),
    );
    if (padding == null) return list;
    return SliverPadding(padding: padding, sliver: list);
  }

  /// 构建动态列表（可选 physics / header / 底部 padding）。
  ///
  /// 有 [buildListHeader] 时使用 [InViewNotifierCustomScrollView]，
  /// 否则使用 [InViewNotifierList]。
  /// 未传 [listPadding] 时默认带玻璃底栏留白，避免末项被挡住。
  @protected
  Widget buildTopicListView({
    ScrollPhysics? physics,
    EdgeInsetsGeometry? listPadding,
  }) {
    final effectivePadding =
        listPadding ??
        const EdgeInsets.only(bottom: AppDimens.glassTabBarContentInset);
    final header = buildListHeader();
    if (header == null) {
      return TopicAudioListScrollNotify(
        child: InViewNotifierList(
          physics: physics,
          padding: effectivePadding.resolve(TextDirection.ltr),
          initialInViewIds: _initialVideoInViewIds(),
          isInViewPortCondition: _isCenterInView,
          itemCount: _topics.length,
          builder: (context, index) => buildTopicListItem(index),
        ),
      );
    }

    return TopicAudioListScrollNotify(
      child: InViewNotifierCustomScrollView(
        physics: physics,
        initialInViewIds: _initialVideoInViewIds(),
        isInViewPortCondition: _isCenterInView,
        slivers: [
          SliverToBoxAdapter(child: header),
          buildTopicListSliver(padding: effectivePadding),
        ],
      ),
    );
  }

  /// 默认列表主体：EasyRefresh + PageStateView。
  ///
  /// [onPlaceholderRefresh] 非空时，空数据和失败态展示刷新按钮。
  @protected
  Widget buildTopicListBody({VoidCallback? onPlaceholderRefresh}) {
    return EasyRefresh(
      header: appClassicHeader(context),
      triggerAxis: Axis.vertical,
      onRefresh: onRefreshList,
      onLoad: _hasMore ? onLoadMoreList : null,
      child: PageStateView(
        state: _pageState,
        emptyText: emptyText,
        errorText: errorText,
        onRefresh: onPlaceholderRefresh,
        successWidget: buildTopicListView(),
      ),
    );
  }

  @override
  Future<void> onItemTap(TopicModel topic) async {
    await context.push('${AppRoutes.topic}/detail/${topic.tid}', extra: topic);
    if (!mounted) return;
    // 返回列表后 play 标志可能未变，但底层播放器已被详情页抢走并暂停。
    setState(() {
      _videoResumeNonce++;
    });
  }

  @override
  void onShareTap(TopicModel topic) {
    unawaited(
      const TopicShareToChatHelper().share(context: context, topicModel: topic),
    );
  }

  @override
  Future<void> onFeelingTap(TopicModel topic) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final reaction = await showTopicFeelingSheet(context);
    if (!mounted || reaction == null) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == topic.tid);
    if (index == -1) {
      return;
    }
    try {
      await TopicFeelingHelper.addReaction(_topics[index], reaction);
    } catch (error) {
      if (!mounted) return;
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> onFeelingItemTap(TopicModel topic, FeelingModel feeling) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    await Future<void>.delayed(TopicFeelingHelper.animationDelay);
    if (!mounted) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == topic.tid);
    if (index == -1) {
      return;
    }
    try {
      await TopicFeelingHelper.toggleFeeling(_topics[index], feeling);
    } catch (error) {
      if (!mounted) return;
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<void> onFeelingLongPressEnd(
    TopicModel topic,
    FeelingModel feeling,
    int comboCount,
  ) async {
    if (comboCount < 1) {
      return;
    }
    if (!context.ensureLoggedIn(redirectToLogin: false)) {
      return;
    }
    if (!mounted) {
      return;
    }
    final index = _topics.indexWhere((item) => item.tid == topic.tid);
    if (index == -1) {
      return;
    }
    unawaited(TopicFeelingHelper.addCombo(_topics[index], feeling, comboCount));
  }

  @override
  void onAvatarTap(TopicModel topic) {
    openUserDetailPage(
      context,
      userId: topic.userId,
      name: topic.userName,
      avatar: topic.avatar,
      userType: topic.userType,
    );
  }

  @override
  Future<void> onCommentTap(TopicModel topic) async {
    await context.push('${AppRoutes.topic}/detail/${topic.tid}', extra: topic);
    if (!mounted) return;
    setState(() {
      _videoResumeNonce++;
    });
  }

  @override
  void onCommentUserTap(
    TopicModel topic,
    TopicCommentModel comment,
    String userId,
    String userName,
    String? avatar,
  ) {
    openUserDetailPage(
      context,
      userId: userId,
      name: userName,
      avatar: avatar,
      userType: comment.userType,
    );
  }

  @override
  void onMentionTap(TopicModel topic, String mention) {
    unawaited(openUserDetailByName(context, name: mention));
  }

  @override
  void onHashtagTap(TopicModel topic, String hashtag) {
    AppToast.show(context, '点击了 $hashtag');
  }

  @override
  Future<void> onLinkTap(TopicModel topic, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      AppToast.show(context, '链接格式不正确');
      return;
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      AppToast.show(context, '无法打开链接');
    }
  }

  @override
  Future<void> onLikeTap(TopicModel topic) async {
    if (!context.ensureLoggedIn()) return;
    if (_likingTopicIds.contains(topic.tid)) return;

    _likingTopicIds.add(topic.tid);
    try {
      await TopicLikeHelper.toggle(
        tid: topic.tid,
        isLiked: topic.isLiked,
        likeCount: topic.likeCount,
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(context, e.toString());
    } finally {
      _likingTopicIds.remove(topic.tid);
    }
  }

  @override
  Future<void> onDeleteTap(TopicModel topic) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    try {
      await TopicDeleteHelper.delete(context, topic.tid);
    } catch (e) {
      if (!mounted) {
        return;
      }
      AppToast.show(context, e.toString());
    }
  }

  @override
  void onReportTap(TopicModel topic) {
    if (!context.ensureLoggedIn()) {
      return;
    }
    openWarningReportPage(context, toUserId: topic.userId);
  }

  @override
  Widget build(BuildContext context) {
    if (!useDefaultScaffold) {
      return buildTopicListBody();
    }

    return Scaffold(
      appBar: buildAppBar(),
      backgroundColor: context.palette.bodyBackground,
      body: buildTopicListBody(),
    );
  }
}
