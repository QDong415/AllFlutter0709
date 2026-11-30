import 'dart:ui';

import 'package:all_flutter0709/core/bridge/native_bridge.dart';
import 'package:all_flutter0709/features/user/data/user_repository.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// iOS 检查更新：按 App Store 地区引导 App Store 或 TestFlight。
abstract final class IosAppUpdateHelper {
  static const appStoreAppId = '1031910855';

  /// 非中国大陆区 App Store 更新页。
  static final Uri appStoreUri = Uri.parse(
    'https://apps.apple.com/app/id$appStoreAppId',
  );

  /// 打开 TestFlight 应用（已安装 TF 的用户可直接在列表里更新）。
  static final Uri testFlightUri = Uri.parse('itms-beta://');

  /// 当前版本低于 [latest] 时返回 -1。
  static int compareVersion(String current, String latest) {
    final left = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final right = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final length = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final a = i < left.length ? left[i] : 0;
      final b = i < right.length ? right[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  /// 是否为中国大陆 App Store（CHN / CN）。
  static Future<bool> resolveMainlandChinaAppStore() async {
    var code = '';
    try {
      code = await NativeBridge.instance.getAppStoreCountryCode();
    } catch (_) {
      code = '';
    }
    if (code.isEmpty) {
      code = PlatformDispatcher.instance.locale.countryCode ?? '';
    }
    return _isChinaStorefront(code);
  }

  static bool _isChinaStorefront(String code) {
    final normalized = code.trim().toUpperCase();
    return normalized == 'CHN' || normalized == 'CN';
  }

  /// 展示 iOS 更新说明弹窗，并按地区打开对应商店。
  static Future<void> showUpdateDialog({
    required BuildContext context,
    required AppVersionModel latest,
    required bool mainlandChinaAppStore,
  }) async {
    final changelogBlock = latest.changelog.trim().isEmpty
        ? ''
        : '${latest.changelog.trim()}\n\n';
    final guidance = mainlandChinaAppStore
        ? '检测到你的 App Store 地区为中国大陆。请打开 TestFlight 完成更新。'
        : '检测到你的 App Store 地区为非中国大陆。请前往 App Store 更新本应用。';
    final actionLabel =
        mainlandChinaAppStore ? '前往 TestFlight' : '前往 App Store';
    final targetUri = mainlandChinaAppStore ? testFlightUri : appStoreUri;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('发现新版本 ${latest.name}'),
          content: SingleChildScrollView(
            child: Text('$changelogBlock$guidance'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final opened = await launchUrl(
                  targetUri,
                  mode: LaunchMode.externalApplication,
                );
                if (!opened && dialogContext.mounted) {
                  final fallback = mainlandChinaAppStore
                      ? '无法打开 TestFlight，请先安装 TestFlight 后重试'
                      : '无法打开 App Store';
                  AppToast.show(dialogContext, fallback);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );
  }
}