import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/sleep_timer.dart';
import 'package:sleep_radio/src/stations.dart';
import 'package:sleep_radio/src/strings.dart';
import 'package:sleep_radio/src/ui/shell.dart';
import 'package:sleep_radio/src/ui/theme.dart';

import 'helpers.dart';

/// Renders the real widget tree at the Store's 1024x768 capture size.
/// Generate the PNGs with: flutter test test/screenshot_test.dart --update-goldens
void main() {
  final fixedNow = DateTime.utc(2026, 1, 1, 23, 15);

  Future<({RadioController player, RadioLibrary library})> setupPlayer(
    Station station,
  ) async {
    final library = RadioLibrary(MemoryStorage());
    await library.load();
    final player = RadioController(
      backend: FakeRadioBackend(),
      library: library,
    );
    await player.tune(station);
    return (player: player, library: library);
  }

  Future<void> render(
    WidgetTester tester, {
    required Station station,
    required StationGroup group,
    required String golden,
    SleepTimerOption timerOption = SleepTimerOption.off,
    OverlayMode overlay = OverlayMode.none,
    Duration? countdown,
  }) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final ctx = await setupPlayer(station);
    addTearDown(ctx.player.dispose);
    final timer = SleepTimer(now: () => fixedNow);
    timer.start(timerOption);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: nightTheme(),
        home: SleepRadioShell(
          player: ctx.player,
          library: ctx.library,
          timer: timer,
          l10n: const L10n(true),
          clock: () => fixedNow,
          initialGroup: group,
          initialOverlay: overlay,
          initialCountdown: countdown,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SleepRadioShell), matchesGoldenFile('../build/screenshots/$golden'));
  }

  testWidgets('relax playing with countdown', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'relax-playing.png',
      timerOption: SleepTimerOption.minutes30,
      countdown: const Duration(minutes: 24, seconds: 18),
    );
  });

  testWidgets('regular stations', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins[6],
      group: StationGroup.regular,
      golden: 'stations.png',
    );
  });

  testWidgets('sleep timer sheet', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'sleep-timer.png',
      timerOption: SleepTimerOption.minutes30,
      countdown: const Duration(minutes: 29, seconds: 58),
      overlay: OverlayMode.timer,
    );
  });

  testWidgets('custom station editor', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'add-station.png',
      overlay: OverlayMode.editor,
    );
  });
}
