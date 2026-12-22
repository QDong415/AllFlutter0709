import 'dart:convert';

import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/conversation/data/conversation_repository.dart';
import 'package:flutter/foundation.dart';

/// 点击「5 金币尝试其他生图工具」：把失败那条 tips 的 msgid 交给服务端。
///
/// 提示词留在服务端失败日志里，这里不回传画面描述。
/// 进行中的 msgid 记在 [_inflightMsgIds]，离开聊天页再进来也能显示「生图中」。
class ChatNovelAiRetryHelper {
  const ChatNovelAiRetryHelper();

  static const _api = '/api/ai/retryimage';

  static final Set<int> _inflightMsgIds = <int>{};

  /// 一次请求结束时 +1。当前打开的聊天页用来刷新提示和拉新图。
  static final ValueNotifier<int> finishedTick = ValueNotifier<int>(0);

  static bool isInFlight(int msgId) => _inflightMsgIds.contains(msgId);

  /// 请求 NovelAI 重试。成功后把本地这条 tips 标成已使用。
  Future<void> retry({
    required int msgId,
    required String userId,
    required String currentExtend,
    required ConversationRepository repository,
  }) async {
    if (msgId <= 0) {
      throw Exception('这条还没同步好');
    }
    if (_inflightMsgIds.contains(msgId)) {
      throw Exception('正在生成，请稍等');
    }
    _inflightMsgIds.add(msgId);
    try {
      final response = await HttpClient.instance.post(
        _api,
        data: <String, Object?>{'msgid': msgId},
        receiveTimeout: const Duration(seconds: 360),
      );
      final data = response.data;
      if (data is! Map) {
        throw Exception('图片生成失败，请稍后再试');
      }
      final json = Map<Object?, Object?>.from(data as Map);
      final code = (json['code'] as num?)?.toInt() ?? 0;
      if (code != 1) {
        final message = json['message']?.toString().trim() ?? '';
        throw Exception(message.isEmpty ? '图片生成失败，请稍后再试' : message);
      }
      await repository.updateMessageExtend(
        userId: userId,
        msgId: msgId,
        extend: _markUsed(currentExtend),
      );
    } finally {
      _inflightMsgIds.remove(msgId);
      finishedTick.value++;
    }
  }

  String _markUsed(String currentExtend) {
    Map<String, dynamic> map;
    try {
      final decoded = jsonDecode(currentExtend);
      if (decoded is Map<String, dynamic>) {
        map = Map<String, dynamic>.of(decoded);
      } else if (decoded is Map) {
        map = decoded.map((key, value) => MapEntry(key.toString(), value));
      } else {
        map = <String, dynamic>{'action': 'novelai_retry'};
      }
    } catch (_) {
      map = <String, dynamic>{'action': 'novelai_retry'};
    }
    map['used'] = 1;
    return jsonEncode(map);
  }
}