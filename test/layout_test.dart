import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/radio_directory.dart';
import 'package:sleep_radio/src/search_controller.dart';
import 'package:sleep_radio/src/sleep_timer.dart';
import 'package:sleep_radio/src/strings.dart';
import 'package:sleep_radio/src/ui/shell.dart';
import 'package:sleep_radio/src/ui/theme.dart';

import 'helpers.dart';

/// The official device checklist: 640x480, 1024x768, a non-4:3 screen, and
/// 720x480. A handheld once rendered the app title as a vertical column of
/// single characters, so every size must keep the title on one line.
const sizes = <Size>[
  Size(640, 480),
  Size(720, 480),
  Size(720, 720),
  Size(1024, 768),
  Size(560, 420),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in sizes) {
    testWidgets('adapts to ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      final palette = palettes[sizes.indexOf(size) % palettes.length];
      setActivePalette(palette);
      addTearDown(() => setActivePalette(nightPalette));
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final library = RadioLibrary(MemoryStorage());
      await library.load();
      final player = RadioController(
        backend: FakeRadioBackend(),
        library: library,
      );
      final directory = RadioDirectory();
      await tester.runAsync(() => directory.load());
      final search = StationSearchController(
        directory: directory,
        library: library,
        l10n: const L10n(true),
      );
      final timer = SleepTimer();
      addTearDown(player.dispose);
      addTearDown(search.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: nightTheme(),
          home: SleepRadioShell(
            player: player,
            library: library,
            timer: timer,
            l10n: const L10n(true),
            directory: directory,
            search: search,
            clock: () => DateTime.utc(2026, 1, 1, 23, 15),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.byType(SleepRadioShell), findsOneWidget);
      final title = find.text('睡眠电台');
      expect(title, findsOneWidget);
      final box = tester.renderObject<RenderBox>(title);
      expect(box.size.height, lessThan(50),
          reason: 'app title must not wrap into a vertical column');
      expect(find.byType(GridView), findsOneWidget);
      expect(activePalette.id, palette.id);
    });
  }

  for (final overlay in [OverlayMode.menu, OverlayMode.presets]) {
    testWidgets('renders $overlay without overflow at 640x480', (tester) async {
      tester.view.physicalSize = const Size(640, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final library = RadioLibrary(MemoryStorage());
      await library.load();
      final player = RadioController(
        backend: FakeRadioBackend(),
        library: library,
      );
      final directory = RadioDirectory();
      await tester.runAsync(() => directory.load());
      final search = StationSearchController(
        directory: directory,
        library: library,
        l10n: const L10n(true),
      );
      addTearDown(player.dispose);
      addTearDown(search.dispose);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: nightTheme(),
          home: SleepRadioShell(
            player: player,
            library: library,
            timer: SleepTimer(),
            l10n: const L10n(true),
            directory: directory,
            search: search,
            clock: () => DateTime.utc(2026, 1, 1, 23, 15),
            initialOverlay: overlay,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byType(SleepRadioShell), findsOneWidget);
    });
  }
}
