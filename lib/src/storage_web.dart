import 'package:web/web.dart' as web;

import 'storage.dart';

RadioStorage createStorage() => _BrowserStorage();

class _BrowserStorage implements RadioStorage {
  static const _prefix = 'sleep-radio.';

  @override
  Future<String?> read(String key) async =>
      web.window.localStorage.getItem('$_prefix$key');

  @override
  Future<void> write(String key, String value) async =>
      web.window.localStorage.setItem('$_prefix$key', value);
}
