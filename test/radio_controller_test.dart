import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/stations.dart';
import 'package:sleep_radio/src/strings.dart';

import 'helpers.dart';

Station _stationWithLines() => Station(
      id: 'test-lines',
      nameZh: '测试电台',
      nameEn: 'Test Station',
      subtitleZh: '',
      subtitleEn: '',
      url: 'https://example.com/one.mp3',
      group: StationGroup.relax,
      urls: ['https://example.com/two.mp3'],
    );

void main() {
  test('library loads, persists and removes custom stations', () async {
    final storage = MemoryStorage();
    final library = RadioLibrary(storage);
    await library.load();
    expect(library.custom, isEmpty);

    final station = StationCatalog.customStation(
      name: 'Night Jazz',
      url: 'https://example.com/night.mp3',
      group: StationGroup.regular,
    );
    await library.add(station);
    await library.remember(station.id);

    final second = RadioLibrary(storage);
    await second.load();
    expect(second.custom.length, 1);
    expect(second.custom.first.name(const L10n(false)), 'Night Jazz');
    expect(second.lastStationId, station.id);

    await second.remove(station.id);
    expect(second.custom, isEmpty);
    expect(second.lastStationId, isNull);
  });

  test('tune reports playing, remembers station, and stop clears', () async {
    final backend = FakeRadioBackend();
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final controller = RadioController(backend: backend, library: library);
    addTearDown(controller.dispose);

    final station = StationCatalog.builtins.first;
    await controller.tune(station);
    expect(controller.status, PlaybackStatus.playing);
    expect(controller.current?.id, station.id);
    expect(backend.started, [station.url]);
    expect(library.lastStationId, station.id);

    await controller.stop();
    expect(controller.status, PlaybackStatus.idle);
    expect(controller.current, isNull);
    expect(backend.stops, 1);
  });

  test('a dropped stream surfaces an error only after recovery is exhausted',
      () async {
    final backend = FakeRadioBackend();
    final controller = RadioController(
      backend: backend,
      library: RadioLibrary(MemoryStorage()),
      retryDelay: (_) => Duration.zero,
    );
    addTearDown(controller.dispose);

    await controller.tune(StationCatalog.builtins.first);
    backend.failing.add(StationCatalog.builtins.first.url);
    backend.onError?.call('network unreachable');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.status, PlaybackStatus.error);
    expect(controller.error, isNotNull);
  });

  test('falls through to a backup line when the first fails', () async {
    final backend = FakeRadioBackend()
      ..failing.add('https://example.com/one.mp3');
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final controller = RadioController(
      backend: backend,
      library: library,
      retryDelay: (_) => Duration.zero,
    );
    addTearDown(controller.dispose);

    await controller.tune(_stationWithLines());
    expect(controller.status, PlaybackStatus.playing);
    expect(controller.lineCount, 2);
    expect(backend.started, [
      'https://example.com/one.mp3',
      'https://example.com/two.mp3',
    ]);
  });

  test('reports an error when every line is unreachable', () async {
    final backend = FakeRadioBackend()
      ..failing.addAll([
        'https://example.com/one.mp3',
        'https://example.com/two.mp3',
      ]);
    final controller = RadioController(
      backend: backend,
      library: RadioLibrary(MemoryStorage()),
      retryDelay: (_) => Duration.zero,
    );
    addTearDown(controller.dispose);

    await controller.tune(_stationWithLines());
    expect(controller.status, PlaybackStatus.error);
    expect(controller.error, isNotNull);
    expect(backend.started.length, 2);
  });

  test('recovers a dropped stream without leaving playing state', () async {
    final backend = FakeRadioBackend();
    final controller = RadioController(
      backend: backend,
      library: RadioLibrary(MemoryStorage()),
      retryDelay: (_) => Duration.zero,
    );
    addTearDown(controller.dispose);

    await controller.tune(_stationWithLines());
    expect(controller.status, PlaybackStatus.playing);
    backend.onError?.call('connection lost');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.status, PlaybackStatus.playing);
    expect(controller.reconnecting, isFalse);
    expect(backend.started.length, greaterThan(1));
  });

  test('volume clamp and mute affect backend volume', () async {
    final backend = FakeRadioBackend();
    final controller = RadioController(
      backend: backend,
      library: RadioLibrary(MemoryStorage()),
    );
    addTearDown(controller.dispose);

    await controller.setVolume(1.4);
    expect(controller.volume, 1.0);
    await controller.toggleMute();
    expect(controller.effectiveVolume, 0.0);
    expect(backend.volumes.last, 0.0);
    await controller.stepVolume(0.2);
    expect(controller.volume, 1.0);
    expect(controller.muted, isFalse);
  });
}
