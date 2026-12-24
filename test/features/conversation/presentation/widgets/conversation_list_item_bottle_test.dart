import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/bottle/presentation/widgets/bottle_chat_tag.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_summary.dart';
import 'package:all_flutter0709/features/conversation/presentation/widgets/conversation_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    BottleRevealStore.bootstrap(await SharedPreferences.getInstance());
  });

  testWidgets('漂流瓶会话在名字后面展示来源标签', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConversationListItem(
            summaryModel: const ConversationSummary(
              conversationId: 'bottle_9_802075',
              otherUserId: '802075',
              name: '林九',
              avatar: 'picker.jpg',
              peerGender: 1,
              latestMessage: '好的',
              latestTimeSeconds: 1798000000,
              unreadCount: 0,
              type: 1,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('林九'), findsNothing);
    expect(find.text('匿名漂流瓶'), findsOneWidget);
    expect(find.byType(BottleChatTag), findsOneWidget);
    expect(find.byKey(const Key('bottle-chat-tag')), findsOneWidget);
  });

  testWidgets('普通聊天不展示漂流瓶来源标签', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConversationListItem(
            summaryModel: const ConversationSummary(
              conversationId: '49',
              otherUserId: '49',
              name: '林九',
              avatar: '',
              latestMessage: '好的',
              latestTimeSeconds: 1798000000,
              unreadCount: 0,
              type: 1,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('林九'), findsOneWidget);
    expect(find.byType(BottleChatTag), findsNothing);
  });

  testWidgets('对方现身且资料已缓存时，匿名瓶列表显示真实昵称', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bottle_reveal_peer_bottle_9_802075': true,
      'bottle_reveal_peer_name_bottle_9_802075': '林九',
      'bottle_reveal_peer_avatar_bottle_9_802075': 'peer.jpg',
    });
    BottleRevealStore.bootstrap(await SharedPreferences.getInstance());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConversationListItem(
            summaryModel: const ConversationSummary(
              conversationId: 'bottle_9_802075',
              otherUserId: '802075',
              name: '匿名漂流瓶132945',
              avatar: '',
              peerGender: 1,
              latestMessage: '好的',
              latestTimeSeconds: 1798000000,
              unreadCount: 0,
              type: 1,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('林九'), findsOneWidget);
    expect(find.text('匿名漂流瓶132945'), findsNothing);
    expect(find.byType(BottleChatTag), findsOneWidget);
  });

  testWidgets('只有自己现身时，匿名瓶列表仍显示匿名名', (tester) async {
    await BottleRevealStore.markSelfRevealed('bottle_9_802075');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConversationListItem(
            summaryModel: const ConversationSummary(
              conversationId: 'bottle_9_802075',
              otherUserId: '802075',
              name: '匿名漂流瓶132945',
              avatar: '',
              peerGender: 1,
              latestMessage: '好的',
              latestTimeSeconds: 1798000000,
              unreadCount: 0,
              type: 1,
            ),
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('匿名漂流瓶132945'), findsOneWidget);
    expect(find.text('林九'), findsNothing);
  });
}
