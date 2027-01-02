import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/backup.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/shared_dir.dart';
import 'package:sleep_radio/src/stations.dart';

import 'helpers.dart';

class MemorySharedFiles implements SharedFiles {
  final Map<String, String> data = {};
  final List<String> playlists = [];

  @override
  String? get rootLabel => 'memory';

  @override
  Future<String?> read(String relativePath) async => data[relativePath];

  @override
  Future<void> write(String relativePath, String content) async =>
      data[relativePath] = content;

  @override
  Future<List<String>> playlistTexts() async => playlists;
}

void main() {
  test('M3U parser keeps EXTINF names, valid URLs and deduplicates', () {
    final stations = BackupCodec.parseM3u('''
#EXTM3U
#EXTINF:-1 tvg-id="",Night Jazz
https://example.com/jazz.mp3
#EXTINF:-1,Bedtime Piano
https://example.com/piano.aac
https://example.com/jazz.mp3
# comment
ftp://example.com/ignored
''');
    expect(stations.length, 2);
    expect(stations[0].nameEn, 'Night Jazz');
    expect(stations[0].url, 'https://example.com/jazz.mp3');
    expect(stations[1].nameEn, 'Bedtime Piano');
    expect(stations.every((s) => s.custom), isTrue);
    expect(stations.every((s) => s.group == StationGroup.relax), isTrue);
    expect(BackupCodec.parseM3u('nothing here').length, 0);
  });

  test('backup round-trips custom stations, favorites, presets and settings',
      () async {
    final files = MemorySharedFiles();
    final first = RadioLibrary(MemoryStorage());
    await first.load();
    final station = StationCatalog.customStation(
      name: 'Night Jazz',
      url: 'https://example.com/jazz.mp3',
      group: StationGroup.relax,
    );
    await first.add(station);
    await first.toggleFavorite(station.id);
    await first.setPreset(0, station.id);
    await first.updateSettings(first.settings.copyWith(theme: 'amber'));
    final service = BackupService(first, files);
    await service.exportBackup();

    expect(files.data[backupFileName], isNotNull);
    expect(BackupCodec.decode(files.data[backupFileName]!), isNotNull);

    final second = RadioLibrary(MemoryStorage());
    await second.load();
    final added = await BackupService(second, files).importBackup();
    expect(added, 1);
    expect(second.custom.length, 1);
    expect(second.favorites.contains(station.id), isTrue);
    expect(second.presets[0], station.id);
    expect(second.settings.theme, 'amber');
  });

  test('import reports missing or malformed backups', () async {
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final files = MemorySharedFiles();
    expect(await BackupService(library, files).importBackup(), -1);
    files.data[backupFileName] = 'not json';
    expect(await BackupService(library, files).importBackup(), -1);
  });

  test('playlist import deduplicates by URL and respects the limit', () async {
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final files = MemorySharedFiles()
      ..playlists.addAll([
        '#EXTINF:-1,One\nhttps://example.com/one.mp3\n',
        '#EXTINF:-1,One again\nhttps://example.com/one.mp3\nhttps://example.com/two.mp3\n',
      ]);
    final service = BackupService(library, files);
    expect(await service.importPlaylists(), 2);
    expect(await service.importPlaylists(), 0);
    expect(library.custom.length, 2);
    expect(await service.importPlaylists(limit: 1), 0);
  });
}
