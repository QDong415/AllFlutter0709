import 'package:all_flutter0709/app/theme/app_dimens.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_action_count_item_view.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_comment_preview_list.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feeling_bar.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_content_text.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feed_audio_bar.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_feed_video_player.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_more_button.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/topic_picture_grid.dart';
import 'package:all_flutter0709/features/user/presentation/widgets/user_ai_tag.dart';
import 'package:all_flutter0709/features/user/presentation/widgets/vip_halo_avatar.dart';
import 'package:flutter/material.dart';

/// 动态列表项点击 / 分享 / 点赞等交互回调。
abstract class TopicItemActionListener {
  Future<void> onItemTap(TopicModel topic);

  void onShareTap(TopicModel topic);

  Future<void> onFeelingTap(TopicModel topic);

  Future<void> onFeelingItemTap(TopicModel topic, FeelingModel feeling);

  Future<void> onFeelingLongPressEnd(
    TopicModel topic,
    FeelingModel feeling,
    int comboCount,
  );

  void onAvatarTap(TopicModel topic);

  Future<void> onCommentTap(TopicModel topic);

  void onLikeTap(TopicModel topic);

  void onMentionTap(TopicModel topic, String mention);

  void onHashtagTap(TopicModel topic, String hashtag);

  void onLinkTap(TopicModel topic, String url);

  void onCommentUserTap(
    TopicModel topic,
    TopicCommentModel comment,
    String userId,
    String userName,
    String? avatar,
  );

  /// 删除自己发布的动态。
  Future<void> onDeleteTap(TopicModel topic);

  /// 举报别人发布的动态。
  void onReportTap(TopicModel topic);
}

/// 单条动态卡片（头像 / 正文 / 图片或视频 / 评论预览 / 操作栏）。
class TopicItemWidget extends StatelessWidget {
  const TopicItemWidget({
    super.key,
    required this.topicModel,
    this.listener,
    this.playVideo = false,
    this.videoResumeNonce = 0,
    this.animatedFeelingId,
    this.feelingAnimationNonce = 0,
  });

  final TopicModel topicModel;
  final TopicItemActionListener? listener;

  /// 列表可视区内时由外部置为 true，触发视频自动播放。
  final bool playVideo;

  /// 从详情返回等场景递增，迫使内嵌视频重新同步播放状态。
  final int videoResumeNonce;

  final String? animatedFeelingId;
  final int feelingAnimationNonce;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = topicModel.avatar ?? '';
    final content = topicModel.content?.trim() ?? '';
    final videoUrl = topicModel.videoUrl?.trim() ?? '';
    final hasVideo = videoUrl.isNotEmpty;
    const avatarSize = 40.0;
    final avatarTop = VipHaloAvatar.avatarOrigin(
      size: avatarSize,
      vip: topicModel.vip,
    ).dy;
    final nameGap = VipHaloAvatar.contentGap(
      size: avatarSize,
      vip: topicModel.vip,
      gap: 12,
    );

