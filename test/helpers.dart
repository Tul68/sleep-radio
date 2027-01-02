import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:sleep_radio/src/radio_backend.dart';
import 'package:sleep_radio/src/storage.dart';

class MemoryStorage implements RadioStorage {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

class FakeRadioBackend implements RadioBackend {
  final List<String> started = [];
  final List<double> volumes = [];
  int stops = 0;
  bool disposed = false;
  ValueChanged<String>? onError;
  Completer<void>? pending;
  final Set<String> failing = <String>{};

  @override
  Future<void> start(String url, ValueChanged<String> onError) async {
    started.add(url);
    this.onError = onError;
    if (failing.contains(url)) throw Exception('stream error');
    final completer = pending;
    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<void> stop() async {
    stops++;
    onError = null;
  }

  @override
  Future<void> setVolume(double volume) async {
    volumes.add(volume);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}
