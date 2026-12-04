import 'package:file/file.dart' hide FileSystem;
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 礼物图专用磁盘缓存，和头像、动态图分开。
///
/// 文件放在 Application Support，系统不会像临时目录那样回收。
/// 数量上限和未使用过期时间都放宽，礼物图不会被其他图片挤掉。
class GiftPictureCache {
  GiftPictureCache._();

  /// 礼物图加载时传给 CachedNetworkImage 的 cacheManager。
  static final CacheManager manager = CacheManager(
    Config(
      'giftPictureCache',
      stalePeriod: const Duration(days: 3650),
      maxNrOfCacheObjects: 2000,
      fileSystem: const _GiftPictureFileSystem(),
    ),
  );
}

/// 把礼物图写到 Application Support/giftPictureCache。
class _GiftPictureFileSystem implements FileSystem {
  const _GiftPictureFileSystem();

  static const _folderName = 'giftPictureCache';
  static const LocalFileSystem _fileSystem = LocalFileSystem();

  @override
  Future<File> createFile(String name) async {
    final directory = await _directory();
    return directory.childFile(name);
  }

  Future<Directory> _directory() async {
    final supportDir = await getApplicationSupportDirectory();
    final directory = _fileSystem.directory(
      p.join(supportDir.path, _folderName),
    );
    if (await directory.exists()) {
      return directory;
    }

    final tempDir = await getTemporaryDirectory();
    final oldDirectory = _fileSystem.directory(
      p.join(tempDir.path, _folderName),
    );
    if (await oldDirectory.exists()) {
      try {
        return await oldDirectory.rename(directory.path);
      } on FileSystemException {
        // 旧目录无法直接改名时，改为新建目录，图片会重新下载。
      }
    }
    await directory.create(recursive: true);
    return directory;
  }
}
