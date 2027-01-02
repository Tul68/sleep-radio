import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleep_radio/src/backup.dart';
import 'package:sleep_radio/src/radio_controller.dart';
import 'package:sleep_radio/src/spectrum_source.dart';
import 'package:sleep_radio/src/ui/theme.dart';
import 'package:sleep_radio/src/ui/visualizer.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const source = ProceduralSpectrumSource();

  group('spectrum frame budget', () {
    test('keeps the embedded 32 band / 30 fps cap', () {
      expect(spectrumBandCount, 32);
      expect(spectrumFps, 30);
      expect(source.isReal, isFalse,
          reason: 'generated bands must never be reported as a real FFT');
    });

    test('frames are deterministic, normalized and silent when inactive', () {
      final a = source.frameAt(210, active: true, seed: 17);
      final b = source.frameAt(210, active: true, seed: 17);
      expect(a.bands.length, spectrumBandCount);
      expect(a.bands.toList(), b.bands.toList());
      expect(a.energy, b.energy);
      for (final band in a.bands) {
        expect(band, inInclusiveRange(0.0, 1.0));
      }
      expect(a.energy, inInclusiveRange(0.0, 1.0));
      final silent = source.frameAt(210, active: false, seed: 17);
      expect(silent.bands.every((v) => v == 0), isTrue);
      expect(silent.energy, 0);
    });

    test('station seed changes the pattern but stays stable', () {
      final a = source.frameAt(90, active: true, seed: spectrumSeed('abc'));
      final b = source.frameAt(90, active: true, seed: spectrumSeed('xyz'));
      expect(a.bands.toList(), isNot(b.bands.toList()));
      expect(spectrumSeed('abc'), spectrumSeed('abc'));
      expect(spectrumSeed(null), 0);
    });

    test('style cycle covers off and all three looks', () {
      var style = VisualizerStyle.off;
      final seen = <VisualizerStyle>{style};
      for (var i = 0; i < visualizerStyles.length; i++) {
        style = nextVisualizerStyle(style);
        seen.add(style);
      }
      expect(seen, visualizerStyles.toSet());
      expect(style, VisualizerStyle.off);
      expect(visualizerStyle('unknown'), VisualizerStyle.off);
      expect(visualizerStyle('orbit'), VisualizerStyle.orbit);
    });
  });

  group('visualizer layer', () {
    testWidgets('off removes the layer entirely', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: SpectrumVisualizer(
          source: source,
          style: VisualizerStyle.off,
          palette: nightPalette,
          active: true,
          seed: 3,
          animate: false,
        ),
      ));
      expect(find.byType(SpectrumVisualizer), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SpectrumVisualizer),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    for (final style in <VisualizerStyle>[
      VisualizerStyle.bars,
      VisualizerStyle.aura,
      VisualizerStyle.orbit,
    ]) {
      testWidgets('${style.name} renders a static golden-safe frame',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: nightTheme(),
          home: SpectrumVisualizer(
            source: source,
            style: style,
            palette: nightPalette,
            active: true,
            seed: 3,
            animate: false,
            initialTick: 210,
          ),
        ));
        expect(tester.takeException(), isNull);
        for (final type in <Type>[RepaintBoundary, CustomPaint]) {
          expect(
            find.descendant(
              of: find.byType(SpectrumVisualizer),
              matching: find.byType(type),
            ),
            findsOneWidget,
          );
        }
      });
    }
  });

  group('persisted preference', () {
    test('settings and backup round-trip the visualizer style', () async {
      final library = RadioLibrary(MemoryStorage());
      await library.load();
      expect(library.settings.visualizer, 'aura');
      await library.updateSettings(
        library.settings.copyWith(visualizer: 'orbit'),
      );
      final raw = BackupCodec.encode(library);
      final parsed = BackupCodec.parse(BackupCodec.decode(raw)!);
      expect(parsed.settings!.visualizer, 'orbit');
      expect(RadioSettings.fromJson(const RadioSettings().toJson()).visualizer,
          'aura');
    });
  });
}
