import 'dart:async';

import 'package:all_flutter0709/core/account/account.dart';
import 'package:all_flutter0709/core/account/account_provider.dart';
import 'package:all_flutter0709/features/conversation/presentation/conversation_controller.dart';
import 'package:all_flutter0709/features/gift/data/gift_model.dart';
import 'package:all_flutter0709/features/gift/data/gift_repository.dart';
import 'package:all_flutter0709/features/topic/presentation/helpers/topic_gift_value_helper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final giftSendCoordinatorProvider = Provider<GiftSendCoordinator>((ref) {
  final accountNotifier = ref.read(accountProvider.notifier);
  final coordinator = GiftSendCoordinator(
    repository: const GiftRepository(),
    readAccount: () => ref.read(accountProvider),
    writeAccount: accountNotifier.setAccount,
    sendChatGift: (command, result) {
      final chat = command.chat;
      if (chat == null) {
        return Future<String?>.value();
      }
      return ref
          .read(conversationControllerProvider)
          .sendGiftMessage(
            conversationId: (chat.conversationId?.trim().isNotEmpty ?? false)
                ? chat.conversationId!.trim()
                : command.toUserId,
            giftId: result.giftModel.giftId,
            title: result.giftModel.title,
            picture: result.giftModel.picture,
            count: result.count,
            peerName: chat.peerName,
            peerAvatar: chat.peerAvatar,
            peerUserType: chat.peerUserType,
            peerGender: chat.peerGender,
          );
    },
    publishTopicGift: (command, result) {
      TopicGiftValueHelper.add(
        tid: command.feedId,
        value: result.giftModel.price * result.count,
        result: result,
      );
    },
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

typedef GiftAccountReader = AccountModel? Function();
typedef GiftAccountWriter = Future<void> Function(AccountModel account);
typedef ChatGiftSender =
    Future<String?> Function(GiftSendCommand command, GiftSendResult result);
typedef TopicGiftPublisher =
    void Function(GiftSendCommand command, GiftSendResult result);

/// 生命周期独立于礼物 Sheet，串行完成扣款、金币同步和后续业务。
class GiftSendCoordinator {
  GiftSendCoordinator({
    required GiftRepository repository,
    required GiftAccountReader readAccount,
    required GiftAccountWriter writeAccount,
    required ChatGiftSender sendChatGift,
    required TopicGiftPublisher publishTopicGift,
  }) : _repository = repository,
       _readAccount = readAccount,
       _writeAccount = writeAccount,
       _sendChatGift = sendChatGift,
       _publishTopicGift = publishTopicGift;

  final GiftRepository _repository;
  final GiftAccountReader _readAccount;
  final GiftAccountWriter _writeAccount;
  final ChatGiftSender _sendChatGift;
  final TopicGiftPublisher _publishTopicGift;
  final StreamController<GiftSendEvent> _events =
      StreamController<GiftSendEvent>.broadcast(sync: true);

  Future<void> _queue = Future<void>.value();
  int _nextRequestId = 0;
  bool _disposed = false;

  Stream<GiftSendEvent> get events => _events.stream;

  /// 加入发送队列后立即返回请求 ID；调用方无需持有异步任务。
  int submit(GiftSendCommand command) {
    final requestId = ++_nextRequestId;
    _queue = _queue.then((_) => _perform(requestId, command));
    return requestId;
  }

  Future<void> syncAccountCoin(int coin) async {
    final account = _readAccount();
    if (account == null || account.coin == coin) {
      return;
    }
    try {
      await _writeAccount(account.copyWith(coin: coin));
    } catch (_) {}
  }

  Future<void> _perform(int requestId, GiftSendCommand command) async {
    late final GiftSendResult result;
    try {
      final coin = await _repository.send(
        toUserId: command.toUserId,
        giftId: command.giftModel.giftId,
        count: command.count,
        type: command.type,
        feedId: command.feedId,
      );
      result = GiftSendResult(
        giftModel: command.giftModel,
        count: command.count,
        coin: coin,
      );
    } catch (error) {
      _addEvent(
        GiftSendEvent.failure(
          requestId: requestId,
          command: command,
          error: error,
        ),
      );
      return;
    }

    try {
      final account = _readAccount();
      if (account != null) {
        await _writeAccount(account.copyWith(coin: result.coin));
      }
    } catch (_) {
      // 服务端已经完成扣款；本地账号持久化失败不能把送礼误报为失败。
    }

    String? chatVipTip;
    Object? chatMessageError;
    if (command.type == 1) {
      try {
        _publishTopicGift(command, result);
      } catch (_) {
        // UI 广播失败不改变已经成功的支付结果。
      }
    } else if (command.type == 4 && command.chat != null) {
      try {
        chatVipTip = await _sendChatGift(command, result);
      } catch (error) {
        chatMessageError = error;
      }
    }

    _addEvent(
      GiftSendEvent.success(
        requestId: requestId,
        command: command,
        result: result,
        chatVipTip: chatVipTip,
        chatMessageError: chatMessageError,
      ),
    );
  }

  void _addEvent(GiftSendEvent event) {
    if (!_disposed) {
      _events.add(event);
    }
  }

  void dispose() {
    _disposed = true;
    unawaited(_events.close());
  }
}

class GiftSendCommand {
  const GiftSendCommand({
    required this.toUserId,
    required this.giftModel,
    required this.count,
    required this.type,
    this.feedId = '0',
    this.chat,
  });

  final String toUserId;
  final GiftModel giftModel;
  final int count;
  final int type;
  final String feedId;
  final GiftChatContext? chat;
}

class GiftChatContext {
  const GiftChatContext({
    this.peerName = '',
    this.peerAvatar = '',
    this.peerUserType = 0,
    this.peerGender = 0,
    this.conversationId,
  });

  final String peerName;
  final String peerAvatar;
  final int peerUserType;
  final int peerGender;

  /// 礼物消息写入的会话 id。漂流瓶独立会话时与对方 userid 不同。
  final String? conversationId;
}

class GiftSendEvent {
  const GiftSendEvent._({
    required this.requestId,
    required this.command,
    this.result,
    this.error,
    this.chatVipTip,
    this.chatMessageError,
  });

  factory GiftSendEvent.success({
    required int requestId,
    required GiftSendCommand command,
    required GiftSendResult result,
    String? chatVipTip,
    Object? chatMessageError,
  }) {
    return GiftSendEvent._(
      requestId: requestId,
      command: command,
      result: result,
      chatVipTip: chatVipTip,
      chatMessageError: chatMessageError,
    );
  }

  factory GiftSendEvent.failure({
    required int requestId,
    required GiftSendCommand command,
    required Object error,
  }) {
    return GiftSendEvent._(
      requestId: requestId,
      command: command,
      error: error,
    );
  }

  final int requestId;
  final GiftSendCommand command;
  final GiftSendResult? result;
  final Object? error;
  final String? chatVipTip;
  final Object? chatMessageError;

  bool get isSuccess => result != null;
}
