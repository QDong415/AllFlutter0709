import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('普通私聊 pull 仍按对方 userid 分组', () {
    final message = ConversationMessage.fromApiJson({
      'msgid': 1,
      'type': 1,
      'subtype': 1,
      'other_userid': 49,
      'targetid': 8,
      'other_name': '木光',
      'content': '你好',
      'create_time': 1,
    });
    expect(message.conversationId, '49');
    expect(message.anonymousView, isFalse);
  });

  test('带 bottle_chat 的消息进入独立漂流瓶会话', () {
    final message = ConversationMessage.fromApiJson({
      'msgid': 2,
      'type': 1,
      'subtype': 1,
      'other_userid': 419923,
      'targetid': 8,
      'other_name': '匿名漂流瓶090705',
      'other_photo': '',
      'bottle_chat': 'bottle_9_419923',
      'anonymous_view': 1,
      'other_gender': 1,
      'content': '夜里的海风',
      'create_time': 1,
    });
    expect(message.conversationId, 'bottle_9_419923');
    expect(message.otherUserId, '419923');
    expect(message.anonymousView, isTrue);
    expect(message.peerGender, 1);
    expect(message.otherName, '匿名漂流瓶090705');
  });

  test('漂流瓶提示卡片按 subtype 8 识别', () {
    final message = ConversationMessage.fromApiJson({
      'msgid': 3,
      'type': 1,
      'subtype': 8,
      'other_userid': 49,
      'targetid': 8,
      'content': '有人捞起了你的瓶子',
      'extend': '{"kind":"anonymous","bottle_content":"夜里的海风"}',
      'create_time': 1,
    });
    expect(message.isBottleNotice, isTrue);
    expect(message.isTips, isFalse);
    expect(message.previewText, '有人捞起了你的瓶子');
  });

  test('普通 tips 即使提到漂流瓶也不按提示卡片识别', () {
    final message = ConversationMessage.fromApiJson({
      'msgid': 4,
      'type': 1,
      'subtype': 5,
      'other_userid': 49,
      'targetid': 8,
      'content': '有人捞起了你的匿名漂流瓶',
      'create_time': 1,
    });
    expect(message.isBottleNotice, isFalse);
    expect(message.isTips, isTrue);
  });
}
