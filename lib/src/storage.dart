import 'storage_io.dart'
    if (dart.library.js_interop) 'storage_web.dart'
    as backend;

/// Persists the custom station list and the last-tuned station.
abstract class RadioStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);

  static RadioStorage create() => backend.createStorage();
}
