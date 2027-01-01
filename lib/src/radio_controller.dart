import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'radio_backend.dart';
import 'stations.dart';
import 'storage.dart';

enum PlaybackStatus { idle, connecting, playing, error }

/// Custom stations and last-tuned station, persisted under GIZLET_SAVE_DIR.
class RadioLibrary extends ChangeNotifier {
  RadioLibrary(this.storage);

  final RadioStorage storage;
  List<Station> custom = <Station>[];
  String? lastStationId;

  static const _customKey = 'stations';
  static const _lastKey = 'last_station';

  Future<void> load() async {
    final rawCustom = await storage.read(_customKey);
    if (rawCustom != null) {
      try {
        final decoded = jsonDecode(rawCustom);
        if (decoded is List) {
          custom = decoded
              .whereType<Map<String, dynamic>>()
              .map(Station.fromJson)
              .where((s) => StationCatalog.validateUrl(s.url) != null)
              .toList();
        }
      } on FormatException {
        custom = <Station>[];
      }
    }
    lastStationId = await storage.read(_lastKey);
    notifyListeners();
  }

  Future<void> add(Station station) async {
    custom = [...custom, station];
    await _save();
  }

  Future<void> remove(String id) async {
    custom = custom.where((s) => s.id != id).toList();
    if (lastStationId == id) lastStationId = null;
    await _save();
  }

  Future<void> remember(String id) async {
    if (lastStationId == id) return;
    lastStationId = id;
    await storage.write(_lastKey, id);
    notifyListeners();
  }

  Future<void> _save() async {
    await storage.write(
      _customKey,
      jsonEncode(custom.map((s) => s.toJson()).toList()),
    );
    notifyListeners();
  }

  List<Station> stations(StationGroup group) =>
      StationCatalog.forGroup(group, custom);

  Station? stationById(String id) => StationCatalog.byId(id, custom);
}

/// Owns playback state, volume and the fade-out used by the sleep timer.
class RadioController extends ChangeNotifier {
  RadioController({
    required this.backend,
    required this.library,
  });

  final RadioBackend backend;
  final RadioLibrary library;

  Station? current;
  PlaybackStatus status = PlaybackStatus.idle;
  String? error;
  double volume = 1.0;
  bool muted = false;

  int _generation = 0;
  bool _fading = false;

  bool get isActive =>
      status == PlaybackStatus.connecting || status == PlaybackStatus.playing;
  bool get isPlaying => status == PlaybackStatus.playing;

  double get effectiveVolume => muted ? 0.0 : volume;

  Future<void> tune(Station station, {bool remember = true}) async {
    final generation = ++_generation;
    _fading = false;
    current = station;
    status = PlaybackStatus.connecting;
    error = null;
    await backend.setVolume(effectiveVolume);
    notifyListeners();

    try {
      await backend.start(station.url, (reason) {
        if (generation != _generation) return;
        status = PlaybackStatus.error;
        error = reason;
        notifyListeners();
      }).timeout(const Duration(seconds: 22));
      if (generation != _generation) return;
      status = PlaybackStatus.playing;
      error = null;
      if (remember) await library.remember(station.id);
    } on TimeoutException {
      if (generation != _generation) return;
      status = PlaybackStatus.error;
      error = 'timeout';
    } on MissingPluginException {
      if (generation != _generation) return;
      status = PlaybackStatus.error;
      error = 'unsupported';
    } on PlatformException catch (e) {
      if (generation != _generation) return;
      status = PlaybackStatus.error;
      error = e.message ?? e.code;
    } catch (e) {
      if (generation != _generation) return;
      status = PlaybackStatus.error;
      error = e.toString();
    }
    notifyListeners();
  }

  Future<void> retry() async {
    final station = current;
    if (station != null) await tune(station, remember: false);
  }

  Future<void> stop({bool clearCurrent = true}) async {
    _generation++;
    _fading = false;
    await backend.stop();
    status = PlaybackStatus.idle;
    error = null;
    if (clearCurrent) current = null;
    notifyListeners();
  }

  Future<void> setVolume(double value) async {
    volume = value.clamp(0.0, 1.0);
    if (volume > 0) muted = false;
    await backend.setVolume(effectiveVolume);
    notifyListeners();
  }

  Future<void> stepVolume(double delta) =>
      setVolume((volume + delta).clamp(0.0, 1.0));

  Future<void> toggleMute() async {
    muted = !muted;
    await backend.setVolume(effectiveVolume);
    notifyListeners();
  }

  /// Gentle 8-second fade-out before the sleep timer stops playback.
  Future<void> fadeOutAndStop({int steps = 8}) async {
    if (!isActive || _fading) return;
    _fading = true;
    final generation = _generation;
    final startVolume = effectiveVolume;
    for (var step = steps; step >= 0; step--) {
      if (generation != _generation) return;
      await backend.setVolume(startVolume * step / steps);
      if (step > 0) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    if (generation != _generation) return;
    muted = false;
    await backend.setVolume(volume);
    await stop(clearCurrent: false);
  }

  @override
  void dispose() {
    _generation++;
    backend.dispose();
    super.dispose();
  }
}
