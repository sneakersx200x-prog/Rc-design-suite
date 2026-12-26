import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';

// Astruct's design system: the single source of colour, type, spacing, radius
// and elevation for every screen.
//
// The palette is the one from the brief, light and dark, with the status
// colours kept muted on purpose: amber is REVIEW, red is FAIL, and green is
// only ever used where a check itself says pass. The engineering screens keep
// their own drawing colours, because a section drawing is not a card.
//
// The existing MColors file stays as it is while the screens are moved over one
// at a time. Nothing here changes a number on a card: this layer decides how a
// value is drawn, never what it is.

@immutable
class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.brand,
    required this.accent,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.brightness,
  });

  /// The colour that reads on [brand].
  ///
  /// brand is not one colour across the palettes: it is the ice white of the
  /// dark sheet, the blue of the light one, the orange of the older palette.
  /// A control that filled itself with brand and wrote in white was therefore
  /// white on white in the dark sheet - the selected chip in the aggregate
  /// table and in the frame views were invisible, not merely faint. One
  /// question, asked of the colour itself, answers it for every palette.
  Color get onBrand => brand.computeLuminance() > 0.5
      ? const Color(0xFF0A0A09)
      : const Color(0xFFFFFFFF);

  final Color background, surface, surfaceAlt, textPrimary, textSecondary;
  final Color brand, accent, border;
  final Color success, warning, error, info;
  final Brightness brightness;

  static const light = Palette(
    background: Color(0xFFF4F6F9),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEDF1F5),
    textPrimary: Color(0xFF172436),
    textSecondary: Color(0xFF66758A),
    brand: Color(0xFF2457A6),
    accent: Color(0xFF19A7A0),
    border: Color(0xFFE2E8F0),
    success: Color(0xFF2E7D5B),
    warning: Color(0xFFB26A00),
    error: Color(0xFFB3261E),
    info: Color(0xFF2457A6),
    brightness: Brightness.light,
  );

  /// The dark palette is the black sheet, and it names its values through
  /// [MColors] rather than repeating them: the same screen read two palettes
  /// and came out navy in one and black in the other. This one is the alias -
  /// black ground, one step up for surfaces, and the accent for what is chosen.
  static const dark = Palette(
    background: MColors.black,
    surface: MColors.surfaceDeepAlt,
    surfaceAlt: MColors.surfaceDeep,
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: MColors.mutedSheet,
    brand: MColors.selection,
    accent: MColors.selection,
    border: MColors.borderDeep,
    success: Color(0xFF4CAF87),
    warning: Color(0xFFE0A44A),
    error: Color(0xFFE5645B),
    info: MColors.selection,
    brightness: Brightness.dark,
  );

  static Palette of(Brightness b) => b == Brightness.dark ? dark : light;
}

/// Spacing, in logical pixels. One scale for the whole app, so two screens
/// cannot disagree about what "a gap" is.
class Space {
  const Space._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

class Radii {
  const Radii._();
  static const double control = 8;
  static const double card = 14;
  static const double sheet = 20;
  static const double pill = 999;
}

/// Elevation is a border and a single soft shadow, never a stack of them.
class Elevation {
  const Elevation._();
  static List<BoxShadow> card(Palette p) => p.brightness == Brightness.dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0F172436),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ];
}

/// Type. Two families: one for reading, one for numbers.
///
/// Engineering values are read in columns and compared digit by digit, so every
/// numeric style carries tabular figures: a 1 and a 7 must occupy the same
/// width or a column of values stops lining up.
class Type {
  const Type._();

  static const String ui = 'Manrope';
  static const String numeric = 'Manrope';

  /// Arabic citations and labels need their own coverage; Manrope has none, and
  /// without a fallback a citation renders as a row of boxes.
  static const List<String> arabicFallback = [
    'IBMPlexSansArabic',
    'NotoSansMath',
    'NotoSansArabic',
  ];

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle display(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: ui,
    fontSize: 30,
    height: lineHeight(1.15),
    fontWeight: FontWeight.w700,
    letterSpacing: track(-0.4),
    color: p.textPrimary,
  );

  static TextStyle title(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: ui,
    fontSize: 18,
    height: lineHeight(1.25),
    fontWeight: FontWeight.w700,
    color: p.textPrimary,
  );

  static TextStyle body(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: ui,
    fontSize: 13,
    height: lineHeight(1.45),
    fontWeight: FontWeight.w500,
    color: p.textPrimary,
  );

  static TextStyle caption(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: ui,
    fontSize: 11,
    height: lineHeight(1.4),
    fontWeight: FontWeight.w500,
    color: p.textSecondary,
  );

  static TextStyle label(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: ui,
    fontSize: 10,
    height: lineHeight(1.2),
    fontWeight: FontWeight.w700,
    letterSpacing: track(1.6),
    color: p.textSecondary,
  );

  /// A value on a card: the number a designer reads first.
  static TextStyle value(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: numeric,
    fontSize: 15,
    height: lineHeight(1.2),
    fontWeight: FontWeight.w700,
    fontFeatures: tabular,
    color: p.textPrimary,
  );

  /// A value that decides something: bigger, still tabular.
  static TextStyle valueLarge(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: numeric,
    fontSize: 26,
    height: lineHeight(1.1),
    fontWeight: FontWeight.w700,
    fontFeatures: tabular,
    color: p.textPrimary,
  );

  /// A unit or a code reference beside a value: small, secondary, tabular so it
  /// does not shift the number it belongs to.
  static TextStyle unit(Palette p) => TextStyle(
    fontFamilyFallback: arabicFallback,
    fontFamily: numeric,
    fontSize: 11,
    height: lineHeight(1.2),
    fontWeight: FontWeight.w600,
    fontFeatures: tabular,
    color: p.textSecondary,
  );
}

/// The theme itself. One call per brightness, used by MaterialApp and by any
/// widget that needs the tokens without an inherited lookup.
ThemeData buildAstructTheme(Brightness brightness) {
  final p = Palette.of(brightness);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.brand,
    onPrimary: brightness == Brightness.dark ? p.background : Colors.white,
    secondary: p.accent,
    onSecondary: brightness == Brightness.dark ? p.background : Colors.white,
    error: p.error,
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    canvasColor: p.surface,
    dividerColor: p.border,
    fontFamily: Type.ui,
    fontFamilyFallback: const [
      'IBMPlexSansArabic',
      'NotoSansMath',
      'NotoSansArabic',
    ],
    textTheme: TextTheme(
      displaySmall: Type.display(p),
      titleMedium: Type.title(p),
      bodyMedium: Type.body(p),
      bodySmall: Type.caption(p),
      labelSmall: Type.label(p),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: Type.title(p),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: p.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.control),
        borderSide: BorderSide(color: p.brand, width: 1.5),
      ),
      labelStyle: Type.caption(p),
      hintStyle: Type.caption(p),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.brand,
        foregroundColor: brightness == Brightness.dark
            ? p.background
            : Colors.white,
        textStyle: Type.body(p).copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.border),
        textStyle: Type.body(p).copyWith(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.brand,
        textStyle: Type.body(p),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.textPrimary,
      unselectedLabelColor: p.textSecondary,
      indicatorColor: p.brand,
      labelStyle: Type.label(p).copyWith(color: p.textPrimary),
      unselectedLabelStyle: Type.label(p),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surfaceAlt,
      contentTextStyle: Type.body(p),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
