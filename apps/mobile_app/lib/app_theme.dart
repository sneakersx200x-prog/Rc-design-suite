import 'package:material_ui/material_ui.dart';

import 'design/system/tokens.dart';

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
    fontFamilyFallback: const ['NotoSansArabic'],
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.brand,
      brightness: b,
      surface: p.surface,
    ),
  );
}
