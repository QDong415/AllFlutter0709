import 'dart:math' as math;

import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_gallery_preview_mapper.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/reward_photo_mask.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/reward_photo_preview_page.dart';
import 'package:all_flutter0709/shared/media/gallery_preview_item.dart';
import 'package:all_flutter0709/shared/media/live_badge.dart';
import 'package:all_flutter0709/shared/media/open_image_gallery_preview.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 动态图片九宫格。
///
/// 金币照片的列表都加载 coin_origin 缩略图。未购买再盖一层蒙版，点击进入呼吸页。
/// 发帖人或本机买过则不盖蒙版，点击进画廊看原图。filename 只留给旧版本。
class TopicPictureGrid extends StatelessWidget {
  const TopicPictureGrid({
    super.key,
    required this.pictures,
    this.authorUserId = '',
    this.tid = '',
  });

  final List<TopicPictureModel> pictures;

  /// 这条动态的发帖人。和当前登录用户相同就直接看清晰图。
  final String authorUserId;

  /// 动态 id。购买时交给服务端对上这张图的价格。
  final String tid;

  static const double _spacing = 6;
  static const double singleMaxExtent = 220;
  static const double singleMinExtent = 120;
  static const double radius = 8;

  /// 计算单张图片（或视频封面）展示尺寸，与列表单图逻辑一致。
  static Size resolveSinglePictureSize({
    required int? width,
    required int? height,
    required double maxWidth,
  }) {
    final limitedMax = math.min(maxWidth, singleMaxExtent);
    final pictureWidth = width ?? 0;
    final pictureHeight = height ?? 0;

    if (pictureWidth <= 0 || pictureHeight <= 0) {
      return Size(limitedMax, limitedMax);
    }

    if (pictureWidth >= pictureHeight) {
      final resolvedWidth = limitedMax;
      final resolvedHeight = math.max(
        singleMinExtent,
        resolvedWidth * pictureHeight / pictureWidth,
      );
      return Size(resolvedWidth, resolvedHeight);
    }

    final resolvedHeight = limitedMax;
    final resolvedWidth = math.max(
      singleMinExtent,
      resolvedHeight * pictureWidth / pictureHeight,
    );
    return Size(resolvedWidth, resolvedHeight);
  }

