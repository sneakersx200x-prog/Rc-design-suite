import 'package:flutter/material.dart';

/// `color.op(0.12)` -> same colour with 12 % opacity (avoids deprecated withOpacity).
/// Not called `a`: since Flutter 3.27 `Color.a` is a double getter and an instance
/// member always wins over an extension member of the same name.
extension ColorOpacity on Color {
  Color op(double opacity) {
    final double o = opacity < 0 ? 0.0 : (opacity > 1 ? 1.0 : opacity);
    return withAlpha((o * 255).round());
  }
}

/// Design tokens. UI chrome is strictly black / white / grey.
/// The full colour spectrum is reserved for data (materials, charts, status).
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.hover,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.muted,
    required this.faint,
    required this.inverse,
    required this.onInverse,
    required this.blue,
    required this.violet,
    required this.pink,
    required this.rose,
    required this.orange,
    required this.amber,
    required this.lime,
    required this.green,
    required this.teal,
    required this.cyan,
    required this.warn,
  });

  final bool isDark;

  // Neutrals
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color hover;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color muted;
  final Color faint;
  final Color inverse;
  final Color onInverse;

  // Spectrum (data only)
  final Color blue;
  final Color violet;
  final Color pink;
  final Color rose;
  final Color orange;
  final Color amber;
  final Color lime;
  final Color green;
  final Color teal;
  final Color cyan;

  /// Text-safe amber used for "review" status.
  final Color warn;

  // Material aliases
  Color get concrete => isDark ? const Color(0xFFD4D4D8) : const Color(0xFF3F3F46);
  Color get steel => blue;
  Color get cement => violet;
  Color get sand => amber;
  Color get gravel => teal;
  Color get bricks => rose;

  // Status aliases
  Color get ok => green;
  Color get fail => rose;
  Color get info => blue;

  List<Color> get spectrum => <Color>[blue, violet, pink, rose, orange, amber, lime, green, teal, cyan];

  static const AppTokens dark = AppTokens(
    isDark: true,
    bg: Color(0xFF09090B),
    surface: Color(0xFF111113),
    surfaceAlt: Color(0xFF17171A),
    hover: Color(0xFF1D1D21),
    border: Color(0xFF26262B),
    borderStrong: Color(0xFF34343B),
    text: Color(0xFFFAFAFA),
    muted: Color(0xFFA1A1AA),
    faint: Color(0xFF80808A),
    inverse: Color(0xFFFAFAFA),
    onInverse: Color(0xFF09090B),
    blue: Color(0xFF5B9CFF),
    violet: Color(0xFFA78BFA),
    pink: Color(0xFFF472B6),
    rose: Color(0xFFFB7185),
    orange: Color(0xFFFB923C),
    amber: Color(0xFFFBBF24),
    lime: Color(0xFFA3E635),
    green: Color(0xFF4ADE80),
    teal: Color(0xFF2DD4BF),
    cyan: Color(0xFF38BDF8),
    warn: Color(0xFFFBBF24),
  );

  static const AppTokens light = AppTokens(
    isDark: false,
    bg: Color(0xFFF6F6F4),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFAFAF9),
    hover: Color(0xFFF1F1EF),
    border: Color(0xFFE4E4E0),
    borderStrong: Color(0xFFD0D0CA),
    text: Color(0xFF0A0A0B),
    muted: Color(0xFF5C5C63),
    faint: Color(0xFF74747C),
    inverse: Color(0xFF0A0A0B),
    onInverse: Color(0xFFFAFAFA),
    blue: Color(0xFF2563EB),
    violet: Color(0xFF7C3AED),
    pink: Color(0xFFDB2777),
    rose: Color(0xFFE11D48),
    orange: Color(0xFFEA580C),
    amber: Color(0xFFD97706),
    lime: Color(0xFF65A30D),
    green: Color(0xFF16A34A),
    teal: Color(0xFF0D9488),
    cyan: Color(0xFF0284C7),
    warn: Color(0xFFB45309),
  );

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return t < 0.5 ? this : other;
  }
}
