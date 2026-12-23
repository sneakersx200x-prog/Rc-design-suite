// The app's design system, in one place.
//
// The palette comes from his mockup: deep navy for the shell, a blue accent for
// action, light cards on a pale page for the content screens. The drawing
// colours in theme.dart stay where they are, because a section drawing is not
// a card.
//
// The status colours carry meaning and are not decoration: amber is REVIEW, red
// is FAIL, and green exists only for the day the sheet itself says pass. No
// screen invents a verdict, so no screen invents a green.

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'system/tokens.dart';

class MColors {
  const MColors._();

  // Shell
  static const navy950 = Color(0xFF06121F);
  static const navy900 = Color(0xFF0A1E33);
  static const navy800 = Color(0xFF12304E);
  static const navy700 = Color(0xFF1B3F63);

  // Action
  static const blue600 = Color(0xFF1E6FF3);
  static const blue500 = Color(0xFF2F82FF);
  static const blue100 = Color(0xFFDCE9FF);

  // Content
  static const page = Color(0xFFF3F6FB);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0C1A2A);
  static const inkSoft = Color(0xFF43566B);
  static const muted = Color(0xFF6B7C90);
  static const line = Color(0xFFE2E8F1);

  // Status, in the sheet's own language
  static const review = Color(0xFFC77700);
  static const reviewSoft = Color(0xFFFFF2DC);
  static const fail = Color(0xFFC0392B);
  static const failSoft = Color(0xFFFCE7E4);
  static const pass = Color(0xFF17794B);
  static const passSoft = Color(0xFFE3F5EC);
}

/// The sheet chrome's colours in the two themes. The layout does not change
/// between them and neither does the brand: the ground, the grid and the ink
/// invert, and that is all. Every module screen draws from this one palette, so
/// a screen cannot be light on one module and dark on the next.
class SheetPalette {
  const SheetPalette({
    required this.ground,
    required this.groundTop,
    required this.groundBottom,
    required this.grid,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.mutedDeep,
    required this.hairline,
    required this.card,
    required this.fill,
    required this.brand,
    required this.review,
    required this.fail,
    required this.pass,
    required this.brightness,
  });

  final Color ground, groundTop, groundBottom, grid;
  final Color ink, inkSoft, muted, mutedDeep;
  final Color hairline, fill, brand;

  /// The raised surface a card sits on: one step off the ground in the dark
  /// theme and white on paper, so a card reads as a card in both.
  final Color card;

  /// The three status colours. They mean the same thing in both themes; in the
  /// light theme they are darkened so a verdict still reads as a verdict on
  /// paper and does not fade into the ground.
  final Color review, fail, pass;

  /// Which theme this palette is. A block drawn inside a sheet needs it to
  /// hand the design-system [Palette] the brightness it is actually painted
  /// in, rather than asking the Material theme, which can be a different one.
  final Brightness brightness;

  /// This sheet palette as the screen palette, for a block that sits inside a
  /// sheet. A widget that read the Material theme's brightness instead drew the
  /// light palette inside the dark sheet whenever the two disagreed, which is
  /// how the 3D tab came out as a white panel in a black screen in a golden
  /// that pumped the app without its theme.
  Palette get asPalette => Palette(
    background: ground,
    surface: card,
    surfaceAlt: groundTop,
    textPrimary: ink,
    textSecondary: muted,
    brand: brand,
    accent: brand,
    border: hairline,
    success: pass,
    warning: review,
    error: fail,
    info: brand,
    brightness: brightness,
  );

  static const dark = SheetPalette(
    ground: Color(0xFF06121F),
    groundTop: Color(0xFF07172A),
    groundBottom: Color(0xFF06121F),
    grid: Color(0x08FFFFFF),
    ink: Color(0xFFFFFFFF),
    inkSoft: Color(0xFFC7D4E4),
    muted: Color(0xFF7E93AA),
    mutedDeep: Color(0xFF5F7590),
    hairline: Color(0x1AFFFFFF),
    card: Color(0xFF0E1A28),
    fill: Color(0xFFFFFFFF),
    brand: Color(0xFF2F82FF),
    review: Color(0xFFC77700),
    fail: Color(0xFFC0392B),
    pass: Color(0xFF17794B),
    brightness: Brightness.dark,
  );

