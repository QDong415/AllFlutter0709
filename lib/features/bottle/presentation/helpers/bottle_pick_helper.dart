import 'package:all_flutter0709/app/router/app_routes.dart';
import 'package:all_flutter0709/core/account/account_guard.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_chat_id.dart';
import 'package:all_flutter0709/features/bottle/data/bottle_repository.dart';
import 'package:all_flutter0709/features/bottle/presentation/helpers/bottle_anonymous_avatar.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';
import 'package:all_flutter0709/features/conversation/data/conversation_repository.dart';
import 'package:all_flutter0709/features/conversation/presentation/conversation_controller.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/conversation_chat_args.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 捞一捞流程：查今日次数、请求捞瓶、回复后写入会话，或把瓶子扔回海里。
class BottlePickHelper {
  BottlePickHelper._();

  /// 捞网动画时长。素材一圈约 1.1 秒，播两圈接近参考视频。
  static const animationDuration = Duration(milliseconds: 2200);

  static const BottleRepository _repository = BottleRepository();

  /// 今日捞瓶、扔瓶额度。
  static Future<BottleQuotaModel> loadQuota() {
    return _repository.quota();
  }

  /// 捞一只瓶子。[pay] 为 true 表示用户已确认支付金币。
  static Future<BottlePickResultModel> pick({required bool pay}) {
    return _repository.pick(pay: pay);
  }

  /// 回复刚捞到的瓶子，服务端这时才写入会话。
  static Future<BottlePickResultModel> reply(
    BottlePickResultModel resultModel,
  ) {
    return _repository.reply(bid: resultModel.bid);
  }

  /// 把尚未回复的瓶子扔回海里。
  static Future<BottleQuotaModel> throwBack(BottlePickResultModel resultModel) {
    return _repository.throwBack(bid: resultModel.bid);
  }

  /// 打开与对方的聊天页路径。公开瓶进普通私聊，匿名瓶进独立会话。
  static String chatLocationOf(BottlePickResultModel resultModel) {
    return '${AppRoutes.conversation}/chat/${conversationIdOf(resultModel)}';
  }

  /// 公开瓶用真实对方 userid；匿名瓶用 bottle_{bid}_{扔瓶人}。
  static String conversationIdOf(BottlePickResultModel resultModel) {
    if (resultModel.anonymous) {
      final bottleChat = resultModel.bottleChat.trim();
      if (bottleChat.isNotEmpty) {
        return bottleChat;
      }
      return BottleChatId.build(
        bid: resultModel.bid,
        peerUserId: resultModel.peerUserId,
      );
    }
    return resultModel.peerUserId.trim();
  }

  /// 公开瓶用真实对方；匿名瓶仍返回扔瓶人真实 userid，供发送接口使用。
  static String peerUserIdOf(BottlePickResultModel resultModel) {
    return resultModel.peerUserId.trim();
  }

  /// 聊天页预填昵称和头像。匿名瓶用本地性别头像。
  static ConversationChatArgs chatArgsOf(BottlePickResultModel resultModel) {
    if (resultModel.anonymous) {
      final name = resultModel.peerName.trim().isEmpty
          ? '匿名漂流瓶'
          : resultModel.peerName.trim();
      return ConversationChatArgs(
        peerName: name,
        peerAvatar: BottleAnonymousAvatar.assetOf(resultModel.peerGender),
      );
    }
    return ConversationChatArgs(
      peerName: resultModel.peerName,
      peerAvatar: resultModel.peerAvatar,
    );
  }

  /// 付费成功后把剩余金币写回本地账号。
  static Future<void> syncPaidCoin(
    BuildContext context,
    BottlePickResultModel resultModel,
  ) async {
    if (resultModel.paidCoin <= 0) {
      return;
    }
    final accountModel = context.currentAccount;
    if (accountModel == null) {
      return;
    }
    await context.providerContainer
        .read(accountProvider.notifier)
        .setAccount(accountModel.copyWith(coin: resultModel.coin));
  }

  /// 从服务器同步刚写入的聊天，公开瓶和匿名瓶都走 pull。
  static Future<void> prepareChat(
    BuildContext context,
    BottlePickResultModel resultModel,
  ) async {
    final userId = context.currentUserId;
    if (userId.isEmpty) {
      return;
    }
    final container = context.providerContainer;
    final repository = container.read(conversationRepositoryProvider);
    try {
      await repository.syncPulledMessages(userId);
    } catch (_) {
      // pull 失败也继续进聊天，聊天页打开后再拉。
    }
    if (!context.mounted) {
      return;
    }
    final controller = container.read(conversationControllerProvider);
    final conversationId = conversationIdOf(resultModel);
    await controller.refreshMessages(conversationId);
    await controller.refreshConversations();
  }

  /// 结果弹框点回复后进入聊天。未登录时先跳登录。
  ///
  /// [syncMessages] 为 false 时，表示回复弹框里已经拉过消息。
  static Future<void> openChat(
    BuildContext context,
    BottlePickResultModel resultModel, {
    bool syncMessages = true,
  }) async {
    if (!context.ensureLoggedIn()) {
      return;
    }
    if (syncMessages) {
      await prepareChat(context, resultModel);
      if (!context.mounted) {
        return;
      }
    }
    await context.push(
      chatLocationOf(resultModel),
      extra: chatArgsOf(resultModel),
    );
  }
}
