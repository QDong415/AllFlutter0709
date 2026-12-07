import 'dart:io';

import 'package:all_flutter0709/features/conversation/presentation/conversation_controller.dart';
import 'package:all_flutter0709/features/conversation/presentation/helpers/chat_album_pick_helper.dart';
import 'package:flutter/material.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// 聊天发送：选图、读尺寸、提交文本/图片/视频/语音。不改 UI 状态。
class ChatSendHelper {
  const ChatSendHelper();

  /// 单条文本最大字数；一个汉字 / 字母 / 表情按 1 计。输入不截断，发送时校验。
  static const int maxTextCharacterCount = 1000;

  /// 文本是否超过发送字数上限。
  static bool isTextTooLong(String text) {
    return text.characters.length > maxTextCharacterCount;
  }

  /// 从相册选择图片或视频；取消时返回 null。
  Future<ChatAlbumPick?> pickAlbumMedia(BuildContext context) {
    return const ChatAlbumPickHelper().pick(context);
  }

  /// 读取图片像素尺寸；失败时返回兜底尺寸。
  Future<Size> readImageSize(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final image = await decodeImageFromList(bytes);
      final size = Size(image.width.toDouble(), image.height.toDouble());
      image.dispose();
      return size;
    } catch (_) {
      return const Size(1080, 1439);
    }
  }

  /// 发送文本消息（带上对方昵称/头像/身份类型写入本地）。
  Future<String?> sendText({
    required ConversationController controller,
    required String conversationId,
    required String text,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    String extend = '',
    ValueChanged<String>? onBubbleInserted,
  }) {
    return controller.sendTextMessage(
      conversationId: conversationId,
      text: text,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      extend: extend,
      onBubbleInserted: onBubbleInserted,
    );
  }

  /// 发送图片消息（带上对方昵称/头像/身份类型写入本地）。
  Future<String?> sendImage({
    required ConversationController controller,
    required String conversationId,
    required File imageFile,
    required Size imageSize,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) {
    return controller.sendImageMessage(
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }

  /// 勾选实况后发图片消息。静图先落成文件，短视频在气泡出现后压缩上传。
  Future<String?> sendLiveImage({
    required ConversationController controller,
    required String conversationId,
    required AssetEntity asset,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    VoidCallback? onBubbleInserted,
  }) async {
    final imageFile = await const ChatAlbumPickHelper().imageFileOf(asset);
    if (imageFile == null) {
      throw Exception('图片读取失败');
    }
    final imageSize = await readImageSize(imageFile);
    return controller.sendLiveImageMessage(
      conversationId: conversationId,
      imageFile: imageFile,
      imageSize: imageSize,
      asset: asset,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      onBubbleInserted: onBubbleInserted,
    );
  }

  /// 发送视频消息。气泡插入后才会压缩和上传。
  Future<String?> sendVideo({
    required ConversationController controller,
    required String conversationId,
    required AssetEntity asset,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
    VoidCallback? onBubbleInserted,
  }) {
    return controller.sendVideoMessage(
      conversationId: conversationId,
      asset: asset,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
      onBubbleInserted: onBubbleInserted,
    );
  }

  /// 发送语音消息（对齐 Android filename + extend.duration/hadplay）。
  Future<String?> sendVoice({
    required ConversationController controller,
    required String conversationId,
    required File audioFile,
    required String filename,
    required int durationSeconds,
    String peerName = '',
    String peerAvatar = '',
    int peerUserType = 0,
    int peerGender = 0,
  }) {
    return controller.sendVoiceMessage(
      conversationId: conversationId,
      audioFile: audioFile,
      filename: filename,
      durationSeconds: durationSeconds,
      peerName: peerName,
      peerAvatar: peerAvatar,
      peerUserType: peerUserType,
      peerGender: peerGender,
    );
  }
}
