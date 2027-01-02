import 'dart:math' as math;
import 'dart:typed_data';

/// Band count and frame cap for every visualizer. 32 bands at 30 fps is the
/// embedded budget: ChunLei-FM ships 16 real bands at 30 fps and cava suggests
/// 16 bars / 30 fps on small ARM boards. Both keep the FFT off the UI thread.
const int spectrumBandCount = 32;
const int spectrumFps = 30;

/// Where rendered bands come from. The visualizer never reads audio itself:
/// [SpectrumSource] is the seam that lets a later native FFT implementation
/// replace the generated one without touching the UI, settings or tests.
abstract class SpectrumSource {
  const SpectrumSource();

  /// True when bands are real FFT magnitudes, false for audio-responsive
  /// animation. Shown verbatim in the diagnostics sheet, so the app never
  /// claims a real spectrum it does not have.
  bool get isReal;

  /// Returns the frame for a 30 fps [tick]. Implementations must be pure for a
  /// given (tick, active, seed) so golden screenshots are reproducible.
  /// A native source would return the most recent frame pushed over FFI.
  SpectrumFrame frameAt(int tick, {required bool active, required int seed});

  void dispose() {}
}

/// One frame of 32 normalized (0..1) bands.
class SpectrumFrame {
  SpectrumFrame(this.bands, {required this.tick, required this.energy});

  final Float32List bands;
  final int tick;
  final double energy;

  factory SpectrumFrame.silent(int tick) => SpectrumFrame(
        Float32List(spectrumBandCount),
        tick: tick,
        energy: 0,
      );
}

/// Deterministic audio-responsive bands. No [Random], no allocations per
/// frame beyond the one [Float32List], and no audio thread: the whole thing is
/// a handful of sin() calls per 33 ms tick. Driven by playback state plus a
/// per-station seed, so switching stations visibly changes the pattern.
class ProceduralSpectrumSource extends SpectrumSource {
  const ProceduralSpectrumSource();

  @override
  bool get isReal => false;

  @override
  SpectrumFrame frameAt(int tick, {required bool active, required int seed}) {
    if (!active) return SpectrumFrame.silent(tick);
    final t = tick / spectrumFps;
    final phase = seed * 0.37;
    final pulse = 0.5 + 0.5 * math.sin(t * 2.0 + phase * 0.5);
    final bands = Float32List(spectrumBandCount);
    var sum = 0.0;
    for (var i = 0; i < spectrumBandCount; i++) {
      final f = i / (spectrumBandCount - 1);
      final drift = math.sin(t * (1.6 + f * 2.2) + phase + i * 0.55);
      final swell = math.sin(t * (0.7 + f * 0.9) - phase * 0.6 + i * 0.21);
      final detail = math.sin(t * 3.1 + f * 9.0 + phase);
      final envelope = (1.0 - f * 0.72) * (0.62 + 0.38 * pulse);
      final value =
          (0.42 + 0.26 * drift + 0.18 * swell + 0.14 * detail) * envelope;
      final band = (value * (0.85 + 0.15 * pulse)).clamp(0.0, 1.0).toDouble();
      bands[i] = band;
      sum += band;
    }
    return SpectrumFrame(
      bands,
      tick: tick,
      energy: (sum / spectrumBandCount).clamp(0.0, 1.0).toDouble(),
    );
  }
}

/// Visualizer looks. One id is persisted in settings.json; 'off' turns the
/// layer off entirely (zero CPU/GPU cost), matching CloudLite's valve trick.
enum VisualizerStyle { off, bars, aura, orbit }

VisualizerStyle visualizerStyle(String? id) => switch (id) {
      'bars' => VisualizerStyle.bars,
      'aura' => VisualizerStyle.aura,
      'orbit' => VisualizerStyle.orbit,
      _ => VisualizerStyle.off,
    };

const List<VisualizerStyle> visualizerStyles = VisualizerStyle.values;

VisualizerStyle nextVisualizerStyle(VisualizerStyle style) =>
    visualizerStyles[(style.index + 1) % visualizerStyles.length];

/// Stable seed for a station so a given station always animates the same way.
int spectrumSeed(String? stationId) {
  if (stationId == null || stationId.isEmpty) return 0;
  var hash = 0;
  for (final unit in stationId.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return hash % 997;
}
