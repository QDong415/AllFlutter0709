import 'package:all_flutter0709/features/topic/data/feeling_long_press_preference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FeelingLongPressPreference.bootstrap(await SharedPreferences.getInstance());
  });

  test('长按一次后保持为已经长按过', () async {
    expect(FeelingLongPressPreference.hasLongPressed, isFalse);

    await FeelingLongPressPreference.markLongPressed();

    expect(FeelingLongPressPreference.hasLongPressed, isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('topic_feeling_long_pressed'), isTrue);

    FeelingLongPressPreference.bootstrap(preferences);
    expect(FeelingLongPressPreference.hasLongPressed, isTrue);

    await FeelingLongPressPreference.markLongPressed();
    expect(preferences.getBool('topic_feeling_long_pressed'), isTrue);
  });
}
