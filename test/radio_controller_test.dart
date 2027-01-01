import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/stations.dart';
import 'package:sleep_radio/src/strings.dart';

import 'helpers.dart';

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

  test('backend errors surface as PlaybackStatus.error', () async {
    final backend = FakeRadioBackend();
    final controller = RadioController(
      backend: backend,
      library: RadioLibrary(MemoryStorage()),
    );
    addTearDown(controller.dispose);

    await controller.tune(StationCatalog.builtins.first);
    backend.onError?.call('network unreachable');
    expect(controller.status, PlaybackStatus.error);
    expect(controller.error, 'network unreachable');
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
