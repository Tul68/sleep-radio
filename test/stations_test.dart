import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/stations.dart';
import 'package:sleep_radio/src/strings.dart';

void main() {
  test('built-in stations are unique, valid HTTPS streams in both groups', () {
    final ids = <String>{};
    final urls = <String>{};
    for (final station in StationCatalog.builtins) {
      expect(ids.add(station.id), isTrue, reason: 'duplicate id ${station.id}');
      expect(urls.add(station.url), isTrue, reason: 'duplicate url ${station.url}');
      expect(StationCatalog.validateUrl(station.url), station.url);
      expect(station.nameZh, isNotEmpty);
      expect(station.nameEn, isNotEmpty);
    }
    expect(
      StationCatalog.builtins.where((s) => s.group == StationGroup.relax).length,
      greaterThanOrEqualTo(4),
    );
    expect(
      StationCatalog.builtins.where((s) => s.group == StationGroup.regular).length,
      greaterThanOrEqualTo(4),
    );
  });

  test('validates only http and https URLs with a host', () {
    expect(StationCatalog.validateUrl('  https://ice4.somafm.com/a.mp3  '),
        'https://ice4.somafm.com/a.mp3');
    expect(StationCatalog.validateUrl('http://localhost:8000/stream'), isNotNull);
    expect(StationCatalog.validateUrl('ftp://example.com/a'), isNull);
    expect(StationCatalog.validateUrl('https://'), isNull);
    expect(StationCatalog.validateUrl('not a url'), isNull);
  });

  test('custom stations serialize and restore', () {
    final station = StationCatalog.customStation(
      name: 'Late Jazz',
      url: 'https://example.com/jazz.mp3',
      group: StationGroup.relax,
    );
    final restored = Station.fromJson(station.toJson());
    expect(restored.id, station.id);
    expect(restored.name(const L10n(true)), 'Late Jazz');
    expect(restored.url, station.url);
    expect(restored.custom, isTrue);
    expect(restored.group, StationGroup.relax);
    expect(StationCatalog.forGroup(StationGroup.relax, [restored]),
        contains(restored));
  });
}
