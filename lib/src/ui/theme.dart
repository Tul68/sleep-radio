import 'package:flutter/material.dart';

/// Calm night palette shared by the icon, cover and the app itself.
abstract final class nightColors {
  static const bg = Color(0xFF0D1224);
  static const bgDeep = Color(0xFF080C1A);
  static const surface = Color(0xFF161E38);
  static const surfaceRaised = Color(0xFF1E2849);
  static const focus = Color(0xFF2B3968);
  static const border = Color(0xFF31406F);
  static const text = Color(0xFFF0F3FF);
  static const muted = Color(0xFF9CA9CE);
  static const accent = Color(0xFFF4C889);
  static const cool = Color(0xFF9BB4FF);
  static const ok = Color(0xFF7BD6B8);
  static const error = Color(0xFFFF8D94);
}

/// Fonts bundled with the app. Kept as constants so widgets without a
/// [Material] ancestor still pick up the same CJK-capable fallback chain.
const String appFontFamily = 'Inter';
const List<String> appFontFallback = ['DroidSansFallback'];

double uiScale(Size size) =>
    (size.width / 640 < size.height / 480
            ? size.width / 640
            : size.height / 480)
        .clamp(0.80, 1.60);

ThemeData nightTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: appFontFamily,
      fontFamilyFallback: appFontFallback,
      colorScheme: const ColorScheme.dark(
        primary: nightColors.accent,
        secondary: nightColors.cool,
        surface: nightColors.surface,
        onSurface: nightColors.text,
        error: nightColors.error,
      ),
      scaffoldBackgroundColor: nightColors.bg,
      focusColor: nightColors.accent,
      visualDensity: VisualDensity.compact,
    );
