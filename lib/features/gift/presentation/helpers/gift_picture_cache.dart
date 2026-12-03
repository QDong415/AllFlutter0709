import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// 礼物图专用磁盘缓存，和头像、动态图分开。
///
/// 数量上限和未使用过期时间都放宽，礼物图不会被其他图片挤掉。
class GiftPictureCache {
  GiftPictureCache._();

  /// 礼物图加载时传给 CachedNetworkImage 的 cacheManager。
  static final CacheManager manager = CacheManager(
    Config(
      'giftPictureCache',
      stalePeriod: Duration(days: 3650),
      maxNrOfCacheObjects: 2000,
    ),
  );
}
