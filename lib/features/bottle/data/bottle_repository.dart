import 'package:all_flutter0709/core/network/api_response.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_pick_result_model.dart';
import 'package:all_flutter0709/features/bottle/presentation/models/bottle_quota_model.dart';

/// 漂流瓶接口：发出瓶子、查询今日次数、捞起、回复和扔回海里。
class BottleRepository {
  const BottleRepository();

  static const _submitApi = '/api/bottle/submit';
  static const _quotaApi = '/api/bottle/quota';
  static const _pickApi = '/api/bottle/pick';
  static const _replyApi = '/api/bottle/reply';
  static const _throwBackApi = '/api/bottle/throwback';

  /// 发出一只漂流瓶。成功返回瓶子 bid。
  Future<int> submit({
    required int subtype,
    required String content,
    required String filename,
    required String extend,
    required bool anonymous,
    required int fid,
  }) async {
    final response = await HttpClient.instance.post(
      _submitApi,
      data: <String, dynamic>{
        'subtype': '$subtype',
        'content': content,
        'filename': filename,
        'extend': extend,
        'anonymous': anonymous ? '1' : '0',
        'fid': '$fid',
      },
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<int>.fromJson(json, _readBid);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '扔瓶失败' : result.message);
    }
    return result.data ?? 0;
  }

  /// 今日捞瓶、扔瓶额度。
  Future<BottleQuotaModel> quota() async {
    final response = await HttpClient.instance.post(_quotaApi);
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<BottleQuotaModel>.fromJson(
      json,
      BottleQuotaModel.fromJson,
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '次数读取失败' : result.message);
    }
    return result.data!;
  }

  /// 捞一只瓶子。[pay] 为 true 时表示用户已确认支付超出免费次数的金币。
  Future<BottlePickResultModel> pick({required bool pay}) async {
    final response = await HttpClient.instance.post(
      _pickApi,
      data: <String, dynamic>{'pay': pay ? '1' : '0'},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<BottlePickResultModel>.fromJson(
      json,
      BottlePickResultModel.fromJson,
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '捞瓶失败' : result.message);
    }
    return result.data!;
  }

  /// 回复刚捞到的瓶子。成功后服务端才写入会话。
  Future<BottlePickResultModel> reply({required int bid}) async {
    final response = await HttpClient.instance.post(
      _replyApi,
      data: <String, dynamic>{'bid': '$bid'},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<BottlePickResultModel>.fromJson(
      json,
      BottlePickResultModel.fromJson,
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '回复失败' : result.message);
    }
    return result.data!;
  }

  /// 把尚未回复的瓶子扔回海里。今日次数会退回。
  Future<BottleQuotaModel> throwBack({required int bid}) async {
    final response = await HttpClient.instance.post(
      _throwBackApi,
      data: <String, dynamic>{'bid': '$bid'},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<BottleQuotaModel>.fromJson(
      json,
      BottleQuotaModel.fromJson,
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '扔回失败' : result.message);
    }
    return result.data!;
  }

  int _readBid(Object? dataJson) {
    if (dataJson is! Map) {
      return 0;
    }
    final raw = dataJson['bid'];
    if (raw is int) {
      return raw;
    }
    if (raw is num) {
      return raw.toInt();
    }
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }
}
