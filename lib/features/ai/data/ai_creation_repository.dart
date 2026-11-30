import 'dart:convert';
import 'dart:io';

import 'package:all_flutter0709/core/network/api_response.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/features/ai/data/models/ai_creation_model.dart';
import 'package:path_provider/path_provider.dart';

/// 用户自定义 AI 的创建与同步生图请求。
class AiCreationRepository {
  const AiCreationRepository();

  static const _moderationTimeout = Duration(seconds: 45);
  static const _generationTimeout = Duration(seconds: 180);

  /// 创建私有草稿。
  Future<AiCreationModel> create({
    required String name,
    required int gender,
    required String personality,
    required String outfit,
    required String career,
    required String personaInput,
  }) {
    return _post(
      '/api/ai/creationcreate',
      data: <String, dynamic>{
        'name': name,
        'gender': gender,
        'personality': personality,
        'outfit': outfit,
        'career': career,
        'persona_input': personaInput,
      },
      timeout: _moderationTimeout,
    );
  }

  /// 同步生成头像。
  Future<AiCreationModel> generateAvatar(int creationId) {
    return _post(
      '/api/ai/creationavatar',
      data: <String, dynamic>{'creation_id': creationId},
      timeout: _generationTimeout,
    );
  }

  /// 同步生成 3:4 角色生活照；服务端暂时保留原接口名。
  Future<AiCreationModel> generateFullBody(int creationId) {
    return _post(
      '/api/ai/creationfullbody',
      data: <String, dynamic>{'creation_id': creationId},
      timeout: _generationTimeout,
    );
  }

  /// 确认候选图片并发布 AI。voiceId 为 random 时由服务端按性别分配。
  Future<AiCreationModel> confirm(int creationId, {String voiceId = 'random'}) {
    return _post(
      '/api/ai/creationconfirm',
      data: <String, dynamic>{
        'creation_id': creationId,
        'voice_id': voiceId,
      },
    );
  }

  static final Map<String, Future<String>> _previewInFlight = {};

  /// 取得某个音色的试听 mp3。服务端和本地都会缓存，重复选择不会重新合成。
  Future<String> previewVoice(String voiceId) async {
    final cached = await _cachedPreview(voiceId);
    if (cached != null) return cached;
    final existing = _previewInFlight[voiceId];
    if (existing != null) return existing;
    late final Future<String> future;
    future = _downloadPreview(voiceId).whenComplete(() {
      if (identical(_previewInFlight[voiceId], future)) {
        _previewInFlight.remove(voiceId);
      }
    });
    _previewInFlight[voiceId] = future;
    return future;
  }

  Future<String> _downloadPreview(String voiceId) async {
    final response = await HttpClient.instance.post(
      '/api/ai/voicepreview',
      data: <String, dynamic>{'voice_id': voiceId},
      receiveTimeout: const Duration(seconds: 60),
    );
    final json = response.data;
    if (json == null) {
      throw Exception('试听失败');
    }
    final result = ApiResponse<Map<String, dynamic>>.fromJson(json, (dataJson) {
      if (dataJson is Map<String, dynamic>) return dataJson;
      if (dataJson is Map) {
        return dataJson.map((key, value) => MapEntry(key.toString(), value));
      }
      return const <String, dynamic>{};
    });
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '试听失败' : result.message);
    }
    final audio = result.data?['audio']?.toString() ?? '';
    if (audio.isEmpty) {
      throw Exception('试听失败');
    }
    final file = File(await _previewPath(voiceId));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(base64Decode(audio), flush: true);
    return file.path;
  }

  Future<String?> _cachedPreview(String voiceId) async {
    final file = File(await _previewPath(voiceId));
    if (!await file.exists() || await file.length() < 128) return null;
    return file.path;
  }

  Future<String> _previewPath(String voiceId) async {
    final root = await getApplicationDocumentsDirectory();
    final safe = voiceId.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    return '${root.path}/ai_voice_preview/$safe.mp3';
  }

  Future<AiCreationModel> _post(
    String path, {
    required Map<String, dynamic> data,
    Duration? timeout,
  }) async {
    final response = await HttpClient.instance.post(
      path,
      data: data,
      sendTimeout: timeout,
      receiveTimeout: timeout,
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<AiCreationModel>.fromJson(
      json,
      (value) => AiCreationModel.fromJson(value as Map<String, dynamic>),
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '请求失败' : result.message);
    }
    return result.data!;
  }
}
