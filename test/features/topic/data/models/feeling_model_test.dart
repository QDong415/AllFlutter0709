import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';
import 'package:all_flutter0709/features/topic/data/models/reaction_emoji_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('已有表态原位加一', () {
    const current = <FeelingModel>[
      FeelingModel(image: 'assets/emoji/reaction/66_爱心.png', count: 3),
      FeelingModel(image: 'assets/emoji/reaction/277_汪汪.png', count: 2),
    ];
    const reaction = ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/277_汪汪.png',
      motionAsset: 'assets/emoji/reaction/277_汪汪.png',
      name: '汪汪',
    );

    final result = FeelingModel.addReaction(current, reaction);

    expect(result.map((item) => item.id), <String>['66', '277']);
    expect(result.map((item) => item.count), <int>[3, 3]);
  });

  test('新表态插入第零位且保留完整列表', () {
    const current = <FeelingModel>[
      FeelingModel(image: 'assets/emoji/reaction/66_爱心.png', count: 3),
      FeelingModel(image: 'assets/emoji/reaction/277_汪汪.png', count: 2),
      FeelingModel(image: 'assets/emoji/reaction/271_吃瓜.png', count: 2),
      FeelingModel(image: 'assets/emoji/reaction/49_拥抱.gif', count: 2),
      FeelingModel(image: 'assets/emoji/reaction/319_比心.png', count: 2),
    ];
    const reaction = ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/14_微笑.png',
      motionAsset: 'assets/emoji/reaction/14_微笑.png',
      name: '微笑',
    );

    final result = FeelingModel.addReaction(current, reaction);

    expect(result, hasLength(6));
    expect(result.first.id, '14');
    expect(result.first.count, 1);
    expect(result.first.image, reaction.motionAsset);
    expect(result.last.id, '319');
  });

  test('选择隐藏在五项之后的表态时移到第零位并加一', () {
    const current = <FeelingModel>[
      FeelingModel(image: 'assets/emoji/reaction/1_撇嘴.png', count: 1),
      FeelingModel(image: 'assets/emoji/reaction/2_色.png', count: 2),
      FeelingModel(image: 'assets/emoji/reaction/3_发呆.png', count: 3),
      FeelingModel(image: 'assets/emoji/reaction/4_得意.png', count: 4),
      FeelingModel(image: 'assets/emoji/reaction/5_流泪.png', count: 5),
      FeelingModel(image: 'assets/emoji/reaction/6_害羞.gif', count: 6),
    ];
    const reaction = ReactionEmojiModel(
      asset: 'assets/emoji/reaction_still/6_害羞.png',
      motionAsset: 'assets/emoji/reaction/6_害羞.gif',
      name: '害羞',
    );

    final result = FeelingModel.addReaction(current, reaction);

    expect(result, hasLength(6));
    expect(result.first.id, '6');
    expect(result.first.count, 7);
    expect(result.map((item) => item.id).toSet(), hasLength(6));
  });
}
