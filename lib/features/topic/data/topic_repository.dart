import 'package:all_flutter0709/core/network/api_response.dart';
import 'package:all_flutter0709/core/network/http_client.dart';
import 'package:all_flutter0709/core/network/page_data.dart';
import 'package:all_flutter0709/features/topic/data/models/topic_model.dart';
import 'package:dio/dio.dart';

/// 动态列表分页结果。
class TopicPageResult {
  const TopicPageResult({required this.items, required this.hasMore});

  final List<TopicModel> items;
  final bool hasMore;
}

class TopicFeelingResult {
  const TopicFeelingResult({
    required this.fid,
    required this.count,
    required this.feelingCount,
    required this.action,
    required this.tempId,
  });

  final String fid;
  final int count;
  final int feelingCount;
  final String action;
  final String tempId;

  factory TopicFeelingResult.fromJson(Map<String, dynamic> json) {
    return TopicFeelingResult(
      fid: json['fid']?.toString() ?? '',
      count: int.tryParse(json['count']?.toString() ?? '') ?? 0,
      feelingCount: int.tryParse(json['feelingcount']?.toString() ?? '') ?? 0,
      action: json['action']?.toString() ?? '',
      tempId: json['tempid']?.toString() ?? '',
    );
  }
}

/// 动态相关网络请求。
class TopicRepository {
  const TopicRepository();

  /// 拉取动态详情。
  Future<TopicModel> getTopicDetail({required String tid}) async {
    final response = await HttpClient.instance.get(
      '/api/topic/detail',
      queryParameters: {'tid': tid},
    );

    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }

    final result = ApiResponse<TopicModel>.fromJson(
      json,
      (dataJson) => TopicModel.fromJson(dataJson as Map<String, dynamic>),
    );
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '详情加载失败' : result.message);
    }

    final topic = result.data;
    if (topic == null || topic.tid.isEmpty) {
      throw Exception('动态详情为空');
    }
    return topic;
  }

  /// 拉取动态列表。
  ///
  /// [firstId] 只在加载更多时传。取值是第一页里第一条普通动态（sort 为 0）的 tid。
  Future<TopicPageResult> getTopicList({
    required int page,
    String? firstId,
    Map<String, dynamic>? customParameters,
  }) async {
    final queryParameters = <String, dynamic>{
      'page': page,
      'showpraises': '1',
      'showcomments': '1',
      if (firstId != null && firstId.isNotEmpty) 'firstid': firstId,
    };

    if (customParameters != null) {
      queryParameters.addAll(customParameters);
    }

    final response = await HttpClient.instance.get(
      '/api/topic/getlist',
      queryParameters: queryParameters,
    );

    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }

    final result = ApiResponse<PageData<TopicModel>>.fromJson(
      json,
      (pageJson) => PageData<TopicModel>.fromJson(
        pageJson as Map<String, dynamic>,
        (itemJson) => TopicModel.fromJson(itemJson as Map<String, dynamic>),
      ),
    );

    if (!result.success) {
      throw Exception(result.message.isEmpty ? '请求失败' : result.message);
    }

    final pageData = result.data;
    final items = pageData?.items ?? const <TopicModel>[];
    final hasMore = (pageData?.totalPage ?? 0) > page;
    return TopicPageResult(items: items, hasMore: hasMore);
  }

  /// 分享计数 +1（私信分享成功后调用，失败可忽略）。
  Future<void> reportShare({required String tid}) async {
    final response = await HttpClient.instance.post(
      '/api/topic/share',
      data: <String, dynamic>{'tid': tid},
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '分享计数失败' : result.message);
    }
  }

  /// 删除自己发布的动态。
  Future<void> deleteTopic({required String tid}) async {
    final response = await HttpClient.instance.post(
      '/api/topic/delete',
      data: <String, dynamic>{'tid': tid},
    );

    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }

    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '删除失败' : result.message);
    }
  }

  /// 点赞 / 取消点赞动态。
  Future<void> likeTopic({
    required String tid,
    required bool isLiked,
    required int likeCount,
  }) async {
    final response = await HttpClient.instance.post(
      '/api/topic/like',
      data: <String, dynamic>{
        'dataid': tid,
        'tid': tid,
        'api': 'topic/like',
        'like': isLiked ? '1' : '0',
        'likecount': '$likeCount',
        'type': '1',
      },
    );

    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }

    final result = ApiResponse<void>.fromJson(json);
    if (!result.success) {
      throw Exception(result.message.isEmpty ? '点赞失败' : result.message);
    }
  }

  /// 增加或取消一次动态表态。
  Future<TopicFeelingResult> updateFeeling({
    required String tid,
    required String fid,
    required String action,
    required String tempId,
    int count = 1,
    bool anonymous = false,
  }) async {
    final response = await HttpClient.instance.post(
      '/api/topic/feeling',
      data: <String, dynamic>{
        'tid': tid,
        'fid': fid,
        'action': action,
        'tempid': tempId,
        'count': count < 1 ? 1 : count,
        'anonymous': anonymous ? '1' : '0',
      },
    );
    final json = response.data;
    if (json == null) {
      throw Exception('服务器返回为空');
    }
    final result = ApiResponse<TopicFeelingResult>.fromJson(
      json,
      (dataJson) =>
          TopicFeelingResult.fromJson(dataJson as Map<String, dynamic>),
    );
    if (!result.success || result.data == null) {
      throw Exception(result.message.isEmpty ? '表态失败' : result.message);
    }
    return result.data!;
  }

  /// 发布动态；成功返回新动态 id。
  Future<String> submitTopic({required Map<String, dynamic> params}) async {
    try {
      final response = await HttpClient.instance.post(
        '/api/topic/submit',
        data: _asFormFields(params),
      );

      final json = response.data;
      if (json == null) {
        throw Exception('服务器返回为空');
      }

      final result = ApiResponse<String>.fromJson(json, (dataJson) {
        return dataJson?.toString() ?? '';
      });
      if (!result.success) {
        throw Exception(result.message.isEmpty ? '发布失败' : result.message);
      }
      return result.data ?? '';
    } on DioException catch (error) {
      throw Exception(HttpClient.instance.describeError(error));
    }
  }

  /// Android OkHttp FormBody 全是 String，这里同样转成 String 再提交。
  Map<String, String> _asFormFields(Map<String, dynamic> params) {
    return <String, String>{
      for (final entry in params.entries) entry.key: '${entry.value ?? ''}',
    };
  }
}
