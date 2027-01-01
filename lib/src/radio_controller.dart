import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'radio_backend.dart';
import 'stations.dart';
import 'storage.dart';

enum PlaybackStatus { idle, connecting, playing, error }

/// User preferences persisted under GIZLET_SAVE_DIR.
class RadioSettings {
  const RadioSettings({
    this.volume = 1.0,
    this.fadeSeconds = 8,
    this.resumeLast = false,
    this.language,
  });

  final double volume;
  final int fadeSeconds;
  final bool resumeLast;
  final String? language;

  static const Object _noValue = Object();

  RadioSettings copyWith({
    double? volume,
    int? fadeSeconds,
    bool? resumeLast,
    Object? language = _noValue,
  }) =>
      RadioSettings(
        volume: (volume ?? this.volume).clamp(0.0, 1.0).toDouble(),
        fadeSeconds: fadeSeconds ?? this.fadeSeconds,
        resumeLast: resumeLast ?? this.resumeLast,
        language: identical(language, _noValue)
            ? this.language
            : language as String?,
      );

  Map<String, Object?> toJson() => {
        'volume': volume,
        'fadeSeconds': fadeSeconds,
        'resumeLast': resumeLast,
        if (language != null) 'language': language,
      };

  factory RadioSettings.fromJson(Map<String, Object?> json) => RadioSettings(
        volume: (json['volume'] as num? ?? 1.0).toDouble().clamp(0.0, 1.0),
        fadeSeconds: (json['fadeSeconds'] as num? ?? 8).toInt().clamp(1, 30).toInt(),
        resumeLast: json['resumeLast'] as bool? ?? false,
        language: json['language'] as String?,
      );
}

/// Custom stations, last-tuned station, favorites and preferences,
/// persisted under GIZLET_SAVE_DIR.
class RadioLibrary extends ChangeNotifier {
  RadioLibrary(this.storage);

  final RadioStorage storage;
  List<Station> custom = <Station>[];
  String? lastStationId;
  RadioSettings settings = const RadioSettings();
  final Set<String> favorites = <String>{};
  List<String> recent = <String>[];

  static const _customKey = 'stations';
  static const _lastKey = 'last_station';
  static const _settingsKey = 'settings';
  static const _favoritesKey = 'favorites';
  static const _recentKey = 'recent';
  static const _recentLimit = 12;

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
    settings = await _readJson(
      _settingsKey,
      (raw) => RadioSettings.fromJson(raw),
    ) ??
        const RadioSettings();
    final fav = await _readJson(_favoritesKey, (raw) => raw);
    if (fav is Map && fav['ids'] is List) {
      favorites.addAll((fav['ids'] as List).whereType<String>());
    }
    final rec = await _readJson(_recentKey, (raw) => raw);
    if (rec is Map && rec['ids'] is List) {
      recent = (rec['ids'] as List)
          .whereType<String>()
          .take(_recentLimit)
          .toList();
    }
    notifyListeners();
  }

  Future<T?> _readJson<T>(String key, T Function(Map<String, Object?>) parse) async {
    final raw = await storage.read(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) return parse(decoded);
      if (decoded is Map) {
        return parse(Map<String, Object?>.from(decoded));
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  Future<void> add(Station station) async {
    custom = [...custom, station];
    await _save();
  }

  Future<void> remove(String id) async {
    custom = custom.where((s) => s.id != id).toList();
    favorites.remove(id);
    recent.remove(id);
    if (lastStationId == id) lastStationId = null;
    await _save();
    await _writeJson(_favoritesKey, {'ids': favorites.toList()});
    await _writeJson(_recentKey, {'ids': recent});
  }

  Future<void> remember(String id) async {
    recent = [id, ...recent.where((s) => s != id)].take(_recentLimit).toList();
    await _writeJson(_recentKey, {'ids': recent});
    if (lastStationId == id) return;
    lastStationId = id;
    await storage.write(_lastKey, id);
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    if (!favorites.remove(id)) favorites.add(id);
    await _writeJson(_favoritesKey, {'ids': favorites.toList()});
    notifyListeners();
  }

  Future<void> updateSettings(RadioSettings value) async {
    settings = value;
    await _writeJson(_settingsKey, value.toJson());
    notifyListeners();
  }

  Future<void> _writeJson(String key, Map<String, Object?> value) async =>
      storage.write(key, jsonEncode(value));

  Future<void> _save() async {
    await storage.write(
      _customKey,
      jsonEncode(custom.map((s) => s.toJson()).toList()),
    );
    notifyListeners();
  }

  List<Station> stations(StationGroup group) =>
      StationCatalog.forGroup(group, custom);

  List<Station> favoriteStations() {
    final out = <Station>[];
    for (final id in favorites) {
      final station = stationById(id);
      if (station != null) out.add(station);
    }
    return out;
  }

  List<Station> recentStations() {
    final out = <Station>[];
    for (final id in recent) {
      final station = stationById(id);
      if (station != null) out.add(station);
    }
    return out;
  }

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

  /// Called once the library has loaded its persisted settings.
  void applySettings() {
    volume = library.settings.volume;
    notifyListeners();
  }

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
    unawaited(library.updateSettings(
      library.settings.copyWith(volume: volume),
    ));
  }

  Future<void> stepVolume(double delta) =>
      setVolume((volume + delta).clamp(0.0, 1.0));

  Future<void> toggleMute() async {
    muted = !muted;
    await backend.setVolume(effectiveVolume);
    notifyListeners();
  }

  /// Gentle fade-out before the sleep timer stops playback. Duration is a
  /// user preference (steps = fadeSeconds) so a light sleeper can shorten it.
  Future<void> fadeOutAndStop({int? steps}) async {
    if (!isActive || _fading) return;
    final count = (steps ?? library.settings.fadeSeconds).clamp(1, 30);
    _fading = true;
    final generation = _generation;
    final startVolume = effectiveVolume;
    for (var step = count; step >= 0; step--) {
      if (generation != _generation) return;
      await backend.setVolume(startVolume * step / count);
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
