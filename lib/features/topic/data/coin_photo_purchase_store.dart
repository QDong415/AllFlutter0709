import 'dart:async';

import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/data/topic_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 这台手机买过的金币照片。
///
/// 存的是 `coin_origin` 对象名。启动时整份读进内存，刷列表不再问服务器。
/// 换机、重装后记录消失，需要重新购买。退出登录也不清。
abstract final class CoinPhotoPurchaseStore {
  static const String storageKey = 'coin_photo_purchased_origin_names';

  static Set<String> _nameSet = <String>{};

  /// 用启动时已经拿到的 [SharedPreferences] 把已购名单读进内存。
  static void bootstrap(SharedPreferences preferences) {
    final nameList = preferences.getStringList(storageKey) ?? const <String>[];
    _nameSet = nameList
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet();
  }

  /// 这张原图是否已经在本机买过。
  static bool contains(String originName) {
    final name = originName.trim();
    return name.isNotEmpty && _nameSet.contains(name);
  }

  /// 购买成功后记到本机，并通知正在显示的列表换成清晰缩略图。
  static final StreamController<CoinPhotoPurchasedEvent> purchasedController =
      StreamController<CoinPhotoPurchasedEvent>.broadcast();

  /// 购买成功广播。列表换缩略图，详情刷新购买人。
  static Stream<CoinPhotoPurchasedEvent> get purchasedStream =>
      purchasedController.stream;

  /// 扣金币成功后写入本机并广播。
  static Future<int> buy({
    required String tid,
    required String originName,
  }) async {
    final coin = await const TopicRepository().buyRedPhoto(
      tid: tid,
      originName: originName,
    );
    await remember(originName);
    final name = originName.trim();
    purchasedController.add(
      CoinPhotoPurchasedEvent(tid: tid.trim(), originName: name),
    );
    return coin;
  }

  /// 购买成功后记到本机。已经有的不再写。
  static Future<void> remember(String originName) async {
    final name = originName.trim();
    if (name.isEmpty || _nameSet.contains(name)) {
      return;
    }
    _nameSet = <String>{..._nameSet, name};
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(storageKey, _nameSet.toList());
  }
}

/// 一次金币照片购买成功。
class CoinPhotoPurchasedEvent {
  const CoinPhotoPurchasedEvent({
    required this.tid,
    required this.originName,
  });

  /// 被购买的动态。
  final String tid;

  /// 原图对象名。
  final String originName;
}

/// 发帖人或本机买过，列表和画廊就显示原图。
bool coinPhotoShowsClear({
  required TopicPictureModel pictureModel,
  required String viewerUserId,
  required String authorUserId,
}) {
  if (!pictureModel.isCoinPhoto) {
    return false;
  }
  final viewer = viewerUserId.trim();
  final author = authorUserId.trim();
  if (viewer.isNotEmpty && viewer == author) {
    return true;
  }
  return CoinPhotoPurchaseStore.contains(pictureModel.coinOriginFileName);
}
