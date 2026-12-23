/// 匿名漂流瓶本地头像。男用蓝底，女和未知用粉底。
class BottleAnonymousAvatar {
  BottleAnonymousAvatar._();

  static const maleAsset = 'assets/bottle/anon_avatar_male.png';
  static const femaleAsset = 'assets/bottle/anon_avatar_female.png';

  /// 按对方性别取本地头像路径。
  static String assetOf(int gender) {
    return gender == 1 ? maleAsset : femaleAsset;
  }

  /// 是否为本地匿名头像资源。
  static bool isAssetPath(String avatar) {
    final value = avatar.trim();
    return value.startsWith('assets/bottle/anon_avatar_');
  }

  /// 匿名瓶会话里自己发出的消息头像。扔瓶人用匿名图，捞瓶人仍用真实头像。
  static String selfAvatarOf({
    required bool anonymousThrowerView,
    required int gender,
    required String realAvatar,
  }) {
    if (anonymousThrowerView) {
      return assetOf(gender);
    }
    return realAvatar;
  }
}
