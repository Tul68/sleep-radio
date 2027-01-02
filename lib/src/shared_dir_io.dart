import 'dart:io';

import 'shared_dir.dart';

SharedFiles createSharedFiles() => FileSharedFiles();

/// Uses `GIZLET_SHARED_DIR` (or the save directory as the official fallback).
/// exFAT shared content has no reliable POSIX permissions or symlinks, so all
/// paths are plain relative components and every read tolerates missing files.
class FileSharedFiles implements SharedFiles {
  Directory get _root {
    final env = Platform.environment;
    for (final key in ['GIZLET_SHARED_DIR', 'GIZLET_SAVE_DIR']) {
      final value = env[key];
      if (value != null && value.isNotEmpty) return Directory(value);
    }
    final home = env['HOME'] ?? Directory.systemTemp.path;
    return Directory('$home/.local/share/sleep-radio');
  }

  File _file(String relativePath) {
    final clean = relativePath.split('/')
      ..removeWhere((part) => part.isEmpty || part == '.' || part == '..');
    return File('${_root.path}/${clean.join('/')}');
  }

  @override
  String? get rootLabel => _root.path;

  @override
  Future<String?> read(String relativePath) async {
    try {
      final file = _file(relativePath);
      return await file.exists() ? await file.readAsString() : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(String relativePath, String content) async {
    final file = _file(relativePath);
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(content, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<List<String>> playlistTexts() async {
    final out = <String>[];
    try {
      final dir = Directory('${_root.path}/playlists');
      if (!await dir.exists()) return out;
      await for (final entity in dir.list()) {
        if (out.length >= 20) break;
        if (entity is! File) continue;
        final name = entity.path.toLowerCase();
        if (!name.endsWith('.m3u') && !name.endsWith('.m3u8')) continue;
        try {
          final text = await entity.readAsString();
          if (text.length <= 200000) out.add(text);
        } on FileSystemException {
          continue;
        } on FormatException {
          continue;
        }
      }
    } on FileSystemException {
      return out;
    }
    return out;
  }
}
