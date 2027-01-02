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
    this.theme = 'night',
    this.visualizer = 'aura',
  });

  final double volume;
  final int fadeSeconds;
  final bool resumeLast;
  final String? language;
  final String theme;
  final String visualizer;

  static const Object _noValue = Object();

  RadioSettings copyWith({
    double? volume,
    int? fadeSeconds,
    bool? resumeLast,
    Object? language = _noValue,
    String? theme,
    String? visualizer,
  }) =>
      RadioSettings(
        volume: (volume ?? this.volume).clamp(0.0, 1.0).toDouble(),
        fadeSeconds: fadeSeconds ?? this.fadeSeconds,
        resumeLast: resumeLast ?? this.resumeLast,
        language: identical(language, _noValue)
            ? this.language
            : language as String?,
        theme: theme ?? this.theme,
        visualizer: visualizer ?? this.visualizer,
      );

  Map<String, Object?> toJson() => {
        'volume': volume,
        'fadeSeconds': fadeSeconds,
        'resumeLast': resumeLast,
        'theme': theme,
        'visualizer': visualizer,
        if (language != null) 'language': language,
      };

  factory RadioSettings.fromJson(Map<String, Object?> json) => RadioSettings(
        volume: (json['volume'] as num? ?? 1.0).toDouble().clamp(0.0, 1.0),
        fadeSeconds: (json['fadeSeconds'] as num? ?? 8).toInt().clamp(1, 30).toInt(),
        resumeLast: json['resumeLast'] as bool? ?? false,
        language: json['language'] as String?,
        theme: json['theme'] as String? ?? 'night',
        visualizer: json['visualizer'] as String? ?? 'aura',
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
  List<String?> presets = List<String?>.filled(6, null);

  static const _customKey = 'stations';
  static const _lastKey = 'last_station';
  static const _settingsKey = 'settings';
  static const _favoritesKey = 'favorites';
  static const _recentKey = 'recent';
  static const _presetsKey = 'presets';
  static const _recentLimit = 12;
  static const presetCount = 6;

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
    final favIds = fav?['ids'];
    if (favIds is List) {
      favorites.addAll(favIds.whereType<String>());
    }
    final rec = await _readJson(_recentKey, (raw) => raw);
    final recIds = rec?['ids'];
    if (recIds is List) {
      recent = recIds.whereType<String>().take(_recentLimit).toList();
    }
    final pre = await _readJson(_presetsKey, (raw) => raw);
    final preIds = pre?['ids'];
    if (preIds is List) {
      for (var i = 0; i < presetCount && i < preIds.length; i++) {
        final value = preIds[i];
        presets[i] = value is String && value.isNotEmpty ? value : null;
      }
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
    for (var i = 0; i < presetCount; i++) {
      if (presets[i] == id) presets[i] = null;
    }
    if (lastStationId == id) lastStationId = null;
    await _save();
    await _writeJson(_favoritesKey, {'ids': favorites.toList()});
    await _writeJson(_recentKey, {'ids': recent});
    await _writeJson(_presetsKey, {'ids': presets});
  }

  Future<void> setPreset(int index, String? id) async {
    if (index < 0 || index >= presetCount) return;
    presets[index] = id;
    await _writeJson(_presetsKey, {'ids': presets});
    notifyListeners();
  }

  /// Adds stations from a backup or playlist, deduplicating by URL and id.
  Future<int> importCustom(List<Station> incoming) async {
    final knownIds = <String>{for (final s in custom) s.id};
    final knownUrls = <String>{for (final s in custom) s.url};
    var added = 0;
    for (final station in incoming) {
      if (station.url.isEmpty ||
          StationCatalog.validateUrl(station.url) == null ||
          knownIds.contains(station.id) ||
          knownUrls.contains(station.url)) {
        continue;
      }
      custom = [...custom, station];
      knownIds.add(station.id);
      knownUrls.add(station.url);
      added++;
    }
    if (added > 0) await _save();
    return added;
  }

  /// Applies one decoded backup/restore payload without destroying settings
  /// that the payload does not contain.
  Future<void> importSnapshot({
    List<Station>? customStations,
    Iterable<String>? favoriteIds,
    List<String>? recentIds,
    RadioSettings? settingsValue,
    List<String?>? presetIds,
    String? lastId,
  }) async {
    if (customStations != null) await importCustom(customStations);
    if (favoriteIds != null) {
      favorites.addAll(favoriteIds.where((id) => stationById(id) != null));
      await _writeJson(_favoritesKey, {'ids': favorites.toList()});
    }
    if (recentIds != null) {
      recent = recentIds
          .where((id) => stationById(id) != null)
          .take(_recentLimit)
          .toList();
      await _writeJson(_recentKey, {'ids': recent});
    }
    if (presetIds != null) {
      for (var i = 0; i < presetCount && i < presetIds.length; i++) {
        final id = presetIds[i];
        presets[i] = id != null && stationById(id) != null ? id : null;
      }
      await _writeJson(_presetsKey, {'ids': presets});
    }
    if (settingsValue != null) await updateSettings(settingsValue);
    if (lastId != null && stationById(lastId) != null) {
      lastStationId = lastId;
      await storage.write(_lastKey, lastId);
    }
    notifyListeners();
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
    this.retryDelay = defaultRetryDelay,
  });

  static Duration defaultRetryDelay(int round) => Duration(seconds: round);

  final RadioBackend backend;
  final RadioLibrary library;
  final Duration Function(int round) retryDelay;

  Station? current;
  PlaybackStatus status = PlaybackStatus.idle;
  String? error;
  double volume = 1.0;
  bool muted = false;

  /// Which candidate line is being tried and how many recovery rounds ran.
  /// The now-playing bar uses these to explain what the app is doing.
  int lineIndex = 0;
  int lineCount = 1;
  int attempt = 0;
  bool reconnecting = false;

  int _generation = 0;
  bool _fading = false;
  bool _recovering = false;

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
    attempt = 0;
    reconnecting = false;
    lineIndex = 0;
    lineCount = station.candidates.length;
    await backend.setVolume(effectiveVolume);
    notifyListeners();

    final ok = await _tryLines(station, generation, 0);
    if (generation != _generation) return;
    if (ok) {
      if (remember) await library.remember(station.id);
    } else {
      status = PlaybackStatus.error;
      reconnecting = false;
      notifyListeners();
    }
  }

  /// Tries ordered stream candidates until one confirms playback. Errors
  /// after that confirmation go to [_recover] instead of ending playback.
  Future<bool> _tryLines(Station station, int generation, int startLine) async {
    final urls = station.candidates;
    lineCount = urls.length;
    String? lastError;
    for (var i = startLine; i < urls.length; i++) {
      if (generation != _generation) return false;
      lineIndex = i;
      notifyListeners();
      try {
        await backend.start(urls[i], (reason) {
          if (generation == _generation) {
            unawaited(_recover(station, generation, reason));
          }
        }).timeout(const Duration(seconds: 22));
        if (generation != _generation) return false;
        status = PlaybackStatus.playing;
        error = null;
        attempt = 0;
        reconnecting = false;
        notifyListeners();
        return true;
      } on TimeoutException {
        lastError = 'timeout';
      } on MissingPluginException {
        lastError = 'unsupported';
      } on PlatformException catch (e) {
        lastError = e.message ?? e.code;
      } catch (e) {
        lastError = e.toString();
      }
    }
    if (generation != _generation) return false;
    error = lastError ?? 'offline';
    return false;
  }

  /// A live stream dropped mid-play: keep the media session "playing" so the
  /// FN menu's background permission survives, retry the same lines with a
  /// short backoff, and only show an error when recovery is exhausted.
  Future<void> _recover(Station station, int generation, String reason) async {
    if (_recovering || _fading || generation != _generation) return;
    _recovering = true;
    try {
      for (var round = 1; round <= 2; round++) {
        if (generation != _generation || _fading) return;
        attempt = round;
        reconnecting = true;
        status = PlaybackStatus.connecting;
        error = reason;
        notifyListeners();
        await Future<void>.delayed(retryDelay(round));
        if (await _tryLines(station, generation, 0) ||
            generation != _generation) {
          return;
        }
      }
      if (generation != _generation) return;
      status = PlaybackStatus.error;
      reconnecting = false;
      notifyListeners();
    } finally {
      _recovering = false;
    }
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
    attempt = 0;
    reconnecting = false;
    lineIndex = 0;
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
