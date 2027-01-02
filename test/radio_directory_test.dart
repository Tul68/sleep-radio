import 'package:flutter_test/flutter_test.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/radio_directory.dart';
import 'package:sleep_radio/src/search_controller.dart';
import 'package:sleep_radio/src/stations.dart';
import 'package:sleep_radio/src/strings.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bundled directory loads real streams and searches', (tester) async {
    final directory = RadioDirectory();
    await tester.runAsync(() => directory.load());

    expect(directory.entries.length, greaterThanOrEqualTo(150));
    expect(directory.entries.length, lessThanOrEqualTo(180));
    expect(
      directory.entries.every((e) => e.url.startsWith('https://')),
      isTrue,
    );
    expect(
      directory.entries.where((e) => e.altUrls.isNotEmpty).length,
      greaterThan(50),
      reason: 'SomaFM entries should carry real mirror/low-bitrate backups',
    );
    expect(
      {for (final e in directory.entries) e.id}.length,
      directory.entries.length,
    );
    expect(directory.search('ambient'), isNotEmpty);
    expect(
      directory.search('wurenji').any((e) => e.nameEn == 'Drone Zone'),
      isTrue,
    );
    expect(directory.search('nothingmatcheszz'), isEmpty);
    expect(directory.search('', tag: '助眠'), isNotEmpty);
    expect(
      directory.search('', group: StationGroup.relax)
          .every((e) => e.group == StationGroup.relax),
      isTrue,
    );

    final station = directory.entries.first.toStation(StationGroup.relax);
    expect(station.custom, isTrue);
    expect(station.id, directory.entries.first.id);
    expect(station.candidates.length, greaterThan(1));
  });

  testWidgets('search controller handles keyword, tag and duplicates',
      (tester) async {
    final directory = RadioDirectory();
    await tester.runAsync(() => directory.load());
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final controller = StationSearchController(
      directory: directory,
      library: library,
      l10n: const L10n(true),
    );
    addTearDown(controller.dispose);

    controller.type('ambient');
    expect(controller.results, isNotEmpty);
    controller.cycleTag(1);
    expect(controller.tag, RadioDirectory.featuredTags.first);
    controller.onButton(GizletButton.select);
    expect(controller.region, SearchRegion.results);
    controller.clear();
    expect(controller.query, isEmpty);
    expect(controller.tag, isNull);

    await library.add(directory.entries.first.toStation(StationGroup.relax));
    expect(controller.isAdded(directory.entries.first.id), isTrue);
  });
}
