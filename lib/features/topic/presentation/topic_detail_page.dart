import 'dart:async';

import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/gift/presentation/gift_send_animation.dart';
import 'package:all_flutter0709/features/gift/presentation/gift_sheet.dart';
import 'package:all_flutter0709/features/gift/presentation/topic_received_gift_strip.dart';
import 'package:all_flutter0709/features/common/widget/round_icon_label_chip.dart';
import 'package:all_flutter0709/features/comment/data/comment_repository.dart';
import 'package:all_flutter0709/features/comment/presentation/widgets/comment_section.dart';
import 'package:all_flutter0709/features/gift/presentation/controllers/gift_send_coordinator.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:all_flutter0709/features/topic/presentation/controllers/topic_audio_play_controller.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_delete_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_feeling_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_gift_value_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_share_to_chat_helper.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_action_count_item_view.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_coin_buyer_strip.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_content_text.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feed_audio_bar.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feed_video_player.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_bar.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_sheet.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_more_button.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_picture_grid.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:all_flutter0709/features/user/presentation/warning_report_page.dart';
import 'package:all_flutter0709/features/user/presentation/widgets/user_ai_tag.dart';
import 'package:all_flutter0709/features/user/presentation/widgets/vip_halo_avatar.dart';
import 'package:all_flutter0709/shared/widgets/common_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';

class TopicDetailPage extends ConsumerStatefulWidget {
  const TopicDetailPage({super.key, this.tid, this.topicModel})
    : assert(tid != null || topicModel != null, 'tid 和 topicModel 不能同时为空');

  final String? tid;
  final TopicModel? topicModel;

  @override
  ConsumerState<TopicDetailPage> createState() => _TopicDetailPageState();
}

class _TopicDetailPageState extends ConsumerState<TopicDetailPage> {
  final TopicRepository _topicRepository = const TopicRepository();

  TopicModel? _topicModel;
  bool _isLoading = true;
  String? _errorText;
  final GlobalKey<TopicReceivedGiftStripState> _giftStripKey =
      GlobalKey<TopicReceivedGiftStripState>();
  StreamSubscription<Tid>? _deletedTidSubscription;
  StreamSubscription<TopicFeelingEvent>? _topicFeelingSubscription;
  StreamSubscription<TopicGiftValueEvent>? _topicGiftValueSubscription;
  StreamSubscription<GiftSendEvent>? _giftSendSubscription;
  StreamSubscription<CoinPhotoPurchasedEvent>? _coinPhotoPurchaseSubscription;
  String? _animatedFeelingId;
  int _feelingAnimationNonce = 0;

  String get _resolvedTid =>
      (widget.topicModel?.tid ?? widget.tid ?? '').trim();

  @override
  void initState() {
    super.initState();
    _deletedTidSubscription = TopicDeleteHelper.controller.stream.listen(
      _onTopicDeleted,
    );
    _topicFeelingSubscription = TopicFeelingHelper.stream.listen(
      _onTopicFeeling,
    );
    _topicGiftValueSubscription = TopicGiftValueHelper.stream.listen(
      _onTopicGiftValue,
    );
    _giftSendSubscription = ref
        .read(giftSendCoordinatorProvider)
        .events
        .listen(_onGiftSendEvent);
    _coinPhotoPurchaseSubscription = CoinPhotoPurchaseStore.purchasedStream
        .listen((_) {
          if (!mounted) {
            return;
          }
          setState(() {});
        });
    _topicModel = widget.topicModel;
    if (_topicModel == null) {
      _isLoading = true;
      _errorText = null;
      unawaited(_fetchDetail(showLoading: false)); //加不加unawaited都一样，只是个标识
    } else {
      _isLoading = false;
    }
  }

  @override
  void deactivate() {
    ref.read(topicAudioPlayControllerProvider).stopCurrentPlayback();
    super.deactivate();
  }

