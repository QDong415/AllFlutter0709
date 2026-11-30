import 'dart:io';

import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/app/theme/app_colors.dart';
import 'package:all_flutter0709/app/theme/app_palette.dart';
import 'package:all_flutter0709/app/theme/app_theme_preference.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/me/presentation/helpers/ios_app_update_helper.dart';
import 'package:all_flutter0709/features/me/presentation/helpers/me_account_helper.dart';
import 'package:all_flutter0709/features/user/data/models/user_extend_model.dart';
import 'package:all_flutter0709/features/user/data/user_repository.dart';
import 'package:all_flutter0709/features/user/presentation/warning_report_page.dart';
import 'package:all_flutter0709/shared/widgets/common_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:all_flutter0709/shared/widgets/app_toast.dart';

/// 系统设置。对齐 Android `MineSystemActivity`，黑夜模式对齐 iOS 设置页。
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final UserRepository _userRepository = const UserRepository();
  bool _checking = false;
  UserExtendModel? _extend;
  bool _extendLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadExtend());
  }

  Future<void> _loadExtend() async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    setState(() => _extendLoading = true);
    try {
      final extend = await _userRepository.fetchUserExtend();
      if (mounted) {
        setState(() {
          _extend = extend;
          _extendLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _extend = const UserExtendModel();
          _extendLoading = false;
        });
      }
    }
  }

  Future<void> _setHideFlag({
    required String field,
    required bool hide,
    required UserExtendModel Function(UserExtendModel, bool) apply,
  }) async {
    final previous = _extend ?? const UserExtendModel();
    setState(() => _extend = apply(previous, hide));
    try {
      await _userRepository.submitUserExtend(
        hideGift: field == 'hidegift' ? hide : null,
        hideFans: field == 'hidefans' ? hide : null,
        hideFollow: field == 'hidefollow' ? hide : null,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _extend = previous);
        AppToast.show(context, '$error');
      }
    }
  }

  Future<void> _pickHideOption({
    required String field,
    required bool currentHide,
    required UserExtendModel Function(UserExtendModel, bool) apply,
  }) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    final value = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('不隐藏'),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              title: const Text('隐藏'),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (value == null || value == currentHide) {
      return;
    }
    await _setHideFlag(field: field, hide: value, apply: apply);
  }

  String _hideLabel(bool hide) => hide ? '隐藏' : '不隐藏';

  Future<void> _pickTheme(AppThemePreference current) async {
    final selected = await showModalBottomSheet<AppThemePreference>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('跟随系统'),
              onTap: () => Navigator.pop(context, AppThemePreference.system),
            ),
            ListTile(
              title: const Text('普通模式'),
              onTap: () => Navigator.pop(context, AppThemePreference.light),
            ),
            ListTile(
              title: const Text('黑夜模式'),
              onTap: () => Navigator.pop(context, AppThemePreference.dark),
            ),
          ],
        ),
      ),
    );
    if (selected == null || selected == current) {
      return;
    }
    await ref.read(appThemePreferenceProvider.notifier).setPreference(selected);
  }

  Future<void> _setSlience(int value) async {
    final current = ref.read(accountProvider);
    if (current == null) {
      return;
    }
    try {
      final serverJson = await _userRepository.modifyProfile(<String, String>{
        'slience': '$value',
      });
      await ref
          .read(accountProvider.notifier)
          .setAccount(mergeModifiedAccount(current, serverJson));
    } catch (error) {
      if (mounted) {
        AppToast.show(context, '$error');
      }
    }
  }

  Future<void> _openSystemNotificationSettings() async {
    final opened = await openAppSettings();
    if (!opened && mounted) {
      AppToast.show(context, '无法打开系统设置');
    }
  }

  Future<void> _checkUpdate() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final info = await PackageInfo.fromPlatform();
      final latest = await _userRepository.getLastVersion();
      if (!mounted) return;
      final newer = Platform.isIOS
          ? IosAppUpdateHelper.compareVersion(info.version, latest.name) < 0
          : _compareVersion(info.version, latest.name) < 0;
      if (!newer) {
        AppToast.show(context, '已是最新版本');
        return;
      }
      if (Platform.isIOS) {
        final mainlandChina =
            await IosAppUpdateHelper.resolveMainlandChinaAppStore();
        if (!mounted) return;
        await IosAppUpdateHelper.showUpdateDialog(
          context: context,
          latest: latest,
          mainlandChinaAppStore: mainlandChina,
        );
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text('发现新版本 ${latest.name}'),
            content: Text(
              latest.changelog.isEmpty ? '是否前往更新' : latest.changelog,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () async {
                  final uri = Uri.tryParse(latest.packageUrl);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('更新'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      if (mounted) {
        AppToast.show(context, '$error');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _cancelAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('注销账号'),
          content: const Text('注销后将删除账号及相关内容，且无法恢复'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                '确定',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(accountProvider.notifier).cancelAccount();
      if (!mounted) return;
      AppToast.show(context, '账号已注销');
      context.go(AppRoutes.topic);
    } catch (error) {
      if (mounted) {
        AppToast.show(context, '$error');
      }
    }
  }

  /// 当前版本低于服务端时返回 -1。
  int _compareVersion(String current, String latest) {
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

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    final slienceText = (account?.slience ?? 0) == 0 ? '响铃' : '静音';
    final themePreference = ref.watch(appThemePreferenceProvider);
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.bodyBackground,
      appBar: const CommonAppBar(title: '系统设置'),
      body: ListView(
        children: [
          _SettingTile(
            title: '消息提醒',
            trailing: slienceText,
            onTap: () async {
              if (!context.ensureLoggedIn()) return;
              final value = await showModalBottomSheet<int>(
                context: context,
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: const Text('响铃'),
                        onTap: () => Navigator.pop(context, 0),
                      ),
                      ListTile(
                        title: const Text('静音'),
                        onTap: () => Navigator.pop(context, 1),
                      ),
                    ],
                  ),
                ),
              );
              if (value != null) await _setSlience(value);
            },
          ),
          _SettingTile(
            title: '黑夜模式',
            trailing: themePreference.settingsLabel,
            onTap: () => _pickTheme(themePreference),
          ),
          _SettingTile(title: '系统通知设置', onTap: _openSystemNotificationSettings),
          _SettingTile(title: '检查更新', onTap: _checkUpdate),
          _SettingTile(
            title: '黑名单',
            onTap: () {
              if (!context.ensureLoggedIn()) return;
              context.push(AppRoutes.meBlacklist);
            },
          ),
          _SettingTile(
            title: '意见反馈',
            onTap: () => openWarningReportPage(context),
          ),
          _SettingTile(
            title: '修改密码',
            onTap: () {
              if (!context.ensureLoggedIn()) return;
              context.push(AppRoutes.mePassword);
            },
          ),
          if (account != null) ...[
            _SettingTile(
              title: '隐藏礼物',
              trailing: _extendLoading
                  ? '…'
                  : _hideLabel(_extend?.hideGift ?? false),
              onTap: () => _pickHideOption(
                field: 'hidegift',
                currentHide: _extend?.hideGift ?? false,
                apply: (model, hide) => model.copyWith(hideGift: hide),
              ),
            ),
            _SettingTile(
              title: '隐藏粉丝',
              trailing: _extendLoading
                  ? '…'
                  : _hideLabel(_extend?.hideFans ?? false),
              onTap: () => _pickHideOption(
                field: 'hidefans',
                currentHide: _extend?.hideFans ?? false,
                apply: (model, hide) => model.copyWith(hideFans: hide),
              ),
            ),
            _SettingTile(
              title: '隐藏关注',
              trailing: _extendLoading
                  ? '…'
                  : _hideLabel(_extend?.hideFollow ?? false),
              onTap: () => _pickHideOption(
                field: 'hidefollow',
                currentHide: _extend?.hideFollow ?? false,
                apply: (model, hide) => model.copyWith(hideFollow: hide),
              ),
            ),
          ],
          _SettingTile(
            title: '关于我们',
            onTap: () => context.push(AppRoutes.meAbout),
          ),
          if (account != null) ...[
            _SettingTile(
              title: '注销账号',
              titleColor: AppColors.primary,
              onTap: _cancelAccount,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
              child: FilledButton(
                onPressed: () async {
                  await ref.read(accountProvider.notifier).logout();
                  if (context.mounted) context.go(AppRoutes.topic);
                },
                child: const Text('退出登录'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.title,
    required this.onTap,
    this.trailing,
    this.titleColor,
  });

  final String title;
  final VoidCallback onTap;
  final String? trailing;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final titleStyleColor =
        titleColor ??
        (palette.brightness == Brightness.dark ? palette.titleText : null);
    return Material(
      color: palette.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: palette.divider, width: 0.5),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 15, color: titleStyleColor),
                ),
              ),
              if (trailing != null)
                Text(trailing!, style: TextStyle(color: palette.secondaryText)),
              Icon(Icons.chevron_right, color: palette.chevron),
            ],
          ),
        ),
      ),
    );
  }
}
