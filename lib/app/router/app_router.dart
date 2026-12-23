import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/ai/presentation/ai_creation_page.dart';
import 'package:all_flutter0709/features/bottle/presentation/bottle_page.dart';
import 'package:all_flutter0709/features/gift/presentation/gift_sender_page.dart';
import 'package:all_flutter0709/features/gift/presentation/rank_help_page.dart';
import 'package:all_flutter0709/features/gift/presentation/rank_page.dart';
import 'package:all_flutter0709/features/auth/presentation/login_page.dart';
import 'package:all_flutter0709/features/auth/presentation/models/signup_args.dart';
import 'package:all_flutter0709/features/auth/presentation/password_login_page.dart';
import 'package:all_flutter0709/features/auth/presentation/signup_password_page.dart';
import 'package:all_flutter0709/features/auth/presentation/signup_profile_page.dart';
import 'package:all_flutter0709/features/conversation/presentation/conversation_chat_page.dart';
import 'package:all_flutter0709/features/conversation/presentation/conversation_page.dart';
import 'package:all_flutter0709/features/conversation/presentation/fans_list_page.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/conversation_chat_args.dart';
import 'package:all_flutter0709/features/conversation/presentation/remind_list_page.dart';
import 'package:all_flutter0709/features/gift/presentation/helpers/gift_notify_shell_gate.dart';
import 'package:all_flutter0709/features/gift/presentation/widgets/gift_notify_shell_visibility_reporter.dart';
import 'package:all_flutter0709/features/home/presentation/main_tab_scaffold.dart';
import 'package:all_flutter0709/features/me/presentation/about_page.dart';
import 'package:all_flutter0709/features/me/presentation/blacklist_page.dart';
import 'package:all_flutter0709/features/me/presentation/change_password_page.dart';
import 'package:all_flutter0709/features/me/presentation/charge_page.dart';
import 'package:all_flutter0709/features/me/presentation/charm_withdraw_page.dart';
import 'package:all_flutter0709/features/me/presentation/friendship_list_page.dart';
import 'package:all_flutter0709/features/me/presentation/me_page.dart';
import 'package:all_flutter0709/features/me/presentation/mine_topic_list_page.dart';
import 'package:all_flutter0709/features/me/presentation/nearby_user_page.dart';
import 'package:all_flutter0709/features/me/presentation/profile_edit_page.dart';
import 'package:all_flutter0709/features/me/presentation/profile_text_edit_page.dart';
import 'package:all_flutter0709/features/me/presentation/search_page.dart';
import 'package:all_flutter0709/features/me/presentation/search_result_page.dart';
import 'package:all_flutter0709/features/me/presentation/settings_page.dart';
import 'package:all_flutter0709/features/me/presentation/vip_page.dart';
import 'package:all_flutter0709/features/me/presentation/wallet_log_page.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_coin_buyer_page.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_detail_page.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_page.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_submit_page.dart';
import 'package:all_flutter0709/features/topic/presentation/topic_user_select_page.dart';
import 'package:all_flutter0709/features/user/presentation/helpers/user_detail_navigation.dart';
import 'package:all_flutter0709/features/user/presentation/cover_select_page.dart';
import 'package:all_flutter0709/features/user/presentation/user_detail_page.dart';
import 'package:all_flutter0709/features/user/presentation/warning_report_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ValueNotifier<Object?>(null);
  ref.onDispose(refreshListenable.dispose);
  ref.listen(accountProvider, (previous, next) {
    // 仅登录态变化时刷新 GoRouter（重跑 redirect）。资料、余额、魅力等走
    // accountProvider，各页 ref.watch 会自行重建，不必动路由。
    final wasLoggedIn = previous != null;
    final isLoggedIn = next != null;
    if (wasLoggedIn == isLoggedIn) {
      return;
    }
    refreshListenable.value = Object();
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.topic,
    refreshListenable: refreshListenable,
    observers: <NavigatorObserver>[GiftNotifyShellGate.routeObserver],
    redirect: (context, state) {
      final loggedIn = ref.read(accountProvider) != null;
      final location = state.matchedLocation;
      final isAuthPage =
          location == AppRoutes.login ||
          location == AppRoutes.passwordLogin ||
          location == AppRoutes.signupPassword ||
          location == AppRoutes.signupProfile;

      // 未登录可浏览主流程；需登录操作由 AccountGuardX 按需跳转登录页。
      // 已登录访问登录/注册页时仍回到动态页。
      if (loggedIn && isAuthPage) {
        return AppRoutes.topic;
      }

      // 完善资料页必须带着手机号、验证码和密码进入。
      if (location == AppRoutes.signupProfile && state.extra is! SignupArgs) {
        return AppRoutes.login;
      }
      if (location == AppRoutes.signupPassword && state.extra is! SignupArgs) {
        return AppRoutes.login;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.passwordLogin,
        builder: (context, state) {
          final mobile = state.extra is String ? state.extra! as String : '';
          return PasswordLoginPage(initialMobile: mobile);
        },
      ),
      GoRoute(
        path: AppRoutes.signupPassword,
        builder: (context, state) {
          return SignupPasswordPage(args: state.extra! as SignupArgs);
        },
      ),
      GoRoute(
        path: AppRoutes.signupProfile,
        builder: (context, state) {
          final args = state.extra as SignupArgs;
          return SignupProfilePage(args: args);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.aiCreate,
        builder: (context, state) => const AiCreationPage(),
      ),
      GoRoute(
        path: '/ai',
        redirect: (context, state) => '${AppRoutes.topic}?feedTab=ai',
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.topicCoinBuyers,
        builder: (context, state) {
          final tid = state.uri.queryParameters['tid'] ?? '';
          return TopicCoinBuyerPage(tid: tid);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.giftSenders,
        builder: (context, state) {
          final query = state.uri.queryParameters;
          final typeRaw = query['type'];
          return GiftSenderPage(
            toUserId: query['to_userid'],
            feedId: query['feedid'],
            type: typeRaw == null ? null : int.tryParse(typeRaw),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.warningReport,
        builder: (context, state) {
          final extra = state.extra;
          final toUserId = extra is String ? extra : '';
          return WarningReportPage(toUserId: toUserId);
        },
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '${AppRoutes.user}/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          final args = state.extra is UserDetailArgs
              ? state.extra! as UserDetailArgs
              : null;
          return UserDetailPage(
            userId: userId,
            initialName: args?.name,
            initialAvatar: args?.avatar,
            initialUserType: args?.userType,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return GiftNotifyShellVisibilityReporter(
            child: MainTabScaffold(navigationShell: navigationShell),
          );
        },
        branches: [
          StatefulShellBranch(
            observers: <NavigatorObserver>[
              GiftNotifyShellGate.instance.createBranchObserver(),
            ],
            routes: [
              GoRoute(
                path: AppRoutes.topic,
                pageBuilder: (context, state) => NoTransitionPage(
                  child: TopicPage(
                    initialFeedTab: state.uri.queryParameters['feedTab'],
                  ),
                ),
                routes: [
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.topicDetail,
                    builder: (context, state) {
                      final tid = state.pathParameters['tid'] ?? '';
                      final topicModel = state.extra is TopicModel
                          ? state.extra! as TopicModel
                          : null;
                      return TopicDetailPage(tid: tid, topicModel: topicModel);
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.topicSubmit,
                    builder: (context, state) => const TopicSubmitPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.topicUserSelect,
                    builder: (context, state) => const TopicUserSelectPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: <NavigatorObserver>[
              GiftNotifyShellGate.instance.createBranchObserver(),
            ],
            routes: [
              GoRoute(
                path: AppRoutes.bottle,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: BottlePage()),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: <NavigatorObserver>[
              GiftNotifyShellGate.instance.createBranchObserver(),
            ],
            routes: [
              GoRoute(
                path: AppRoutes.rank,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: RankPage()),
                routes: [
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'help',
                    builder: (context, state) => const RankHelpPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: <NavigatorObserver>[
              GiftNotifyShellGate.instance.createBranchObserver(),
            ],
            routes: [
              GoRoute(
                path: AppRoutes.conversation,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: ConversationPage()),
                routes: [
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.conversationChat,
                    builder: (context, state) {
                      final chatId = state.pathParameters['chatId'] ?? '';
                      final args = state.extra is ConversationChatArgs
                          ? state.extra! as ConversationChatArgs
                          : null;
                      return ConversationChatPage(
                        chatId: chatId,
                        initialPeerName: args?.peerName,
                        initialPeerAvatar: args?.peerAvatar,
                        initialPeerUserType: args?.peerUserType,
                      );
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.conversationRemind,
                    builder: (context, state) {
                      final remindType =
                          int.tryParse(
                            state.pathParameters['remindType'] ?? '',
                          ) ??
                          1;
                      return RemindListPage(remindType: remindType);
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: AppRoutes.conversationFans,
                    builder: (context, state) => const FansListPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: <NavigatorObserver>[
              GiftNotifyShellGate.instance.createBranchObserver(),
            ],
            routes: [
              GoRoute(
                path: AppRoutes.me,
                pageBuilder: (context, state) =>
                    const NoTransitionPage(child: MePage()),
                routes: [
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'profile-edit',
                    builder: (context, state) => const ProfileEditPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'cover',
                    builder: (context, state) => const CoverSelectPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'text-edit',
                    builder: (context, state) {
                      final args = state.extra is ProfileTextEditArgs
                          ? state.extra! as ProfileTextEditArgs
                          : const ProfileTextEditArgs(
                              title: '编辑',
                              initial: '',
                              maxLength: 12,
                            );
                      return ProfileTextEditPage(args: args);
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'friendship',
                    builder: (context, state) {
                      final args = state.extra is FriendshipArgs
                          ? state.extra! as FriendshipArgs
                          : const FriendshipArgs(isFansList: true);
                      return FriendshipListPage(args: args);
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'topics',
                    builder: (context, state) => const MineTopicListPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'nearby',
                    builder: (context, state) => const NearbyUserPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'search',
                    builder: (context, state) => const SearchPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'search-result',
                    builder: (context, state) {
                      final keyword = state.extra is String
                          ? state.extra! as String
                          : '';
                      return SearchResultPage(keyword: keyword);
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'vip',
                    builder: (context, state) => const VipPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'charge',
                    builder: (context, state) =>
                        ChargePage(forVip: state.extra == true),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'coin-log',
                    builder: (context, state) =>
                        const WalletLogPage(kind: WalletLogKind.coin),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'charm-log',
                    builder: (context, state) =>
                        const WalletLogPage(kind: WalletLogKind.charm),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'charm-withdraw',
                    builder: (context, state) => const CharmWithdrawPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'settings',
                    builder: (context, state) => const SettingsPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'password',
                    builder: (context, state) => const ChangePasswordPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'about',
                    builder: (context, state) => const AboutPage(),
                  ),
                  GoRoute(
                    parentNavigatorKey: _rootNavigatorKey,
                    path: 'blacklist',
                    builder: (context, state) => const BlacklistPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      return const LoginPage();
    },
  );
});

final _rootNavigatorKey = GlobalKey<NavigatorState>();