  @override
  Widget build(BuildContext context) {
    if (pictures.isEmpty) {
      return const SizedBox.shrink();
    }
    final viewerUserId = context.currentUserId;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (pictures.length == 1) {
          final picture = pictures.first;
          final size = resolveSinglePictureSize(
            width: picture.width,
            height: picture.height,
            maxWidth: constraints.maxWidth,
          );
          return _SinglePictureItem(
            index: 0,
            pictures: pictures,
            picture: picture,
            size: size,
            heroTag: scopedTopicPictureHeroTag(context, picture),
            showClear: coinPhotoShowsClear(
              pictureModel: picture,
              viewerUserId: viewerUserId,
              authorUserId: authorUserId,
            ),
            viewerUserId: viewerUserId,
            authorUserId: authorUserId,
            tid: tid,
          );
        }

        final tripleGridItemWidth = (constraints.maxWidth - _spacing * 2) / 3;
        final isFourGrid = pictures.length == 4;
        final itemWidth = tripleGridItemWidth;
        final gridWidth = isFourGrid
            ? itemWidth * 2 + _spacing
            : constraints.maxWidth;

        return SizedBox(
          width: gridWidth,
          child: Wrap(
            spacing: _spacing,
            runSpacing: _spacing,
            children: [
              for (var i = 0; i < pictures.length; i++)
                _GridPictureItem(
                  index: i,
                  pictures: pictures,
                  picture: pictures[i],
                  width: itemWidth,
                  heroTag: scopedTopicPictureHeroTag(context, pictures[i]),
                  showClear: coinPhotoShowsClear(
                    pictureModel: pictures[i],
                    viewerUserId: viewerUserId,
                    authorUserId: authorUserId,
                  ),
                  viewerUserId: viewerUserId,
                  authorUserId: authorUserId,
                  tid: tid,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SinglePictureItem extends StatelessWidget {
  const _SinglePictureItem({
    required this.index,
    required this.pictures,
    required this.picture,
    required this.size,
    required this.heroTag,
    required this.showClear,
    required this.viewerUserId,
    required this.authorUserId,
    required this.tid,
  });

  final int index;
  final List<TopicPictureModel> pictures;
  final TopicPictureModel picture;
  final Size size;
  final String heroTag;
  final bool showClear;
  final String viewerUserId;
  final String authorUserId;
  final String tid;

  @override
  Widget build(BuildContext context) {
    return _PictureTile(
      picture: picture,
      heroTag: heroTag,
      width: size.width,
      height: size.height,
      showClear: showClear,
      onTap: () => _onPictureTap(
        context,
        pictures: pictures,
        picture: picture,
        index: index,
        viewerUserId: viewerUserId,
        authorUserId: authorUserId,
        tid: tid,
      ),
    );
  }
}

class _GridPictureItem extends StatelessWidget {
  const _GridPictureItem({
    required this.index,
    required this.pictures,
    required this.picture,
    required this.width,
    required this.heroTag,
    required this.showClear,
    required this.viewerUserId,
    required this.authorUserId,
    required this.tid,
  });

  final int index;
  final List<TopicPictureModel> pictures;
  final TopicPictureModel picture;
  final double width;
  final String heroTag;
  final bool showClear;
  final String viewerUserId;
  final String authorUserId;
  final String tid;

  @override
  Widget build(BuildContext context) {
    return _PictureTile(
      picture: picture,
      heroTag: heroTag,
      width: width,
      height: width,
      showClear: showClear,
      onTap: () => _onPictureTap(
        context,
        pictures: pictures,
        picture: picture,
        index: index,
        viewerUserId: viewerUserId,
        authorUserId: authorUserId,
        tid: tid,
      ),
    );
  }
}

/// 未解锁金币照片上的价格提示。
class _CoinUnlockLabel extends StatelessWidget {
  const _CoinUnlockLabel({required this.coin});

  final int coin;

  @override
  Widget build(BuildContext context) {
    final price = coin < 0 ? 0 : coin;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xCC000000),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF7F17E), width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/icons/topic/mission_coin.png',
              width: 14,
              height: 14,
            ),
            const SizedBox(width: 4),
            Text(
              '$price 金币解锁',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PictureTile extends StatelessWidget {
  const _PictureTile({
    required this.picture,
    required this.heroTag,
    required this.width,
    required this.height,
    required this.showClear,
    required this.onTap,
  });

  final TopicPictureModel picture;
  final String heroTag;
  final double width;
  final double height;
  final bool showClear;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = picture.listImageUrl();
    return GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: heroTag,
        child: SizedBox(
          width: width,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(TopicPictureGrid.radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (picture.isCoinPhoto && !showClear) ...[
                  RewardPhotoMask(
                    image: CachedNetworkImageProvider(imageUrl),
                    borderRadius: BorderRadius.circular(
                      TopicPictureGrid.radius,
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _CoinUnlockLabel(coin: picture.coin),
                      ),
                    ),
                  ),
                ] else
                  CachedNetworkImage(
                    key: ValueKey<String>(imageUrl),
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, _) =>
                        _PicturePlaceholder(width: width, height: height),
                    errorWidget: (_, _, _) =>
                        _PictureError(width: width, height: height),
                  ),
                if (picture.hasLive)
                  const Positioned(left: 6, bottom: 6, child: LiveBadge()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _onPictureTap(
  BuildContext context, {
  required List<TopicPictureModel> pictures,
  required TopicPictureModel picture,
  required int index,
  required String viewerUserId,
  required String authorUserId,
  required String tid,
}) {
  final showClear = coinPhotoShowsClear(
    pictureModel: picture,
    viewerUserId: viewerUserId,
    authorUserId: authorUserId,
  );
  if (picture.isCoinPhoto && !showClear) {
    _openRewardPhotoPreview(context, picture, tid: tid);
    return;
  }
  _openPreview(
    context,
    pictures,
    index,
    viewerUserId: viewerUserId,
    authorUserId: authorUserId,
  );
}

void _openRewardPhotoPreview(
  BuildContext context,
  TopicPictureModel picture, {
  required String tid,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  final images = coinPhotoPreviewImages(
    thumbnailUrl: picture.listImageUrl(),
    originalUrl: picture.coinOriginOriginalUrl,
  );
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (context) => RewardPhotoPreviewPage(
        thumbnailImage: images.thumbnail,
        originalImage: images.original,
        width: picture.width ?? 0,
        height: picture.height ?? 0,
        coin: picture.coin,
        tid: tid,
        originName: picture.coinOriginFileName,
      ),
    ),
  );
}

void _openPreview(
  BuildContext context,
  List<TopicPictureModel> pictures,
  int initialIndex, {
  required String viewerUserId,
  required String authorUserId,
}) {
  // 打开大图前清掉输入焦点，避免关闭预览时系统把焦点还给评论框并弹出键盘。
  FocusManager.instance.primaryFocus?.unfocus();
  final itemList = <GalleryPreviewItem>[
    for (final pictureModel in pictures)
      ...topicPictureModelListToGalleryPreviewItemList(
        [
          coinPhotoShowsClear(
                pictureModel: pictureModel,
                viewerUserId: viewerUserId,
                authorUserId: authorUserId,
              )
              ? pictureModel.toClearPictureModel()
              : pictureModel,
        ],
        heroTagFor: (_) => scopedTopicPictureHeroTag(context, pictureModel),
      ),
  ];

  openImageGalleryPreview(
    context,
    itemList: itemList,
    initialIndex: initialIndex,
  ).whenComplete(() {
    // pop 后 Flutter 可能恢复先前焦点，下一帧再清一次。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  });
}

class _PicturePlaceholder extends StatelessWidget {
  const _PicturePlaceholder({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF0F0F0),
      alignment: Alignment.center,
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

class _PictureError extends StatelessWidget {
  const _PictureError({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF0F0F0),
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
    );
  }
}
