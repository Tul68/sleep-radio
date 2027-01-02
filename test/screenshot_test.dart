import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/radio_directory.dart';
import 'package:sleep_radio/src/search_controller.dart';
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

  Future<void> loadRealFonts(WidgetTester tester) async {
    await tester.runAsync(() async {
      final inter = FontLoader('Inter');
      for (final path in [
        'assets/fonts/Inter-Regular.ttf',
        'assets/fonts/Inter-SemiBold.ttf',
      ]) {
        final data = await rootBundle.load(path);
        inter.addFont(Future<ByteData>.value(data.buffer.asByteData()));
      }
      await inter.load();

      final fallback = FontLoader('DroidSansFallback');
      final cjk = await rootBundle.load('assets/fonts/DroidSansFallbackFull.ttf');
      fallback.addFont(Future<ByteData>.value(cjk.buffer.asByteData()));
      await fallback.load();

      // Golden tests do not ship Flutter's material_fonts automatically.
      // This is the exact MaterialIcons-Regular.otf from Flutter 3.47.0's
      // material_fonts archive (see test/fonts/MaterialIcons_LICENSE.txt).
      final iconBytes = await File(
        'test/fonts/MaterialIcons-Regular.otf',
      ).readAsBytes();
      final icons = FontLoader('MaterialIcons');
      icons.addFont(Future<ByteData>.value(ByteData.sublistView(iconBytes)));
      await icons.load();
    });
  }

  Future<void> render(
    WidgetTester tester, {
    required Station station,
    required StationGroup group,
    required String golden,
    SleepTimerOption timerOption = SleepTimerOption.off,
    OverlayMode overlay = OverlayMode.none,
    Duration? countdown,
    String query = '',
    NightPalette? palette,
  }) async {
    await loadRealFonts(tester);
    setActivePalette(palette ?? nightPalette);
    addTearDown(() => setActivePalette(nightPalette));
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
    final directory = RadioDirectory();
    await tester.runAsync(() => directory.load());
    final search = StationSearchController(
      directory: directory,
      library: ctx.library,
      l10n: const L10n(true),
    );
    addTearDown(search.dispose);
    if (query.isNotEmpty) search.type(query);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: nightTheme(),
        home: SleepRadioShell(
          player: ctx.player,
          library: ctx.library,
          timer: timer,
          l10n: const L10n(true),
          directory: directory,
          search: search,
          languageLabel: '跟随系统',
          clock: () => fixedNow,
          initialGroup: group,
          initialOverlay: overlay,
          initialCountdown: countdown,
          animateVisualizer: false,
          visualizerTick: 210,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (overlay == OverlayMode.search) {
      search.open();
      await tester.pump(const Duration(milliseconds: 50));
    }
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

  testWidgets('directory search', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'search.png',
      overlay: OverlayMode.search,
      query: 'ambient',
    );
  });

  testWidgets('settings and diagnostics', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'settings.png',
      overlay: OverlayMode.settings,
    );
  });

  testWidgets('main menu', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'menu.png',
      overlay: OverlayMode.menu,
    );
  });

  testWidgets('warm amber theme', (tester) async {
    await render(
      tester,
      station: StationCatalog.builtins.first,
      group: StationGroup.relax,
      golden: 'theme-amber.png',
      palette: amberPalette,
      timerOption: SleepTimerOption.minutes30,
      countdown: const Duration(minutes: 24, seconds: 18),
    );
  });
}
