import 'package:material_ui/material_ui.dart';

import 'design/system/tokens.dart';
import 'design/tokens.dart' as sheet;

/// The app's own theme, in one place.
///
/// It lives here rather than inside the root widget because the tests need the
/// same theme the app hands MaterialApp. A golden pumped a bare MaterialApp,
/// which is light by default, so it recorded a light tree under a dark sheet:
/// the 3D tab came out a white panel in a black screen, and three defects were
/// chased that only existed in the harness. One definition, used by the app and
/// by every golden.
ThemeData appTheme(Brightness b) {
  final p = Palette.of(b);
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    // Every string the app draws is Manrope, with the Arabic face behind it.
    // Set here so a widget that forgets a style still gets the right fonts
    // rather than the platform default.
    fontFamily: 'Manrope',
    fontFamilyFallback: const [
      'IBMPlexSansArabic',
      'NotoSansMath',
      'NotoSansArabic',
    ],
    // The screen's ground comes from the sheet palette, which is where the
    // user's black lives. It used to come from Palette.background, a sixth
    // colour source: the sheet said 0x000000 and the Material scaffold painted
    // 0x111827 under it.
    scaffoldBackgroundColor: b == Brightness.dark
        ? sheet.SheetPalette.dark.ground
        : sheet.SheetPalette.light.ground,
    // Built from the palette, never seeded from it. A seed lets Material
    // derive its own tonal palette, so the app had a fourth colour source
    // nobody declared: the plan editor's PLAN tab carried an underline from
    // colorScheme, and the switch, the checkbox, the text cursor and the
    // ripple were blue in a black screen. Every role now names a palette
    // colour, and a Material widget that asks for one gets the app's.
    colorScheme: ColorScheme(
      brightness: b,
      primary: p.brand,
      onPrimary: p.background,
      secondary: p.accent,
      onSecondary: p.background,
      error: p.error,
      onError: p.background,
      surface: p.surface,
      onSurface: p.textPrimary,
      surfaceContainerHighest: p.surfaceAlt,
      onSurfaceVariant: p.textSecondary,
      outline: p.border,
      outlineVariant: p.border,
      shadow: p.background,
      scrim: p.background,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
      inversePrimary: p.accent,
    ),
  );
}
