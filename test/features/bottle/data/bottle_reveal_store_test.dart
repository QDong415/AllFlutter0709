import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    BottleRevealStore.bootstrap(await SharedPreferences.getInstance());
  });

  test('普通私聊不记现身，也不读现身状态', () async {
    await BottleRevealStore.markSelfRevealed('49');
    expect(BottleRevealStore.selfRevealed('49'), isFalse);
    expect(BottleRevealStore.peerRevealed('49'), isFalse);
  });

  test('自己现身只记当前匿名瓶会话', () async {
    await BottleRevealStore.markSelfRevealed('bottle_9_49');
    expect(BottleRevealStore.selfRevealed('bottle_9_49'), isTrue);
    expect(BottleRevealStore.peerRevealed('bottle_9_49'), isFalse);
  });

  test('对方消息带现身标记后记为对方已现身', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bottle_reveal_peer_name_bottle_9_49': '林九',
      'bottle_reveal_peer_avatar_bottle_9_49': 'peer.jpg',
    });
    BottleRevealStore.bootstrap(await SharedPreferences.getInstance());
    await BottleRevealStore.ingestIncoming([
      ConversationMessage(
        msgId: 1,
        clientMessageId: 1,
        conversationId: 'bottle_9_49',
        otherUserId: '49',
        otherName: '匿名漂流瓶',
        otherPhoto: '',
        content: '你好',
        createTimeSeconds: 1,
        status: ConversationMessageStatus.sent,
        type: 1,
        messageType: ConversationMessageType.text,
        filename: '',
        extend: '{"bottle_reveal":1}',
        isSender: false,
        isRead: false,
      ),
    ]);
    expect(BottleRevealStore.peerRevealed('bottle_9_49'), isTrue);
  });
}
