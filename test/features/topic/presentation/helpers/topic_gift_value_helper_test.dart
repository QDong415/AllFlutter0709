import 'package:all_flutter0709/features/topic/presentation/helpers/topic_gift_value_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('广播动态礼物金币增量', () async {
    final eventFuture = TopicGiftValueHelper.stream.first;

    TopicGiftValueHelper.add(tid: '100', value: 66);

    final event = await eventFuture;
    expect(event.tid, '100');
    expect(event.addedValue, 66);
  });
}
