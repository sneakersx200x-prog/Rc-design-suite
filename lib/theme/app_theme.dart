import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

class AppTheme {
  AppTheme._();

  /// [webFonts] = false skips Google Fonts (used by tests / offline builds).
  static ThemeData build(Brightness brightness, {required bool isAr, bool webFonts = true}) {
    final AppTokens t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;

    final TextTheme base = ThemeData(brightness: brightness, useMaterial3: true).textTheme;
    TextTheme tt = base;
    if (webFonts) {
      // IBM Plex Sans Arabic ships Latin + Arabic in one family.
      try {
        tt = GoogleFonts.getTextTheme(isAr ? 'IBM Plex Sans Arabic' : 'Inter', base);
      } catch (_) {
        tt = base; // unknown family: keep the platform font
      }
    }
    tt = tt.apply(bodyColor: t.text, displayColor: t.text);

    // fromSeed + copyWith works on every stable Flutter 3.x.
    final ColorScheme scheme = ColorScheme.fromSeed(seedColor: t.inverse, brightness: brightness).copyWith(
      primary: t.inverse,
      onPrimary: t.onInverse,
      secondary: t.muted,
      onSecondary: t.onInverse,
      error: t.fail,
      onError: t.onInverse,
      surface: t.surface,
      onSurface: t.text,
      outline: t.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      textTheme: tt,
      primaryTextTheme: tt,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: t.border,
      visualDensity: VisualDensity.compact,
      extensions: <ThemeExtension<dynamic>>[t],
    );
  }
}
