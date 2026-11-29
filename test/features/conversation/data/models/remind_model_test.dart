import 'package:all_flutter0709/features/conversation/data/models/remind_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('解析表态提醒的 fid 和聚合次数', () {
    final remind = RemindModel.fromJson(<String, dynamic>{
      'fid': '66',
      'feeling_count': '3',
    });

    expect(remind.feelingId, '66');
    expect(remind.feelingCount, 3);
  });
}
