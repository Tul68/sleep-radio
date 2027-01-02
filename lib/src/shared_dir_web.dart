import 'shared_dir.dart';

SharedFiles createSharedFiles() => WebSharedFiles();

/// Browser previews have no shared directory. Keep the UI working by making
/// imports a no-op instead of throwing.
class WebSharedFiles implements SharedFiles {
  @override
  String? get rootLabel => null;

  @override
  Future<String?> read(String relativePath) async => null;

  @override
  Future<void> write(String relativePath, String content) async {}

  @override
  Future<List<String>> playlistTexts() async => <String>[];
}
