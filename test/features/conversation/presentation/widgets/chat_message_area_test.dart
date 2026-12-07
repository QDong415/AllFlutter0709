import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/chat_message_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('分页加入的更早接收消息不会被当成实时新消息隐藏', (tester) async {
    final controller = ScrollController();
    final initialMessageList = List<ConversationMessage>.generate(
      30,
      (index) => _message(
        localId: index + 1,
        msgId: index + 1,
        createTimeSeconds: 1000 + index * 60,
      ),
    );
    final messagesListenable =
        ValueNotifier<AsyncValue<List<ConversationMessage>>>(
          AsyncValue.data(initialMessageList),
        );
    var itemCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: ChatMessageArea(
          messagesListenable: messagesListenable,
          myAvatar: '',
          peerAvatar: '',
          scrollController: controller,
          onRefresh: () async {},
          onRetry: () {},
          onTap: () {},
          onItemsChanged: (value) => itemCount = value,
          onMessageTap: (_, _) {},
          onMessageLongPress: (_) {},
          onAvatarTap: (_) {},
        ),
      ),
    );
    expect(itemCount, 31);
    controller.jumpTo(300);
    await tester.pump();

    final historicalMessage = _message(
      localId: 31,
      msgId: 31,
      createTimeSeconds: 940,
    );
    messagesListenable.value = AsyncValue.data([
      historicalMessage,
      ...initialMessageList,
    ]);
    await tester.pump();

    expect(itemCount, 32);

    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    messagesListenable.dispose();
  });
}

ConversationMessage _message({
  required int localId,
  required int msgId,
  required int createTimeSeconds,
}) {
  return ConversationMessage(
    localId: localId,
    msgId: msgId,
    clientMessageId: 0,
    conversationId: 'peer',
    otherUserId: 'peer',
    otherName: '对方',
    otherPhoto: '',
    content: '消息$msgId',
    createTimeSeconds: createTimeSeconds,
    status: ConversationMessageStatus.sent,
    type: 1,
    messageType: ConversationMessageType.text,
    filename: '',
    extend: '',
    isSender: false,
    isRead: true,
  );
}
