import 'package:all_flutter0709/core/account/user_type.dart';
import 'package:all_flutter0709/core/utils/value_util.dart';
import 'package:all_flutter0709/features/topic/data/models/feeling_model.dart';

abstract final class _TopicJsonParser {
  static int parseInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static int? parseNullableInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static bool parseBoolLike(Object? value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    if (value is String) return value == '1' || value.toLowerCase() == 'true';
    return false;
  }

  static String? parseNullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

/// 动态里的一张图。
///
/// 金币照片的 [originalUrl] / [thumbnailUrl] 是公开的模糊图。
/// 原图对象名在 [coinOriginFileName]，要多少金币在 [coin]，都来自图片 JSON。
class TopicPictureModel {
  const TopicPictureModel({
    required this.originalUrl,
    required this.thumbnailUrl,
    this.width,
    this.height,
    this.videoFileName = '',
    this.videoDurationSeconds = 0,
    this.coinOriginFileName = '',
    this.coin = 0,
  });

  final String originalUrl;
  final String thumbnailUrl;
  final int? width;
  final int? height;

  /// 配对短视频或评论视频的对象名。空字符串表示普通静图。
  final String videoFileName;

  /// 大于 0 表示可拖动进度的普通视频。Live 不写时长。
  final int videoDurationSeconds;

  /// 金币照片的原图对象名。空字符串表示普通图片。
  final String coinOriginFileName;

  /// 查看这张金币照片需要的金币。0 表示未标价。
  final int coin;

  /// 图片 JSON 里带了原图对象名，按金币照片展示。
  bool get isCoinPhoto => coinOriginFileName.trim().isNotEmpty;

  /// 原图对象名对应的大图地址，不带缩略图后缀。
  String get coinOriginOriginalUrl {
    return ValueUtil.getOriginalImageUrl(coinOriginFileName.trim()) ?? '';
  }

  /// 列表格子用的原图缩略图，尺寸和普通列表图一致。
  String get coinOriginListThumbnailUrl {
    return _coinOriginThumbUrl(limitPx: 360);
  }

  /// 画廊占位用的原图缩略图。比列表更大，仍然带缩略图后缀。
  String get coinOriginThumbnailUrl {
    return _coinOriginThumbUrl(limitPx: 1280);
  }

  String _coinOriginThumbUrl({required int limitPx}) {
    final filename = coinOriginFileName.trim();
    if (filename.isEmpty) {
      return '';
    }
    return ValueUtil.getQiniuUrlByFileName(
          filename,
          limitPx: limitPx,
          max: true,
        ) ??
        '';
  }

  /// 列表上实际加载的地址。金币照片始终用 coin_origin 的缩略图，filename 只留给旧版本。
  String listImageUrl() {
    if (isCoinPhoto && coinOriginListThumbnailUrl.isNotEmpty) {
      return coinOriginListThumbnailUrl;
    }
    if (thumbnailUrl.isNotEmpty) {
      return thumbnailUrl;
    }
    return originalUrl;
  }

  /// 已解锁后进画廊用的图。大图和缩略图都换成原图对象名，不再带金币字段。
  TopicPictureModel toClearPictureModel() {
    return TopicPictureModel(
      originalUrl: coinOriginOriginalUrl,
      thumbnailUrl: coinOriginThumbnailUrl,
      width: width,
      height: height,
      videoFileName: videoFileName,
      videoDurationSeconds: videoDurationSeconds,
    );
  }

  /// 是否带 Live 短视频。
  bool get hasLive => videoFileName.trim().isNotEmpty && !isVideoClip;

  /// 评论里的普通视频：有地址，也有时长。
  bool get isVideoClip =>
      videoFileName.trim().isNotEmpty && videoDurationSeconds > 0;

  String get heroTag => '$originalUrl|$thumbnailUrl';

  factory TopicPictureModel.fromJson(Object? json) {
    if (json is String) {
      return TopicPictureModel(
        originalUrl: ValueUtil.getOriginalImageUrl(json) ?? '',
        thumbnailUrl:
            ValueUtil.getQiniuUrlByFileName(json, limitPx: 360, max: true) ??
            '',
      );
    }

    if (json is Map) {
      final filename =
          json['filename']?.toString() ??
          json['url']?.toString() ??
          json['picture']?.toString() ??
          '';
      return TopicPictureModel(
        originalUrl: ValueUtil.getOriginalImageUrl(filename) ?? '',
        thumbnailUrl:
            ValueUtil.getQiniuUrlByFileName(
              filename,
              limitPx: 360,
              max: true,
            ) ??
            '',
        width: _TopicJsonParser.parseNullableInt(json['width']),
        height: _TopicJsonParser.parseNullableInt(json['height']),
        videoFileName:
            _TopicJsonParser.parseNullableString(json['videourl']) ?? '',
        videoDurationSeconds: _TopicJsonParser.parseInt(json['duration']),
        coinOriginFileName:
            _TopicJsonParser.parseNullableString(json['coin_origin']) ?? '',
        coin: _TopicJsonParser.parseInt(json['coin']),
      );
    }

    return const TopicPictureModel(originalUrl: '', thumbnailUrl: '');
  }
}

class TopicCommentModel {
  const TopicCommentModel({
    required this.cid,
    required this.userId,
    required this.tid,
    required this.content,
    required this.userName,
    required this.toUserId,
    required this.toUserName,
    required this.likeCount,
    required this.childCount,
    required this.createTime,
    required this.pictures,
    this.avatar,
    this.toAvatar,
    this.userType = UserType.human,
    this.audioFileName = '',
    this.audioDurationSeconds = 0,
  });

