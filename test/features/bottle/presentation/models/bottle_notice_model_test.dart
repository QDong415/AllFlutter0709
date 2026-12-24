import 'package:all_flutter0709/features/bottle/presentation/models/bottle_notice_model.dart';
import 'package:all_flutter0709/features/conversation/data/models/conversation_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('匿名漂流瓶提示从 extend 读出瓶子正文', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '有人捞起了你的瓶子',
        extend: '{"kind":"anonymous","bottle_content":"夜里的海风"}',
      ),
    );
    expect(noticeModel.anonymous, isTrue);
    expect(noticeModel.title, '匿名漂流瓶');
    expect(noticeModel.displayContent, '夜里的海风');
    expect(noticeModel.caption, '有人捞起了你的瓶子\n双方都看不到对方的头像昵称');
  });

  test('公开漂流瓶提示从 extend 读出双方昵称', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '「林九」打开了「木光」发的瓶子',
        extend:
            '{"kind":"public","bottle_content":"海边走走","picker_name":"林九","thrower_name":"木光"}',
      ),
    );
    expect(noticeModel.anonymous, isFalse);
    expect(noticeModel.title, '漂流瓶');
    expect(noticeModel.displayContent, '海边走走');
    expect(noticeModel.caption, '「林九」打开了「木光」发的瓶子');
  });

  test('匿名捞瓶人看到自己捞起瓶子的说明', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '你捞起了一只匿名漂流瓶',
        extend: '{"kind":"anonymous","bottle_content":"夜里的海风"}',
        anonymousView: true,
      ),
    );
    expect(noticeModel.pickerView, isTrue);
    expect(noticeModel.caption, '你捞起了一只匿名漂流瓶');
  });

  test('附件瓶提示从 extend 读出类型和文件名', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '「林九」打开了「木光」发的瓶子',
        extend:
            '{"kind":"public","bottle_content":"海边拍了一段视频","bottle_subtype":7,"filename":"clip.mp4","media":{"cover":"cover.jpg","width":592,"height":1280,"duration":6},"picker_name":"林九","thrower_name":"木光"}',
        filename: 'clip.mp4',
      ),
    );
    expect(noticeModel.isVideo, isTrue);
    expect(noticeModel.hasMedia, isTrue);
    expect(noticeModel.displayContent, '海边拍了一段视频');
    expect(noticeModel.videoCover, 'cover.jpg');
    expect(noticeModel.mediaWidth, 592);
    expect(noticeModel.mediaHeight, 1280);
  });

  test('提示卡从 extend 读出扔瓶人表态', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '「林九」打开了「木光」发的瓶子',
        extend:
            '{"kind":"public","bottle_content":"海边走走","fid":66,"picker_name":"林九","thrower_name":"木光"}',
      ),
    );
    expect(noticeModel.fid, 66);
  });

  test('旧提示卡没有 fid 时当作未选表态', () {
    final noticeModel = BottleNoticeModel.fromMessage(
      _noticeMessage(
        content: '有人捞起了你的瓶子',
        extend: '{"kind":"anonymous","bottle_content":"夜里的海风"}',
      ),
    );
    expect(noticeModel.fid, 0);
  });
}

ConversationMessage _noticeMessage({
  required String content,
  required String extend,
  String filename = '',
  bool anonymousView = false,
}) {
  return ConversationMessage(
    msgId: 1,
    clientMessageId: 0,
    conversationId: '2',
    otherUserId: '2',
    otherName: '对方',
    otherPhoto: '',
    content: content,
    createTimeSeconds: 1,
    status: ConversationMessageStatus.sent,
    type: 1,
    messageType: ConversationMessageType.bottle,
    filename: filename,
    extend: extend,
    isSender: false,
    isRead: false,
    anonymousView: anonymousView,
  );
}
