import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/mappers/chat_item_mapper.dart';
import 'package:all_flutter0709/features/conversation/presentation/models/chat_item.dart';
import 'package:flutter_test/flutter_test.dart';

ConversationMessage _message({
  required String conversationId,
  required bool isSender,
  String extend = '',
  String otherPhoto = '',
}) {
  return ConversationMessage(
    msgId: 1,
    clientMessageId: 1,
    conversationId: conversationId,
    otherUserId: '49',
    otherName: '林九',
    otherPhoto: otherPhoto,
    content: '你好',
    createTimeSeconds: 100,
    status: ConversationMessageStatus.sent,
    type: 1,
    messageType: ConversationMessageType.text,
    filename: '',
    extend: extend,
    isSender: isSender,
    isRead: true,
    peerGender: 1,
  );
}

void main() {
  test('普通私聊继续用真实头像，不看现身标记', () {
    final itemList = buildChatItems(
      [_message(conversationId: '49', isSender: false, otherPhoto: 'peer.jpg')],
      myAvatar: 'me.jpg',
      peerAvatar: 'peer.jpg',
    );
    final textItem = itemList.whereType<TextMessage>().single;
    expect(textItem.avatarUrl.contains('peer.jpg'), isTrue);
  });

  test('匿名瓶未带现身标记时仍显示匿名头像', () {
    final itemList = buildChatItems(
      [
        _message(conversationId: 'bottle_9_49', isSender: true),
        _message(conversationId: 'bottle_9_49', isSender: false),
      ],
      myAvatar: 'me.jpg',
      peerAvatar: 'peer.jpg',
      myGender: 1,
    );
    final textItemList = itemList.whereType<TextMessage>().toList();
    expect(textItemList[0].avatarUrl, BottleAnonymousAvatar.maleAsset);
    expect(textItemList[1].avatarUrl, BottleAnonymousAvatar.maleAsset);
  });

  test('匿名瓶带现身标记的消息显示真实头像', () {
    final itemList = buildChatItems(
      [
        _message(
          conversationId: 'bottle_9_49',
          isSender: true,
          extend: '{"bottle_reveal":1}',
        ),
        _message(
          conversationId: 'bottle_9_49',
          isSender: false,
          extend: '{"bottle_reveal":1}',
        ),
      ],
      myAvatar: 'me.jpg',
      peerAvatar: 'peer.jpg',
      myGender: 1,
    );
    final textItemList = itemList.whereType<TextMessage>().toList();
    expect(textItemList[0].avatarUrl.contains('me.jpg'), isTrue);
    expect(textItemList[1].avatarUrl.contains('peer.jpg'), isTrue);
  });
}