    final palette = context.palette;
    final card = Material(
      color: palette.card,
      child: InkWell(
        onTap: () => listener?.onItemTap(topicModel),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return palette.pressed;
          }
          return Colors.transparent;
        }),
        child: Column(
          children: [
            Divider(
              height: AppDimens.dividerThickness,
              thickness: AppDimens.dividerThickness,
              color: palette.divider,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => listener?.onAvatarTap(topicModel),
                    child: VipHaloAvatar(
                      size: avatarSize,
                      vip: topicModel.vip,
                      gender: topicModel.gender,
                      backgroundColor: Colors.grey.shade300,
                      imageUrl: avatarUrl,
                    ),
                  ),
                  SizedBox(width: nameGap),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: avatarTop),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  topicModel.userName,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    color: palette.nameText,
                                  ),
                                ),
                              ),
                              if (topicModel.isAi) ...[
                                const SizedBox(width: 6),
                                const UserAiTag(compact: true),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            topicModel.displayTime,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: avatarTop),
                    child: TopicMoreButton(
                      topicModel: topicModel,
                      onDeleteTap: () => listener?.onDeleteTap(topicModel),
                      onReportTap: () => listener?.onReportTap(topicModel),
                    ),
                  ),
                ],
              ),
            ),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TopicContentText(
                    text: content,
                    copyOnLongPress: true,
                    style: TextStyle(fontSize: 18, color: palette.titleText),
                    onMentionTap: (mention) =>
                        listener?.onMentionTap(topicModel, mention),
                    onHashtagTap: (hashtag) =>
                        listener?.onHashtagTap(topicModel, hashtag),
                    onLinkTap: (url) => listener?.onLinkTap(topicModel, url),
                  ),
                ),
              ),
            ],
            if (topicModel.hasAudio) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TopicFeedAudioBar(topicModel: topicModel),
              ),
            ],
            if (hasVideo) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TopicFeedVideoPlayer(
                  videoUrl: videoUrl,
                  coverPicture: topicModel.pictures.isNotEmpty
                      ? topicModel.pictures.first
                      : null,
                  play: playVideo,
                  resumeNonce: videoResumeNonce,
                ),
              ),
            ] else if (topicModel.pictures.isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TopicPictureGrid(
                    pictures: topicModel.pictures,
                    authorUserId: topicModel.userId,
                    tid: topicModel.tid,
                  ),
                ),
              ),
            ],
            if (topicModel.comments.isNotEmpty) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TopicCommentPreviewList(
                  topic: topicModel,
                  comments: topicModel.comments,
                  onTap: () => listener?.onCommentTap(topicModel),
                  onCommentUserTap:
                      (topic, comment, userId, userName, avatar) =>
                          listener?.onCommentUserTap(
                            topic,
                            comment,
                            userId,
                            userName,
                            avatar,
                          ),
                  onMentionTap: (mention) =>
                      listener?.onMentionTap(topicModel, mention),
                  onHashtagTap: (hashtag) =>
                      listener?.onHashtagTap(topicModel, hashtag),
                  onLinkTap: (url) => listener?.onLinkTap(topicModel, url),
                ),
              ),
            ],
            TopicFeelingBar(
              feelingModelList: topicModel.feelingModelList,
              animatedFeelingId: animatedFeelingId,
              animationNonce: feelingAnimationNonce,
              onFeelingTap: (feeling) {
                listener?.onFeelingItemTap(topicModel, feeling);
              },
              onFeelingLongPressEnd: (feeling, combo) {
                listener?.onFeelingLongPressEnd(topicModel, feeling, combo);
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 6),
                child: Row(
                  children: [
                    topicModel.giftValue > 0
                        ? Image.asset(
                            TopicActionCountItemView.giftActiveAsset,
                            width: 22,
                            height: 22,
                          )
                        : ColorFiltered(
                            colorFilter: ColorFilter.mode(
                              palette.ink,
                              BlendMode.srcIn,
                            ),
                            child: Image.asset(
                              TopicActionCountItemView.giftAsset,
                              width: 22,
                              height: 22,
                            ),
                          ),
                    const SizedBox(width: 4),
                    Text(
                      '${topicModel.giftValue}',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1,
                        color: palette.ink,
                      ),
                    ),
                    const Spacer(),
                    TopicActionCountItemView(
                      asset: TopicActionCountItemView.feelingAsset,
                      count: topicModel.feelingCount,
                      color: palette.ink,
                      onTap: () {
                        listener?.onFeelingTap(topicModel);
                      },
                    ),
                    TopicActionCountItemView(
                      asset: TopicActionCountItemView.commentAsset,
                      count: topicModel.commentCount,
                      color: palette.ink,
                      onTap: () => listener?.onCommentTap(topicModel),
                    ),
                    TopicActionCountItemView(
                      asset: TopicActionCountItemView.shareAsset,
                      count: topicModel.shareCount,
                      showCount: false,
                      color: palette.ink,
                      onTap: () => listener?.onShareTap(topicModel),
                    ),
                  ],
                ),
              ),
            ),
            Divider(
              height: AppDimens.dividerThickness,
              thickness: AppDimens.dividerThickness,
              color: palette.divider,
            ),
          ],
        ),
      ),
    );
    if (!topicModel.hasAudio) {
      return card;
    }
    return TopicAudioVisibility(playKey: topicModel.tid, child: card);
  }
}
