import 'package:flutter/material.dart';

/// A complete low-light palette. The app never uses a bright theme: every
/// option is chosen for bedtime listening, from OLED black that saves power
/// to warm amber that avoids cool blue light.
class NightPalette {
  const NightPalette({
    required this.id,
    required this.bg,
    required this.bgDeep,
    required this.surface,
    required this.surfaceRaised,
    required this.focus,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.cool,
    required this.ok,
    required this.error,
  });

  final String id;
  final Color bg;
  final Color bgDeep;
  final Color surface;
  final Color surfaceRaised;
  final Color focus;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color cool;
  final Color ok;
  final Color error;
}

const nightPalette = NightPalette(
  id: 'night',
  bg: Color(0xFF0D1224),
  bgDeep: Color(0xFF080C1A),
  surface: Color(0xFF161E38),
  surfaceRaised: Color(0xFF1E2849),
  focus: Color(0xFF2B3968),
  border: Color(0xFF31406F),
  text: Color(0xFFF0F3FF),
  muted: Color(0xFF9CA9CE),
  accent: Color(0xFFF4C889),
  cool: Color(0xFF9BB4FF),
  ok: Color(0xFF7BD6B8),
  error: Color(0xFFFF8D94),
);

const oledPalette = NightPalette(
  id: 'oled',
  bg: Color(0xFF000000),
  bgDeep: Color(0xFF000000),
  surface: Color(0xFF0B0B0D),
  surfaceRaised: Color(0xFF16171B),
  focus: Color(0xFF242632),
  border: Color(0xFF343742),
  text: Color(0xFFE9EAF0),
  muted: Color(0xFF8B8FA3),
  accent: Color(0xFFE8C089),
  cool: Color(0xFF93A8E0),
  ok: Color(0xFF74CBAE),
  error: Color(0xFFF08D94),
);

const amberPalette = NightPalette(
  id: 'amber',
  bg: Color(0xFF1A120B),
  bgDeep: Color(0xFF120C07),
  surface: Color(0xFF2A1D12),
  surfaceRaised: Color(0xFF38261A),
  focus: Color(0xFF513820),
  border: Color(0xFF5E4227),
  text: Color(0xFFFBEEDC),
  muted: Color(0xFFC4A98A),
  accent: Color(0xFFFFC07A),
  cool: Color(0xFFE0B98C),
  ok: Color(0xFFA9C88B),
  error: Color(0xFFF0938D),
);

const List<NightPalette> palettes = [nightPalette, oledPalette, amberPalette];

NightPalette paletteById(String? id) => palettes.firstWhere(
      (p) => p.id == id,
      orElse: () => nightPalette,
    );

NightPalette _activePalette = nightPalette;
NightPalette get activePalette => _activePalette;

/// Called once at the root of each build, before any widget reads
/// [nightColors]. Theme changes come from persisted settings and rebuild the
/// whole [MaterialApp], so every descendant sees the same palette.
void setActivePalette(NightPalette palette) => _activePalette = palette;

/// Backwards-compatible color access: 100+ widget sites keep writing
/// `nightColors.accent` while the actual values follow the chosen theme.
abstract final class nightColors {
  static Color get bg => _activePalette.bg;
  static Color get bgDeep => _activePalette.bgDeep;
  static Color get surface => _activePalette.surface;
  static Color get surfaceRaised => _activePalette.surfaceRaised;
  static Color get focus => _activePalette.focus;
  static Color get border => _activePalette.border;
  static Color get text => _activePalette.text;
  static Color get muted => _activePalette.muted;
  static Color get accent => _activePalette.accent;
  static Color get cool => _activePalette.cool;
  static Color get ok => _activePalette.ok;
  static Color get error => _activePalette.error;
}

/// Fonts bundled with the app. Kept as constants so widgets without a
/// [Material] ancestor still pick up the same CJK-capable fallback chain.
const String appFontFamily = 'Inter';
const List<String> appFontFallback = ['DroidSansFallback'];

/// Continuous relative sizing, derived from the *actual* window size.
/// The clamp only prevents unreadably small or comically large text; the
/// layout itself is driven by [LayoutMetrics] breakpoints.
double uiScale(Size size) =>
    (size.width / 640 < size.height / 480
            ? size.width / 640
            : size.height / 480)
        .clamp(0.65, 1.60);

/// Layout decisions for whatever screen or desktop window Flutter gets.
/// One package runs on 640x480, 720x480, 720x720, 1024x768 and resized
/// windows, so nothing may assume a fixed resolution or 4:3 shape.
class LayoutMetrics {
  LayoutMetrics(Size size)
      : width = size.width,
        height = size.height,
        scale = uiScale(size);

  final double width;
  final double height;
  final double scale;

  /// Put the tab chips on their own row when the header would squeeze the
  /// app title into a vertical column of single characters.
  bool get stackedHeader => width < 560 * scale;

  /// Enough room for a two-column station grid.
  bool get twoColumn => width >= 880 * scale;

  /// Short key hints on narrow screens.
  bool get compactHint => width < 520 * scale;

  /// Tight vertical space: smaller paddings and hint row.
  bool get shortScreen => height < 420 * scale;
}

ThemeData nightTheme() {
  final c = _activePalette;
  return ThemeData(
    useMaterial3: true,
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    colorScheme: ColorScheme.dark(
      primary: c.accent,
      secondary: c.cool,
      surface: c.surface,
      onSurface: c.text,
      error: c.error,
    ),
    scaffoldBackgroundColor: c.bg,
    focusColor: c.accent,
    visualDensity: VisualDensity.compact,
  );
}