  final String cid;
  final String userId;
  final String tid;
  final String content;
  final String userName;
  final String toUserId;
  final String toUserName;
  final int likeCount;
  final int childCount;
  final int createTime;
  final List<TopicPictureModel> pictures;
  final String? avatar;
  final String? toAvatar;

  /// 评论作者账号类型：0 真人 / 1 AI。
  final int userType;

  /// 是否为 AI 账号。
  bool get isAi => UserType.isAi(userType);

  bool get hasReplyTarget =>
      toUserId.isNotEmpty && toUserId != '0' && toUserName.isNotEmpty;
  final String audioFileName;
  final int audioDurationSeconds;

  bool get hasAudio => audioFileName.trim().isNotEmpty;

  String get previewContent {
    if (content.isNotEmpty) return content;
    if (hasAudio) {
      final seconds = audioDurationSeconds > 0 ? audioDurationSeconds : 1;
      return "$seconds'' 语音";
    }
    if (pictures.isNotEmpty) return '[图片]';
    return '';
  }

  factory TopicCommentModel.fromJson(Object? json) {
    if (json is! Map) {
      return const TopicCommentModel(
        cid: '',
        userId: '',
        tid: '',
        content: '',
        userName: '',
        toUserId: '',
        toUserName: '',
        likeCount: 0,
        childCount: 0,
        createTime: 0,
        pictures: <TopicPictureModel>[],
        avatar: null,
        toAvatar: null,
        userType: UserType.human,
        audioFileName: '',
        audioDurationSeconds: 0,
      );
    }

    return TopicCommentModel(
      cid: json['cid']?.toString() ?? '',
      userId: json['userid']?.toString() ?? '',
      tid: json['tid']?.toString() ?? '',
      content: _TopicJsonParser.parseNullableString(json['content']) ?? '',
      userName: json['name']?.toString() ?? '',
      toUserId: json['to_userid']?.toString() ?? '',
      toUserName: json['to_name']?.toString() ?? '',
      likeCount: _TopicJsonParser.parseInt(json['likecount']),
      childCount: _TopicJsonParser.parseInt(json['childcount']),
      createTime: _TopicJsonParser.parseInt(json['create_time']),
      pictures: TopicModel.parsePictures(json['pictures']),
      avatar: ValueUtil.getQiniuUrlByFileName(json['avatar']?.toString()),
      toAvatar: ValueUtil.getQiniuUrlByFileName(json['to_avatar']?.toString()),
      userType: UserType.parse(json['user_type']),
      audioFileName: _TopicJsonParser.parseNullableString(json['audio']) ?? '',
      audioDurationSeconds: _TopicJsonParser.parseInt(json['duration']),
    );
  }
}

class TopicModel {
  const TopicModel({
    required this.tid,
    required this.userId,
    required this.userName,
    required this.isLiked,
    required this.likeCount,
    required this.commentCount,
    this.shareCount = 0,
    this.giftValue = 0,
    this.feelingCount = 0,
    required this.createTime,
    required this.displayTime,
    required this.pictures,
    required this.comments,
    this.feelingModelList = const <FeelingModel>[],
    this.content,
    this.avatar,
    this.videoUrl,
    this.audioFileName = '',
    this.audioDurationSeconds = 0,
    this.userType = UserType.human,
    this.sort = 0,
    this.gender = 0,
    this.vip = 0,
  });

  final String tid;
  final String userId;
  final String userName;
  final bool isLiked;
  final int likeCount;
  final int commentCount;

  /// 分享次数。
  final int shareCount;

  /// 这条动态累计收到的礼物金币。
  final int giftValue;

  /// 所有表态的总次数，不只包含列表中展示的前 5 项。
  final int feelingCount;
  final int createTime;
  final String displayTime;
  final List<TopicPictureModel> pictures;
  final List<TopicCommentModel> comments;

  /// 表态。现在是写死的预览数据。
  final List<FeelingModel> feelingModelList;
  final String? content;
  final String? avatar;
  final String? videoUrl;

  /// 语音对象文件名，不含域名。
  final String audioFileName;

  /// 语音时长，秒。
  final int audioDurationSeconds;

  /// 发布者账号类型：0 真人 / 1 AI。
  final int userType;

  /// 置顶权重。0 是普通动态，大于 0 为置顶。
  final int sort;

  /// 发布者性别：1 男 / 2 女。
  final int gender;

  /// 发布者会员：0 普通 / 1 VIP / 2 SVIP。
  final int vip;

