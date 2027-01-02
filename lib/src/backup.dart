import 'dart:convert';

import 'radio_controller.dart';
import 'shared_dir.dart';
import 'stations.dart';

const String backupFileName = 'backup.json';

/// Pure codec for the JSON backup and M3U playlists. No I/O here so every
/// rule can be unit tested offline.
class BackupCodec {
  const BackupCodec._();

  static String encode(RadioLibrary library) => jsonEncode({
        'schema': 1,
        'app': 'io.github.tul68.sleep-radio',
        'custom': [for (final s in library.custom) s.toJson()],
        'favorites': library.favorites.toList(),
        'recent': library.recent,
        'presets': library.presets,
        'settings': library.settings.toJson(),
        'lastStationId': library.lastStationId,
      });

  static Map<String, Object?>? decode(String raw) {
    try {
      final value = jsonDecode(raw);
      if (value is Map<String, Object?>) return value;
      if (value is Map) return Map<String, Object?>.from(value);
    } on FormatException {
      return null;
    }
    return null;
  }

  static BackupSnapshot parse(Map<String, Object?> data) => BackupSnapshot(
        custom: (data['custom'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Station.fromJson(Map<String, Object?>.from(e)))
            .where((s) => StationCatalog.validateUrl(s.url) != null)
            .toList(),
        favorites: (data['favorites'] as List? ?? const []).whereType<String>(),
        recent: (data['recent'] as List? ?? const []).whereType<String>().toList(),
        presets: (data['presets'] as List? ?? const [])
            .map((e) => e is String ? e : null)
            .take(RadioLibrary.presetCount)
            .toList(),
        settings: data['settings'] is Map
            ? RadioSettings.fromJson(
                Map<String, Object?>.from(data['settings'] as Map))
            : null,
        lastStationId: data['lastStationId'] as String?,
      );

  /// Accepts `#EXTINF` attributes, plain URL lines and `#EXTM3U` headers.
  /// Names come from the broadcaster's own list; nothing is invented here.
  static List<Station> parseM3u(String text, {int limit = 500}) {
    final out = <Station>[];
    final seen = <String>{};
    String? pendingName;
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXTINF:')) {
        final comma = line.indexOf(',');
        final name = comma >= 0 ? line.substring(comma + 1).trim() : '';
        pendingName = name.isEmpty ? null : name;
        continue;
      }
      if (line.startsWith('#')) continue;
      final url = StationCatalog.validateUrl(line);
      if (url == null || seen.contains(url)) {
        pendingName = null;
        continue;
      }
      seen.add(url);
      final name = pendingName ?? StationCatalog.uriHost(url);
      out.add(StationCatalog.customStation(
        name: name.length > 40 ? name.substring(0, 40) : name,
        url: url,
        group: StationGroup.relax,
        sequence: out.length,
      ));
      pendingName = null;
      if (out.length >= limit) break;
    }
    return out;
  }
}

class BackupSnapshot {
  const BackupSnapshot({
    required this.custom,
    required this.favorites,
    required this.recent,
    required this.presets,
    required this.settings,
    required this.lastStationId,
  });

  final List<Station> custom;
  final Iterable<String> favorites;
  final List<String> recent;
  final List<String?> presets;
  final RadioSettings? settings;
  final String? lastStationId;
}

/// Reads and writes the public backup and playlists through [SharedFiles].
class BackupService {
  const BackupService(this.library, this.files);

  final RadioLibrary library;
  final SharedFiles files;

  Future<void> exportBackup() =>
      files.write(backupFileName, BackupCodec.encode(library));

  /// Returns the number of stations restored, or -1 when no valid backup.
  Future<int> importBackup() async {
    final raw = await files.read(backupFileName);
    if (raw == null) return -1;
    final data = BackupCodec.decode(raw);
    if (data == null) return -1;
    final snapshot = BackupCodec.parse(data);
    final before = library.custom.length;
    await library.importSnapshot(
      customStations: snapshot.custom,
      favoriteIds: snapshot.favorites,
      recentIds: snapshot.recent,
      presetIds: snapshot.presets,
      settingsValue: snapshot.settings,
      lastId: snapshot.lastStationId,
    );
    return library.custom.length - before;
  }

  /// Returns the number of stations imported from shared M3U playlists.
  Future<int> importPlaylists({int limit = 500}) async {
    final texts = await files.playlistTexts();
    if (texts.isEmpty) return -1;
    final stations = <Station>[];
    for (final text in texts) {
      stations.addAll(BackupCodec.parseM3u(text, limit: limit));
    }
    return library.importCustom(stations.take(limit).toList());
  }
}
