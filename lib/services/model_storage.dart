import 'dart:io';

/// 模型文件的存放层。
///
/// 抽成接口是为了 widget 测试：测试里用 [MemoryModelStorage]（纯内存、零 IO），
/// 否则 flutter_test 的 fake async 里 await 真实文件 IO 会把 `pumpAndSettle` 卡死。
abstract class ModelFileStore {
  Future<void> ensureDir();

  File fileFor({required String id, required String filename});

  File partFileFor({required String id, required String filename});

  Future<int> bytesOnDisk({required String id, required String filename});

  Future<void> delete({required String id, required String filename});
}

/// 真实实现：App 沙盒里的模型目录。
///
/// 现在放在 `Documents/Models`：iOS 上会被 iCloud/iTunes 备份，后续接原生能力时
/// 要给这些文件打 `NSURLIsExcludedFromBackupKey`（模型可以重新下载，不该占用用户
/// 备份空间）。
class ModelStorage implements ModelFileStore {
  ModelStorage(this.root);

  /// 默认目录。
  ///
  /// iOS/ macOS 用沙盒里的 Documents；其它平台（桌面调试、测试）用临时目录，
  /// 避免污染系统目录。
  factory ModelStorage.defaultRoot() {
    final home = Platform.environment['HOME'];
    if (Platform.isIOS && home != null && home.isNotEmpty) {
      return ModelStorage(Directory('$home/Documents/Models'));
    }
    if (Platform.isMacOS && home != null && home.isNotEmpty) {
      return ModelStorage(Directory('$home/Documents/Steward/Models'));
    }
    return ModelStorage(Directory('${Directory.systemTemp.path}/steward-models'));
  }

  /// 模型目录。
  final Directory root;

  /// 正式文件名：`<id>-<filename>`，避免不同仓库的同名文件互相覆盖。
  @override
  File fileFor({required String id, required String filename}) =>
      File('${root.path}${Platform.pathSeparator}$id-$filename');

  /// 下载中的临时文件，完成后才改名成 [fileFor]。
  @override
  File partFileFor({required String id, required String filename}) =>
      File('${fileFor(id: id, filename: filename).path}.part');

  @override
  Future<void> ensureDir() async {
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
  }

  /// 已经下到本地的字节数（含未完成的 `.part`）。
  @override
  Future<int> bytesOnDisk({required String id, required String filename}) async {
    var bytes = 0;
    for (final f in [
      fileFor(id: id, filename: filename),
      partFileFor(id: id, filename: filename),
    ]) {
      if (await f.exists()) bytes += await f.length();
    }
    return bytes;
  }

  /// 删除模型文件和残留的分片。
  @override
  Future<void> delete({required String id, required String filename}) async {
    for (final f in [
      fileFor(id: id, filename: filename),
      partFileFor(id: id, filename: filename),
    ]) {
      if (await f.exists()) {
        await f.delete();
      }
    }
  }
}

/// 纯内存实现，只给测试用：不碰磁盘，路径仅作为标识。
class MemoryModelStorage implements ModelFileStore {
  MemoryModelStorage();

  /// key: 逻辑路径，value: 字节数。
  final Map<String, int> files = {};

  final Directory root = Directory('/memory/models');

  @override
  Future<void> ensureDir() async {}

  @override
  File fileFor({required String id, required String filename}) =>
      File('/memory/models/$id-$filename');

  @override
  File partFileFor({required String id, required String filename}) =>
      File('/memory/models/$id-$filename.part');

  @override
  Future<int> bytesOnDisk({required String id, required String filename}) async {
    final path = fileFor(id: id, filename: filename).path;
    return files[path] ?? 0;
  }

  @override
  Future<void> delete({required String id, required String filename}) async {
    files.remove(fileFor(id: id, filename: filename).path);
    files.remove(partFileFor(id: id, filename: filename).path);
  }
}
