import 'package:all_flutter0709/app/theme/app_system_ui.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/coin_photo_buy_dialog.dart';
import 'package:all_flutter0709/features/topic/presentation/widgets/reward_photo_mask.dart';
import 'package:all_flutter0709/shared/media/app_zoomable_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 金币照片大图。未购买时用和列表相同的缩略图加呼吸蒙版。
/// 付费成功后留在本页：去掉蒙版、中间转圈，原图加载完再交给画廊组件双击放大。
class RewardPhotoPreviewPage extends StatefulWidget {
  const RewardPhotoPreviewPage({
    super.key,
    required this.thumbnailImage,
    required this.originalImage,
    required this.width,
    required this.height,
    required this.coin,
    required this.tid,
    required this.originName,
  });

  /// 和列表同一张 coin_origin 360 缩略图，蒙版盖在上面。
  final ImageProvider thumbnailImage;

  /// coin_origin 的全尺寸原图。
  final ImageProvider originalImage;

  /// 原图像素宽。用来按比例放进屏幕。
  final int width;

  /// 原图像素高。用来按比例放进屏幕。
  final int height;

  /// 购买价格。
  final int coin;

  /// 动态 id。
  final String tid;

  /// 原图对象名。
  final String originName;

  @override
  State<RewardPhotoPreviewPage> createState() => _RewardPhotoPreviewPageState();
}

class _RewardPhotoPreviewPageState extends State<RewardPhotoPreviewPage> {
  _RewardPhotoPhase _phase = _RewardPhotoPhase.masked;

  Future<void> _openBuyDialog() async {
    if (_phase != _RewardPhotoPhase.masked) {
      return;
    }
    if (!context.ensureLoggedIn()) {
      return;
    }
    final bought = await showDialog<bool>(
      context: context,
      builder: (context) => CoinPhotoBuyDialog(
        coin: widget.coin,
        tid: widget.tid,
        originName: widget.originName,
      ),
    );
    if (bought != true || !mounted) {
      return;
    }
    setState(() => _phase = _RewardPhotoPhase.loading);
    try {
      await precacheImage(widget.originalImage, context);
    } catch (_) {
      // 预取失败也交给画廊组件，由它显示加载失败。
    }
    if (!mounted) {
      return;
    }
    setState(() => _phase = _RewardPhotoPhase.original);
  }

  @override
  Widget build(BuildContext context) {
    return FullscreenMediaSystemUi(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(child: _phaseBody()),
            if (_phase == _RewardPhotoPhase.masked)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  child: Center(
                    child: OutlinedButton(
                      onPressed: _openBuyDialog,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.transparent,
                        side: const BorderSide(color: Colors.white),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 8,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('金币购买', style: TextStyle(fontSize: 15)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _phaseBody() {
    return switch (_phase) {
      _RewardPhotoPhase.masked => _breathingImage(),
      _RewardPhotoPhase.loading => _loadingImage(),
      _RewardPhotoPhase.original => _boughtImage(),
    };
  }

  Widget _breathingImage() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: _fittedThumbnail(
        child: RewardPhotoMask(image: widget.thumbnailImage, peeking: true),
      ),
    );
  }

  /// 蒙版去掉后的同一张缩略图，中间是和画廊一样的转圈。
  Widget _loadingImage() {
    return Stack(
      fit: StackFit.expand,
      children: [
        _fittedThumbnail(
          child: Image(
            image: widget.thumbnailImage,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.low,
          ),
        ),
        const Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _fittedThumbnail({required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounds = Size(constraints.maxWidth, constraints.maxHeight);
        final source = widget.width > 0 && widget.height > 0
            ? Size(widget.width.toDouble(), widget.height.toDouble())
            : bounds;
        final fitted = applyBoxFit(BoxFit.contain, source, bounds).destination;
        return Center(
          child: SizedBox(width: fitted.width, height: fitted.height, child: child),
        );
      },
    );
  }

  Widget _boughtImage() {
    return AppZoomableImage(
      imageProvider: widget.originalImage,
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}

enum _RewardPhotoPhase { masked, loading, original }

/// 呼吸页蒙版用列表同一张缩略图。原图在付费成功后才开始加载。
({ImageProvider thumbnail, ImageProvider original}) coinPhotoPreviewImages({
  required String thumbnailUrl,
  required String originalUrl,
}) {
  return (
    thumbnail: CachedNetworkImageProvider(thumbnailUrl),
    original: CachedNetworkImageProvider(
      originalUrl.isNotEmpty ? originalUrl : thumbnailUrl,
    ),
  );
}
