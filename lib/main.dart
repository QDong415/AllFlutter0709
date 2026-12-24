import 'dart:async';

import 'package:all_flutter0709/app/app.dart';
import 'package:all_flutter0709/app/theme/app_system_ui.dart';
import 'package:all_flutter0709/app/theme/app_theme_preference.dart';
import 'package:all_flutter0709/core/account/account_repository.dart';
import 'package:all_flutter0709/core/config/app_config.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_reveal_store.dart';
import 'package:all_flutter0709/features/topic/data/coin_photo_purchase_store.dart';
import 'package:all_flutter0709/features/topic/data/feeling_anonymous_preference.dart';
import 'package:all_flutter0709/features/topic/data/feeling_long_press_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  final preferences = await SharedPreferences.getInstance();
  FeelingAnonymousPreference.bootstrap(preferences);
  FeelingLongPressPreference.bootstrap(preferences);
  CoinPhotoPurchaseStore.bootstrap(preferences);
  BottleRevealStore.bootstrap(preferences);
  await HttpClient.instance.prepare(preferences);
  AppConfig.instance.initialize(preferences);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final themePreference = AppThemePreference.fromStorage(
    preferences.getInt(AppThemePreferenceNotifier.storageKey) ?? 0,
  );
  AppSystemUi.apply(
    AppSystemUi.overlayForToolbar(
      themePreference.resolve(
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      ),
    ),
  );
  runApp(
    LiquidGlassWidgets.wrap(
      adaptiveQuality: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      child: ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: const SocialApp(),
      ),
    ),
  );
  unawaited(AppConfig.instance.refresh());
}
