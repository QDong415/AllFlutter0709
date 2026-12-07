import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('金币图片从 pictures JSON 读出价格和原图对象名', () {
    final pictureModel = TopicPictureModel.fromJson(<String, Object>{
      'filename': 'blur.jpg',
      'width': 1080,
      'height': 1440,
      'coin': 8,
      'coin_origin': 'origin.jpg',
    });

    expect(pictureModel.isCoinPhoto, isTrue);
    expect(pictureModel.coin, 8);
    expect(pictureModel.coinOriginFileName, 'origin.jpg');
    expect(pictureModel.thumbnailUrl, contains('blur.jpg'));
    expect(pictureModel.coinOriginThumbnailUrl, contains('origin.jpg'));
    expect(pictureModel.coinOriginThumbnailUrl, isNot(contains('blur.jpg')));
    expect(pictureModel.originalUrl, isNot(contains('?')));
  });

  test('coin 写成字符串时也能读出', () {
    final pictureModel = TopicPictureModel.fromJson(<String, Object>{
      'filename': 'blur.jpg',
      'coin': '12',
      'coin_origin': 'origin.jpg',
    });

    expect(pictureModel.coin, 12);
    expect(pictureModel.isCoinPhoto, isTrue);
  });

  test('没有 coin_origin 的图片仍是普通图', () {
    final pictureModel = TopicPictureModel.fromJson(<String, Object>{
      'filename': 'plain.jpg',
      'width': 100,
      'height': 80,
    });

    expect(pictureModel.isCoinPhoto, isFalse);
    expect(pictureModel.coin, 0);
    expect(pictureModel.coinOriginThumbnailUrl, isEmpty);
  });

  test('金币照片列表都加载原图缩略图，filename 不参与', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      CoinPhotoPurchaseStore.storageKey: <String>['bought.jpg'],
    });
    CoinPhotoPurchaseStore.bootstrap(await SharedPreferences.getInstance());

    final pictureModel = TopicPictureModel.fromJson(<String, Object>{
      'filename': 'blur.jpg',
      'coin': 5,
      'coin_origin': 'origin.jpg',
    });
    final boughtModel = TopicPictureModel.fromJson(<String, Object>{
      'filename': 'blur.jpg',
      'coin': 5,
      'coin_origin': 'bought.jpg',
    });

    expect(
      coinPhotoShowsClear(
        pictureModel: pictureModel,
        viewerUserId: '8',
        authorUserId: '8',
      ),
      isTrue,
    );
    expect(
      pictureModel.listImageUrl(),
      contains('origin.jpg'),
    );
    expect(pictureModel.toClearPictureModel().originalUrl, contains('origin.jpg'));
    expect(pictureModel.toClearPictureModel().originalUrl, isNot(contains('?')));
    expect(pictureModel.toClearPictureModel().isCoinPhoto, isFalse);

    expect(
      coinPhotoShowsClear(
        pictureModel: boughtModel,
        viewerUserId: '',
        authorUserId: '8',
      ),
      isTrue,
    );

    expect(
      coinPhotoShowsClear(
        pictureModel: pictureModel,
        viewerUserId: '3',
        authorUserId: '8',
      ),
      isFalse,
    );
    expect(pictureModel.listImageUrl(), contains('origin.jpg'));
    expect(
      pictureModel.listImageUrl(),
      isNot(contains('blur.jpg')),
    );
    expect(pictureModel.thumbnailUrl, contains('blur.jpg'));
  });
}
