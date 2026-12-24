import 'package:all_flutter0709/features/conversation/data/models/chat_quote.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('坏掉的 extend 不当成引用', () {
    expect(ChatQuote.tryParseExtend(''), isNull);
    expect(ChatQuote.tryParseExtend('1'), isNull);
    expect(ChatQuote.tryParseExtend('{'), isNull);
    expect(ChatQuote.tryParseExtend('{"width":100}'), isNull);
    expect(ChatQuote.tryParseExtend('{"quote":{"msgid":0}}'), isNull);
  });

  test('写入引用时保留原来的键', () {
    const quote = ChatQuote(
      msgId: 9,
      senderUserId: '7',
      subtype: 1,
      name: '阿青',
      preview: '在吗',
      revoked: false,
    );
    final extend = quote.mergeIntoExtend('{"tts":1,"speech_text":"在吗"}');
    final parsed = ChatQuote.tryParseExtend(extend);

    expect(parsed?.msgId, 9);
    expect(parsed?.senderUserId, '7');
    expect(parsed?.preview, '在吗');
    expect(extend.contains('"tts"'), isTrue);
  });

  test('撤回只改匹配的 msgid 和发送方', () {
    const quote = ChatQuote(
      msgId: 9,
      senderUserId: '7',
      subtype: 2,
      name: '阿青',
      preview: '[图片]',
      revoked: false,
    );
    final extend = quote.mergeIntoExtend('');

    expect(
      ChatQuote.revokeInExtend(extend, msgId: 8, senderUserId: '7'),
      isNull,
    );
    expect(
      ChatQuote.revokeInExtend(extend, msgId: 9, senderUserId: '8'),
      isNull,
    );

    final revoked = ChatQuote.revokeInExtend(
      extend,
      msgId: 9,
      senderUserId: '7',
    );
    final parsed = ChatQuote.tryParseExtend(revoked!);
    expect(parsed?.revoked, isTrue);
    expect(parsed?.preview, ChatQuote.revokedLabel);
    expect(
      ChatQuote.revokeInExtend(revoked, msgId: 9, senderUserId: '7'),
      isNull,
    );
  });

  test('摘要按字符截断，不把表情码截成半个', () {
    final emoji = '[微笑]' * 20;
    final clipped = ChatQuote.clipPreview(emoji);
    expect(clipped.endsWith(']'), isTrue);
    expect(RegExp(r'\[[^\]]*$').hasMatch(clipped), isFalse);

    final cutInside = ChatQuote.clipPreview('你好$emoji');
    expect(cutInside.startsWith('你好'), isTrue);
    expect(cutInside.endsWith(']'), isTrue);
    expect(RegExp(r'\[[^\]]*$').hasMatch(cutInside), isFalse);
  });

  test('引用自己的消息时用自己的昵称', () {
    final quote = ChatQuote.fromMessage(
      message: _message(isSender: true, otherName: '对方'),
      myUserId: '1',
      myName: '我自己',
    );
    expect(quote?.name, '我自己');
    expect(quote?.senderUserId, '1');
  });

  test('匿名瓶引用时用传入的匿名名', () {
    final selfQuote = ChatQuote.fromMessage(
      message: _message(isSender: true, otherName: '林九'),
      myUserId: '1',
      myName: '我自己',
      anonymousSelfName: '我',
      anonymousPeerName: '匿名漂流瓶',
    );
    final peerQuote = ChatQuote.fromMessage(
      message: _message(isSender: false, otherName: '林九'),
      myUserId: '1',
      myName: '我自己',
      anonymousSelfName: '我',
      anonymousPeerName: '匿名漂流瓶',
    );
    expect(selfQuote?.name, '我');
    expect(peerQuote?.name, '匿名漂流瓶');
  });

  test('发送中的消息不能引用', () {
    final quote = ChatQuote.fromMessage(
      message: _message(
        isSender: false,
        otherName: '对方',
        status: ConversationMessageStatus.sending,
      ),
      myUserId: '1',
      myName: '我',
    );
    expect(quote, isNull);
  });

  test('按 msgid 和发送方找原消息，跳过撤回', () {
    const quote = ChatQuote(
      msgId: 9,
      senderUserId: '2',
      subtype: 1,
      name: '对方',
      preview: '原文',
      revoked: false,
    );
    final found = ChatQuote.findTarget(
      quote: quote,
      myUserId: '1',
      messageList: [
        _message(msgId: 9, isSender: true, otherName: '别人', otherUserId: '8'),
        _message(
          msgId: 9,
          isSender: false,
          otherName: '对方',
          otherUserId: '2',
          type: ConversationMessageType.recall,
        ),
        _message(msgId: 9, isSender: false, otherName: '对方', otherUserId: '2'),
      ],
    );
    expect(found?.otherUserId, '2');
    expect(found?.isRecall, isFalse);
  });
}

ConversationMessage _message({
  int msgId = 9,
  bool isSender = false,
  String otherName = '对方',
  String otherUserId = '2',
  ConversationMessageStatus status = ConversationMessageStatus.sent,
  ConversationMessageType type = ConversationMessageType.text,
}) {
  return ConversationMessage(
    msgId: msgId,
    clientMessageId: 1,
    conversationId: '2',
    otherUserId: otherUserId,
    otherName: otherName,
    otherPhoto: '',
    content: '原文',
    createTimeSeconds: 1,
    status: status,
    type: 1,
    messageType: type,
    filename: '',
    extend: '',
    isSender: isSender,
    isRead: true,
  );
}
