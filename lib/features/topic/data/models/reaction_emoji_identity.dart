/// 本地表情资源的稳定标识。服务端尚未提供 ID 时，使用文件名开头的数字。
String reactionEmojiIdFromAsset(String asset) {
  final fileName = asset.split('/').last;
  final separatorIndex = fileName.indexOf('_');
  if (separatorIndex > 0) {
    return fileName.substring(0, separatorIndex);
  }
  return fileName;
}

/// 服务端尚未提供名称时，从 `66_爱心.png` 这类资源名生成展示文案。
String reactionEmojiNameFromAsset(String asset) {
  final fileName = asset.split('/').last;
  final separatorIndex = fileName.indexOf('_');
  final nameWithExtension = separatorIndex >= 0
      ? fileName.substring(separatorIndex + 1)
      : fileName;
  final extensionIndex = nameWithExtension.lastIndexOf('.');
  return extensionIndex > 0
      ? nameWithExtension.substring(0, extensionIndex)
      : nameWithExtension;
}