  @override
  void dispose() {
    _deletedTidSubscription?.cancel();
    _topicFeelingSubscription?.cancel();
    _topicGiftValueSubscription?.cancel();
    _giftSendSubscription?.cancel();
    _coinPhotoPurchaseSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchDetail({required bool showLoading}) async {
    if (_resolvedTid.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = '缺少动态id';
      });
      return;
    }

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorText = null;
      });
    }

    try {
      final topic = await _topicRepository.getTopicDetail(tid: _resolvedTid);
      if (!mounted) return;
      setState(() {
        _topicModel = topic;
        _isLoading = false;
        _errorText = null;
      });
      TopicFeelingHelper.clearTemporaryActions(tids: <String>[topic.tid]);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorText = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _sendGift(TopicModel topicModel) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final toUserId = topicModel.userId.trim();
    final feedId = topicModel.tid.trim();
    if (toUserId.isEmpty || feedId.isEmpty) {
      AppToast.show(context, '暂时不能给这条动态送礼');
      return;
    }
    final selfId = ref.read(accountProvider)?.userId;
    if (selfId != null && selfId == toUserId) {
      AppToast.show(context, '不能给自己送礼');
      return;
    }
    await showGiftSheet(
      context,
      toUserId: toUserId,
      type: 1,
      feedId: feedId,
      onCombo: (giftModel, count) {
        if (!mounted) {
          return;
        }
        unawaited(
          playGiftSendAnimation(
            context,
            pictureUrl: giftModel.pictureUrl,
            count: count,
          ),
        );
      },
    );
  }

  void _shareTopic() {
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    unawaited(
      const TopicShareToChatHelper().share(
        context: context,
        topicModel: topicModel,
      ),
    );
  }

  Future<void> _selectFeeling() async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final reaction = await showTopicFeelingSheet(context);
    if (!mounted || reaction == null) {
      return;
    }
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    try {
      await TopicFeelingHelper.addReaction(topicModel, reaction);
    } catch (error) {
      if (!mounted) return;
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _tapFeelingItem(FeelingModel feelingModel) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    await Future<void>.delayed(TopicFeelingHelper.animationDelay);
    if (!mounted) {
      return;
    }
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    try {
      await TopicFeelingHelper.toggleFeeling(topicModel, feelingModel);
    } catch (error) {
      if (!mounted) return;
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _feelingLongPressEnd(
    FeelingModel feelingModel,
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
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    unawaited(
      TopicFeelingHelper.addCombo(topicModel, feelingModel, comboCount),
    );
  }

  Future<void> _deleteTopic() async {
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }

    try {
      await TopicDeleteHelper.delete(context, topicModel.tid);
    } catch (error) {
      if (!mounted) {
        return;
      }
      AppToast.show(context, error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _onTopicDeleted(Tid tid) {
    if (!mounted) {
      return;
    }
    final currentTid = (_topicModel?.tid ?? _resolvedTid).trim();
    if (currentTid.isEmpty || currentTid != tid) {
      return;
    }
    context.pop();
  }

  void _onTopicFeeling(TopicFeelingEvent event) {
    if (!mounted || _topicModel?.tid != event.tid) {
      return;
    }
    setState(() {
      _topicModel = _topicModel!.copyWith(
        feelingModelList: event.feelingModelList,
        feelingCount: event.feelingCount,
      );
      if (event.cancelAnimation) {
        _animatedFeelingId = null;
        _feelingAnimationNonce = 0;
      } else if (event.animatedFeelingId != null &&
          event.animationNonce != null) {
        _animatedFeelingId = event.animatedFeelingId;
        _feelingAnimationNonce = event.animationNonce!;
      }
    });
  }

  void _onTopicGiftValue(TopicGiftValueEvent event) {
    if (!mounted || _topicModel?.tid != event.tid) {
      return;
    }
    final result = event.result;
    if (result != null) {
      _giftStripKey.currentState?.onGiftSent(result);
    }
    setState(() {
      final topic = _topicModel!;
      _topicModel = topic.copyWith(
        giftValue: topic.giftValue + event.addedValue,
      );
    });
  }

  void _onGiftSendEvent(GiftSendEvent event) {
    if (!mounted ||
        event.isSuccess ||
        event.command.type != 1 ||
        event.command.feedId != _resolvedTid) {
      return;
    }
    AppToast.show(
      context,
      event.error.toString().replaceFirst('Exception: ', ''),
    );
  }

  void _reportTopic() {
    final topicModel = _topicModel;
    if (topicModel == null) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    openWarningReportPage(context, toUserId: topicModel.userId);
  }

  @override
  Widget build(BuildContext context) {
    final topicModel = _topicModel;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: const CommonAppBar(title: '动态详情'),
      backgroundColor: context.palette.bodyBackground,
      body: _buildBody(topicModel),
    );
  }

  Widget _buildBody(TopicModel? topicModel) {
    if (topicModel == null && _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (topicModel == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_outlined,
                size: 52,
                color: context.palette.secondaryText,
              ),
              const SizedBox(height: 12),
              Text(
                _errorText ?? '动态详情加载失败',
                style: TextStyle(
                  fontSize: 14,
                  color: context.palette.secondaryText,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  unawaited(_fetchDetail(showLoading: true));
                },
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    } else {
      //已经有 topicModel了
      return CommentSection(
        targetId: topicModel.tid,
        targetType: CommentTargetType.topic,
        initialCommentCount: topicModel.commentCount,
        authorUserId: topicModel.userId,
        onCommentCountChanged: (count) {
          if (!mounted) return;
          setState(() {
            _topicModel = _topicModel?.copyWith(commentCount: count);
          });
        },
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopicDetailHeader(
              topic: topicModel,
              onGiftTap: () {
                unawaited(_sendGift(topicModel));
              },
              onShareTap: _shareTopic,
              onFeelingTap: _selectFeeling,
              onFeelingItemTap: _tapFeelingItem,
              onFeelingLongPressEnd: _feelingLongPressEnd,
              animatedFeelingId: _animatedFeelingId,
              feelingAnimationNonce: _feelingAnimationNonce,
              onDeleteTap: _deleteTopic,
              onReportTap: _reportTopic,
              onRefreshTap: _errorText == null
                  ? null
                  : () {
                      unawaited(_fetchDetail(showLoading: false));
                    },
            ),
            TopicReceivedGiftStrip(key: _giftStripKey, feedId: topicModel.tid),
            TopicCoinBuyerStrip(tid: topicModel.tid),
          ],
        ),
      );
    }
  }
}

class _TopicDetailHeader extends StatelessWidget {
  const _TopicDetailHeader({
    required this.topic,
    required this.onGiftTap,
    required this.onShareTap,
    required this.onFeelingTap,
    required this.onFeelingItemTap,
    required this.onFeelingLongPressEnd,
    required this.animatedFeelingId,
    required this.feelingAnimationNonce,
    this.onDeleteTap,
    this.onReportTap,
    this.onRefreshTap,
  });

  final TopicModel topic;
  final VoidCallback onGiftTap;
  final VoidCallback onShareTap;
  final VoidCallback onFeelingTap;
  final ValueChanged<FeelingModel> onFeelingItemTap;
  final void Function(FeelingModel feeling, int comboCount)
      onFeelingLongPressEnd;
  final String? animatedFeelingId;
  final int feelingAnimationNonce;
  final VoidCallback? onDeleteTap;
  final VoidCallback? onReportTap;
  final VoidCallback? onRefreshTap;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = topic.avatar ?? '';
    final content = topic.content?.trim() ?? '';
    final videoUrl = topic.videoUrl?.trim() ?? '';
    const avatarSize = 44.0;
    final avatarTop = VipHaloAvatar.avatarOrigin(
      size: avatarSize,
      vip: topic.vip,
    ).dy;

    final palette = context.palette;
    final card = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  openUserDetailPage(
                    context,
                    userId: topic.userId,
                    name: topic.userName,
                    avatar: topic.avatar,
                    userType: topic.userType,
                  );
                },
                child: VipHaloAvatar(
                  size: avatarSize,
                  vip: topic.vip,
                  gender: topic.gender,
                  imageUrl: avatarUrl,
                ),
              ),
              SizedBox(
                width: VipHaloAvatar.contentGap(
                  size: avatarSize,
                  vip: topic.vip,
                  gap: 12,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: avatarTop),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () {
                          openUserDetailPage(
                            context,
                            userId: topic.userId,
                            name: topic.userName,
                            avatar: topic.avatar,
                            userType: topic.userType,
                          );
                        },
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                topic.userName,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: palette.nameText,
                                ),
                              ),
                            ),
                            if (topic.isAi) ...[
                              const SizedBox(width: 6),
                              const UserAiTag(compact: true),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        topic.displayTime,
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onRefreshTap != null)
                Padding(
                  padding: EdgeInsets.only(top: avatarTop),
                  child: IconButton(
                    onPressed: onRefreshTap,
                    icon: const Icon(Icons.refresh_rounded),
                    color: palette.secondaryText,
                    tooltip: '刷新详情',
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(top: avatarTop),
                child: TopicMoreButton(
                  topicModel: topic,
                  onDeleteTap: onDeleteTap,
                  onReportTap: onReportTap,
                ),
              ),
            ],
          ),
          if (content.isNotEmpty) ...[
            const SizedBox(height: 14),
            TopicContentText(
              text: content,
              copyOnLongPress: true,
              style: TextStyle(
                fontSize: 17,
                height: 1.6,
                color: palette.titleText,
              ),
              highlightStyle: const TextStyle(
                fontSize: 17,
                height: 1.6,
                color: Color(0xFF2F7CF6),
                fontWeight: FontWeight.w500,
              ),
              onMentionTap: (mention) =>
                  openUserDetailByName(context, name: mention),
            ),
          ],
          if (topic.hasAudio) ...[
            const SizedBox(height: 12),
            TopicFeedAudioBar(topicModel: topic),
          ],
          if (videoUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            TopicFeedVideoPlayer(
              videoUrl: videoUrl,
              coverPicture: topic.pictures.isNotEmpty
                  ? topic.pictures.first
                  : null,
              play: true,
            ),
          ] else if (topic.pictures.isNotEmpty) ...[
            const SizedBox(height: 12),
            TopicPictureGrid(
              pictures: topic.pictures,
              authorUserId: topic.userId,
              tid: topic.tid,
            ),
          ],
          TopicFeelingBar(
            feelingModelList: topic.feelingModelList,
            animatedFeelingId: animatedFeelingId,
            animationNonce: feelingAnimationNonce,
            padding: const EdgeInsets.only(top: 10),
            onFeelingTap: onFeelingItemTap,
            onFeelingLongPressEnd: onFeelingLongPressEnd,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: onGiftTap,
                child: const RoundIconLabelChip(
                  icon: Icons.card_giftcard,
                  label: '送礼',
                ),
              ),
              const Spacer(),
              // 按钮自带 10 的点击留白。右移后，图标和数字仍对齐卡片 16 的内容边距。
              Transform.translate(
                offset: const Offset(10, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TopicActionCountItemView(
                      asset: TopicActionCountItemView.feelingAsset,
                      count: topic.feelingCount,
                      color: palette.ink,
                      onTap: onFeelingTap,
                    ),
                    TopicActionCountItemView(
                      asset: TopicActionCountItemView.shareAsset,
                      count: topic.shareCount,
                      showCount: false,
                      color: palette.ink,
                      onTap: onShareTap,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (!topic.hasAudio) {
      return card;
    }
    return TopicAudioVisibility(playKey: topic.tid, child: card);
  }
}
