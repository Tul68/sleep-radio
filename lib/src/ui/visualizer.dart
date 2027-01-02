import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../spectrum_source.dart';
import 'theme.dart';

/// The animated background layer. It owns its own ticker and repaint boundary,
/// so a 30 fps visualizer never rebuilds the station grid or the now-playing
/// bar. Everything is a pure function of the frame tick, which makes the
/// Store screenshots reproducible with [animate] set to false.
class SpectrumVisualizer extends StatefulWidget {
  const SpectrumVisualizer({
    super.key,
    required this.source,
    required this.style,
    required this.palette,
    required this.active,
    required this.seed,
    required this.animate,
    this.initialTick = 0,
  });

  final SpectrumSource source;
  final VisualizerStyle style;
  final NightPalette palette;
  final bool active;
  final int seed;
  final bool animate;
  final int initialTick;

  @override
  State<SpectrumVisualizer> createState() => _SpectrumVisualizerState();
}

class _SpectrumVisualizerState extends State<SpectrumVisualizer>
    with SingleTickerProviderStateMixin {
  late final ValueNotifier<SpectrumFrame> _frame;
  Ticker? _ticker;
  ui.FragmentShader? _shader;
  bool _shaderTried = false;
  int _lastTick = -1;

  bool get _running =>
      widget.animate && widget.active && widget.style != VisualizerStyle.off;

  SpectrumFrame _sample(int tick) => widget.source.frameAt(
        tick,
        active: widget.active && widget.style != VisualizerStyle.off,
        seed: widget.seed,
      );

  @override
  void initState() {
    super.initState();
    _frame = ValueNotifier<SpectrumFrame>(_sample(widget.initialTick));
    _syncTicker();
    _loadShader();
  }

  @override
  void didUpdateWidget(covariant SpectrumVisualizer old) {
    super.didUpdateWidget(old);
    if (old.style != widget.style ||
        old.active != widget.active ||
        old.seed != widget.seed ||
        old.source != widget.source) {
      _frame.value = _sample(_lastTick < 0 ? widget.initialTick : _lastTick);
      _syncTicker();
    }
    _loadShader();
  }

  void _syncTicker() {
    if (_running && _ticker == null) {
      _ticker = createTicker(_onTick)..start();
    } else if (!_running && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
    }
  }

  void _onTick(Duration elapsed) {
    final tick = elapsed.inMilliseconds * spectrumFps ~/ 1000;
    if (tick == _lastTick) return;
    _lastTick = tick;
    _frame.value = _sample(tick);
  }

  /// Shader is an optional flourish: the Gizlet runner may not offer a GLES3
  /// backend for runtime effects, in which case the Canvas path is the whole
  /// visualizer. Golden tests skip it entirely (animate == false).
  Future<void> _loadShader() async {
    if (_shaderTried || !widget.animate) return;
    _shaderTried = true;
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/aurora.frag');
      if (mounted) setState(() => _shader = program.fragmentShader());
    } on Object {
      // Keep the Canvas renderer; no shader asset on this host.
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.style == VisualizerStyle.off) return const SizedBox.shrink();
    return RepaintBoundary(
      child: ValueListenableBuilder<SpectrumFrame>(
        valueListenable: _frame,
        builder: (context, frame, _) => CustomPaint(
          painter: _VisualizerPainter(
            frame: frame,
            style: widget.style,
            palette: widget.palette,
            shader: widget.style == VisualizerStyle.aura ? _shader : null,
          ),
          isComplex: true,
          willChange: widget.animate,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  _VisualizerPainter({
    required this.frame,
    required this.style,
    required this.palette,
    required this.shader,
  }) {
    final a = palette.accent;
    final b = palette.cool;
    _bandPaints = List<Paint>.generate(spectrumBandCount, (i) {
      final t = i / (spectrumBandCount - 1);
      return Paint()
        ..color = Color.lerp(a, b, t)!.withValues(alpha: 0.46)
        ..style = PaintingStyle.fill;
    });
    _soft = Paint()
      ..color = a.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke;
    _dot = Paint()
      ..color = b.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    _shaderPaint = Paint()..shader = shader;
  }

  final SpectrumFrame frame;
  final VisualizerStyle style;
  final NightPalette palette;
  final ui.FragmentShader? shader;
  late final List<Paint> _bandPaints;
  late final Paint _soft;
  late final Paint _dot;
  late final Paint _shaderPaint;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case VisualizerStyle.aura:
        _paintAura(canvas, size);
      case VisualizerStyle.bars:
        _paintBars(canvas, size);
      case VisualizerStyle.orbit:
        _paintOrbit(canvas, size);
      case VisualizerStyle.off:
        break;
    }
  }

  void _paintBars(Canvas canvas, Size size) {
    final w = size.width / spectrumBandCount;
    final base = size.height * 0.94;
    final maxH = size.height * 0.62;
    for (var i = 0; i < spectrumBandCount; i++) {
      final h = maxH * frame.bands[i];
      final x = i * w + w * 0.18;
      final rrect = RRect.fromLTRBR(
        x,
        base - h,
        x + w * 0.64,
        base,
        Radius.circular(w * 0.32),
      );
      canvas.drawRRect(rrect, _bandPaints[i]);
      if (h > 2) {
        canvas.drawCircle(
          Offset(x + w * 0.32, base - h - w * 0.28),
          w * 0.16,
          _dot,
        );
      }
    }
    canvas.drawLine(
      Offset(0, base),
      Offset(size.width, base),
      _soft..strokeWidth = 1.5,
    );
  }

  void _paintAura(Canvas canvas, Size size) {
    if (shader != null) {
      // FragmentShader.setFloat addresses scalar float slots in declaration
      // order: 3 scalars, 32 array elements, then two vec4 colors.
      final s = shader!;
      var slot = 0;
      s.setFloat(slot++, size.width);
      s.setFloat(slot++, size.height);
      s.setFloat(slot++, frame.tick / spectrumFps);
      for (final band in frame.bands) {
        s.setFloat(slot++, band);
      }
      for (final c in <Color>[palette.accent, palette.cool]) {
        s.setFloat(slot++, c.r);
        s.setFloat(slot++, c.g);
        s.setFloat(slot++, c.b);
        s.setFloat(slot++, c.a);
      }
      canvas.drawRect(Offset.zero & size, _shaderPaint);
    }
    final center = Offset(size.width * 0.5, size.height * 0.72);
    final radius = math.min(size.width, size.height);
    for (var ring = 0; ring < 7; ring++) {
      final index = (ring * 4) % spectrumBandCount;
      final amp = frame.bands[index];
      final r = radius * (0.12 + ring * 0.085 + amp * 0.06);
      _soft.strokeWidth = 1.2 + amp * 7.0;
      _soft.color = (ring.isEven ? palette.accent : palette.cool)
          .withValues(alpha: 0.08 + amp * 0.24);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        math.pi * 1.05 + frame.tick * 0.0008,
        math.pi * 0.90,
        false,
        _soft,
      );
    }
    final spokes = 24;
    for (var i = 0; i < spokes; i++) {
      final amp = frame.bands[i % spectrumBandCount];
      final angle = math.pi * (1.05 + i / (spokes - 1) * 0.90);
      final r0 = radius * 0.12;
      final r1 = r0 + radius * (0.10 + amp * 0.48);
      _dot.color = palette.cool.withValues(alpha: 0.12 + amp * 0.40);
      canvas.drawLine(
        center + Offset(math.cos(angle) * r0, math.sin(angle) * r0),
        center + Offset(math.cos(angle) * r1, math.sin(angle) * r1),
        _dot..strokeWidth = 1.8,
      );
    }
    for (var haze = 0; haze < 3; haze++) {
      _soft.color = palette.accent.withValues(alpha: 0.018 + frame.energy * 0.025);
      _soft.strokeWidth = 1.0;
      canvas.drawCircle(center, radius * (0.20 + haze * 0.18), _soft);
    }
  }

  void _paintOrbit(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final radius = math.min(size.width, size.height) * 0.34;
    final turn = frame.tick * 0.006;
    for (var i = 0; i < spectrumBandCount; i++) {
      final amp = frame.bands[i];
      final angle = turn + i * (2 * math.pi / spectrumBandCount);
      final r = radius * (0.42 + amp * 0.68);
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r * 0.62);
      _bandPaints[i].color = Color.lerp(palette.accent, palette.cool,
              i / (spectrumBandCount - 1))!
          .withValues(alpha: 0.20 + amp * 0.55);
      canvas.drawCircle(p, 1.6 + amp * 5.2, _bandPaints[i]);
    }
    for (var ring = 0; ring < 3; ring++) {
      _soft.color = palette.accent.withValues(alpha: 0.06 + frame.energy * 0.10);
      _soft.strokeWidth = 1.2;
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: radius * (1.1 + ring * 0.55),
          height: radius * (0.68 + ring * 0.34),
        ),
        _soft,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter old) =>
      old.frame.tick != frame.tick ||
      old.frame.energy != frame.energy ||
      old.style != style ||
      old.palette.id != palette.id ||
      old.shader != shader;
}