  /// 是否为 AI 账号。
  bool get isAi => UserType.isAi(userType);

  /// 是否包含可播放视频。
  bool get hasVideo {
    final url = videoUrl?.trim() ?? '';
    return url.isNotEmpty;
  }

  /// 是否带语音条。播放地址走视频 CDN，避开图片处理域名。
  bool get hasAudio => audioFileName.trim().isNotEmpty;

  /// 语音播放地址。
  String get audioUrl =>
      ValueUtil.getVideoUrlByFileName(audioFileName.trim()) ?? '';

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    final feelingModelList = _parseFeelings(json['feeling']);
    final parsedFeelingCount = _TopicJsonParser.parseInt(json['feelingcount']);
    return TopicModel(
      tid: json['tid']?.toString() ?? '',
      userId: json['userid']?.toString() ?? '',
      content: _TopicJsonParser.parseNullableString(json['content']),
      userName: json['name']?.toString() ?? 'Unknown',
      avatar: ValueUtil.getQiniuUrlByFileName(json['avatar']?.toString()),
      isLiked: _TopicJsonParser.parseBoolLike(json['like']),
      likeCount: _TopicJsonParser.parseInt(json['likecount']),
      commentCount: _TopicJsonParser.parseInt(json['commentcount']),
      shareCount: _TopicJsonParser.parseInt(json['sharecount']),
      giftValue: _TopicJsonParser.parseInt(json['giftvalue']),
      feelingCount: json.containsKey('feelingcount')
          ? parsedFeelingCount
          : feelingModelList.fold<int>(0, (sum, item) => sum + item.count),
      createTime: _TopicJsonParser.parseInt(json['create_time']),
      displayTime: _formatTime(_TopicJsonParser.parseInt(json['create_time'])),
      pictures: parsePictures(json['pictures']),
      comments: _parseComments(json['comments']),
      feelingModelList: feelingModelList,
      videoUrl: ValueUtil.getVideoUrlByFileName(
        _TopicJsonParser.parseNullableString(json['videourl']),
      ),
      audioFileName: _TopicJsonParser.parseNullableString(json['audio']) ?? '',
      audioDurationSeconds: _TopicJsonParser.parseInt(json['duration']),
      userType: UserType.parse(json['user_type']),
      sort: _TopicJsonParser.parseInt(json['sort']),
      gender: _TopicJsonParser.parseInt(json['gender']),
      vip: _TopicJsonParser.parseInt(json['vip']),
    );
  }

  TopicModel copyWith({
    String? tid,
    String? userId,
    String? userName,
    bool? isLiked,
    int? likeCount,
    int? commentCount,
    int? shareCount,
    int? giftValue,
    int? feelingCount,
    int? createTime,
    String? displayTime,
    List<TopicPictureModel>? pictures,
    List<TopicCommentModel>? comments,
    List<FeelingModel>? feelingModelList,
    String? content,
    String? avatar,
    String? videoUrl,
    String? audioFileName,
    int? audioDurationSeconds,
    int? userType,
    int? sort,
    int? gender,
    int? vip,
  }) {
    return TopicModel(
      tid: tid ?? this.tid,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      isLiked: isLiked ?? this.isLiked,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      shareCount: shareCount ?? this.shareCount,
      giftValue: giftValue ?? this.giftValue,
      feelingCount: feelingCount ?? this.feelingCount,
      createTime: createTime ?? this.createTime,
      displayTime: displayTime ?? this.displayTime,
      pictures: pictures ?? this.pictures,
      comments: comments ?? this.comments,
      feelingModelList: feelingModelList ?? this.feelingModelList,
      content: content ?? this.content,
      avatar: avatar ?? this.avatar,
      videoUrl: videoUrl ?? this.videoUrl,
      audioFileName: audioFileName ?? this.audioFileName,
      audioDurationSeconds: audioDurationSeconds ?? this.audioDurationSeconds,
      userType: userType ?? this.userType,
      sort: sort ?? this.sort,
      gender: gender ?? this.gender,
      vip: vip ?? this.vip,
    );
  }

  static List<FeelingModel> _parseFeelings(Object? json) {
    if (json is! List) {
      return const <FeelingModel>[];
    }
    return List<FeelingModel>.unmodifiable(
      json.map(FeelingModel.tryFromJson).whereType<FeelingModel>(),
    );
  }

  static String _formatTime(int? timestamp) {
    if (timestamp == null || timestamp <= 0) return '--';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  static List<TopicPictureModel> parsePictures(Object? value) {
    if (value is! List) return const <TopicPictureModel>[];

    return value
        .map((item) => TopicPictureModel.fromJson(item))
        .where(
          (item) => item.originalUrl.isNotEmpty || item.thumbnailUrl.isNotEmpty,
        )
        .toList(growable: false);
  }

  static List<TopicCommentModel> _parseComments(Object? value) {
    if (value is! List) return const <TopicCommentModel>[];

    return value
        .map((item) => TopicCommentModel.fromJson(item))
        .where((item) => item.cid.isNotEmpty)
        .toList(growable: false);
  }
}
