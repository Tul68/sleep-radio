import 'dart:io';

import 'storage.dart';

RadioStorage createStorage() => FileRadioStorage(Directory(_saveDir()));

String _saveDir() {
  final env = Platform.environment;
  final gizlet = env['GIZLET_SAVE_DIR'];
  if (gizlet != null && gizlet.isNotEmpty) return gizlet;
  final home = env['HOME'] ?? Directory.systemTemp.path;
  if (Platform.isMacOS) {
    return '$home/Library/Application Support/io.github.tul68.sleep-radio';
  }
  final data = env['XDG_DATA_HOME'];
  return '${data != null && data.isNotEmpty ? data : '$home/.local/share'}/sleep-radio';
}

class FileRadioStorage implements RadioStorage {
  FileRadioStorage(this.directory);

  final Directory directory;

  File _file(String key) => File('${directory.path}/$key.json');

  @override
  Future<String?> read(String key) async {
    try {
      final file = _file(key);
      return await file.exists() ? await file.readAsString() : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    await directory.create(recursive: true);
    final target = _file(key);
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(value, flush: true);
    await temp.rename(target.path);
  }
}
