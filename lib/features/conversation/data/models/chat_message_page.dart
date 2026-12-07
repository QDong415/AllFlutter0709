import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';

/// 一页按时间正序排列的本地聊天消息，以及是否仍有更早记录。
class ChatMessagePage {
  const ChatMessagePage({required this.messageList, required this.hasOlder});

  final List<ConversationMessage> messageList;
  final bool hasOlder;
}
