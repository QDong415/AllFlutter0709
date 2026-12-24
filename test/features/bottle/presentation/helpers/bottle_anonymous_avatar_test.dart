import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('匿名瓶会话里自己的消息用匿名头像', () {
    expect(
      BottleAnonymousAvatar.selfAvatarOf(
        anonymousBottleChat: true,
        gender: 1,
        realAvatar: 'user-real.jpg',
      ),
      BottleAnonymousAvatar.maleAsset,
    );
    expect(
      BottleAnonymousAvatar.selfAvatarOf(
        anonymousBottleChat: true,
        gender: 2,
        realAvatar: 'user-real.jpg',
      ),
      BottleAnonymousAvatar.femaleAsset,
    );
    expect(
      BottleAnonymousAvatar.selfAvatarOf(
        anonymousBottleChat: true,
        gender: 0,
        realAvatar: 'user-real.jpg',
      ),
      BottleAnonymousAvatar.femaleAsset,
    );
  });

  test('普通私聊自己的消息仍用真实头像', () {
    expect(
      BottleAnonymousAvatar.selfAvatarOf(
        anonymousBottleChat: false,
        gender: 1,
        realAvatar: 'user-real.jpg',
      ),
      'user-real.jpg',
    );
  });
}