  /// The light blueprint: the same drawing on paper, the grid and the ink
  /// inverted, so it reads as the same sheet in daylight. Values stay the
  /// heaviest thing on the screen: ink on paper, never a grey.
  static const light = SheetPalette(
    ground: Color(0xFFF2F6FC),
    groundTop: Color(0xFFF9FBFF),
    groundBottom: Color(0xFFE7EEF8),
    grid: Color(0x140C1A2A),
    ink: Color(0xFF0B1929),
    inkSoft: Color(0xFF23384F),
    muted: Color(0xFF52667D),
    mutedDeep: Color(0xFF73849A),
    hairline: Color(0x1F0C1A2A),
    card: Color(0xFFFFFFFF),
    fill: Color(0xFF0C1A2A),
    brand: Color(0xFF1E6FF3),
    review: Color(0xFF8A5200),
    fail: Color(0xFFA62B1D),
    pass: Color(0xFF0F6B41),
    brightness: Brightness.light,
  );
}

/// The palette in force, from the project's theme setting. One place reads the
/// setting, so every screen follows it.
class Sheet {
  const Sheet._();

  /// The brightness the widget tree is actually running in, published by the
  /// app root on every build. The palette used to read only the project
  /// setting, so a screen handed a light theme still painted the dark one: the
  /// picture and the theme it claimed to be disagreed, and no test could see it
  /// because both were "right" on their own. The project setting stays the
  /// fallback for anything drawn outside the app's own tree.
  static Brightness? inTree;

  static void follow(Brightness brightness) => inTree = brightness;

  static SheetPalette get p {
    // The project's own setting is the source of truth. The brightness of the
    // widget tree was used first and it is the wrong way round: it reports what
    // MaterialApp was handed, not what the reader chose, and a widget that reads
    // the palette while the tree is mid-rebuild then paints the other theme's
    // colours - a card filled with the ground colour, an icon drawn in ink that
    // is almost the ground. Only a reader on 'system' has no answer of their own,
    // and for them the tree's brightness is the right one.
    // The tree's brightness wins whenever the app publishes one, because that
    // is the theme the pixels are actually being drawn in: the root hands
    // MaterialApp the reader's choice, so in the app the two always agree, and
    // when they are made to disagree the picture must follow the tree rather
    // than claim a theme it is not painted in. With nothing published (a widget
    // drawn outside the app's own tree) the project setting decides.
    final tree = inTree;
    final mode = AppState.instance.themeMode;
    final light = tree != null
        ? tree == Brightness.light
        : switch (mode) {
            'light' => true,
            'dark' => false,
            _ => false,
          };
    return light ? SheetPalette.light : SheetPalette.dark;
  }
}

class MTypeOnNavy {
  const MTypeOnNavy._();
  static TextStyle get title => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: Sheet.p.ink,
    height: 1.2,
  );
  static TextStyle get body => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: Sheet.p.inkSoft,
    height: 1.35,
  );
  static TextStyle get caption => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: Sheet.p.muted,
    height: 1.3,
  );
}

class MRadius {
  const MRadius._();
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 24.0;
}

class MSpace {
  const MSpace._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

class MType {
  const MType._();
  static const display = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: MColors.ink,
    height: 1.15,
  );
  static const title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: MColors.ink,
    height: 1.2,
  );
  static const heading = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: MColors.ink,
    height: 1.25,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: MColors.ink,
    height: 1.35,
  );
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: MColors.muted,
    height: 1.3,
  );
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: MColors.muted,
    height: 1.3,
  );
  static const mono = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: MColors.ink,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// The type scale for the navy sheet screens: exactly four levels, plus the
/// cell reference that sits under a value. Nothing on a sheet screen sets its
/// own size or weight; it takes one of these, so a section header looks the same
/// on the beam screen and on the pile cap screen.
class MTypeSheet {
  const MTypeSheet._();

  /// Level 1: the screen's name.
  static TextStyle get screen => TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: Sheet.p.ink,
    height: 1.15,
    letterSpacing: -0.2,
  );

  /// Level 2: a section inside the screen.
  static TextStyle get section => TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    color: Sheet.p.inkSoft,
    height: 1.2,
    letterSpacing: 2.0,
  );

  /// Level 3: an item's own name.
  static TextStyle get item => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Sheet.p.inkSoft,
    height: 1.25,
  );

  /// Level 4: a value. Tabular figures, so digits line up down a column, and the
  /// heaviest ink on the screen in both themes.
  static TextStyle get value => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: Sheet.p.ink,
    height: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// The quieter things beside a value: its unit, its cell, a state word.
  static TextStyle get unit => TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w500,
    color: Sheet.p.muted,
    height: 1.2,
  );
  static TextStyle get meta => TextStyle(
    fontSize: 8.5,
    fontWeight: FontWeight.w500,
    color: Sheet.p.mutedDeep,
    height: 1.2,
    letterSpacing: 0.7,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  static TextStyle get eyebrow => TextStyle(
    fontSize: 8.5,
    fontWeight: FontWeight.w600,
    color: Sheet.p.muted,
    height: 1.2,
    letterSpacing: 1.4,
  );
}
