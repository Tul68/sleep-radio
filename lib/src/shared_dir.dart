import 'shared_dir_io.dart'
    if (dart.library.js_interop) 'shared_dir_web.dart'
    as backend;

/// Public, cross-profile files under `GIZLET_SHARED_DIR`. The launcher binds
/// this directory read-write for the app; when it is absent the desktop/web
/// implementation falls back to a local directory or an empty stub.
abstract class SharedFiles {
  Future<String?> read(String relativePath);
  Future<void> write(String relativePath, String content);

  /// Contents of every `.m3u` / `.m3u8` playlist in `playlists/`.
  Future<List<String>> playlistTexts();

  String? get rootLabel;
}

SharedFiles createSharedFiles() => backend.createSharedFiles();
