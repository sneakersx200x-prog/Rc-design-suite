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
import '../l10n.dart';
import '../design/tokens.dart';

import 'system/tokens.dart';

/// Two palettes in one class, and that is the thing to know about it.
///
/// Everything down to [line] is the CONTENT palette - a pale page and a white
/// card - and everything from [black] to [mutedSheet] is the SHEET palette,
/// the black drawing ground. Neither is theme-aware: a value here is the same
/// colour in both themes. They sit together while the screens are moved over
/// one at a time, and nothing new should read a colour from here.
///
/// The theme-aware surface is `Palette.of(brightness)` in `system/tokens.dart`
/// (`Palette.light` / `Palette.dark`), which is what `appTheme(b)` builds from,
/// and `SheetPalette.dark|light|cad` for a drawing ground. A widget that needs
/// to look right in both themes asks one of those, never this class - a card
/// that painted [card] here was white in the dark theme.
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

  // What the user picked, and nothing else.
  //
  // The user chose this accent himself (24 Dec): white on a black ground. It is
  // for the selected thing - the open tab, the chosen row, the field under the
  // cursor - and for nothing else. A blue that meant "selected" in one screen
  // and "this is a suggestion" in the next made the reader look for a selection
  // that was not there.
  static const selection = Color(0xFFF2F2EE);
  static const onSelection = Color(0xFF000000);

  /// The ground of a drawing space: absolute black, the user's own word for
  /// it. A dark grey is not black on an OLED screen - it reads as grey.
  static const black = Color(0xFF000000);

  /// One step above the drawing ground, for the chrome that sits around it.
  /// The canvas is the deepest level on the screen; the bars above it are a
  /// step up so the eye can tell where the sheet ends.
  static const surfaceDeep = Color(0xFF0D0D0C);
  static const surfaceDeepAlt = Color(0xFF141413);
  static const borderDeep = Color(0xFF2A2A26);

  /// The sheet's secondary ink, for the design-system palette that aliases it.
  static const mutedSheet = Color(0xFF9C9C9C);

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

  /// Steel.
  ///
  /// Its own colour, not the brand and not the accent: a bar means "this is
  /// steel", and tying it to the app's identity would repaint every bar the day
  /// the identity changes. Light enough to hold on a black sheet, and darker on
  /// paper so a bar is not a pale line on white. Two brightnesses, one meaning,
  /// declared here so no painter carries a copy.
  static const rebar = SheetPalette.rebarInk;
  static const rebarOnPaper = SheetPalette.rebarOnPaperInk;

  /// The link round the bar. Not the bar's blue, and not in the yellow family:
  /// yellow is the app's REVIEW, and a colour that carries a meaning cannot be
  /// spent on decoration. A dark teal is told from the bar by hue and from a
  /// verdict by being neither green, amber nor red.
  /// The link takes the drawing's own grey line, declared once in
  /// SheetPalette: the colour belongs to the bar, the link is detail, and a
  /// second teal here was a seventh definition of a colour the app already had.
  static const stirrup = SheetPalette.linkInk;
  static const stirrupOnPaper = SheetPalette.linkInk;

  /// The concrete the steel sits in: a quiet mass, and the face line that is
  /// the heaviest line on the drawing.
  ///
  /// Neutral, with no cast at all. A grey that leans blue reads as navy on a
  /// black sheet, which is the thing every screen is being moved away from.
  static const concrete = SheetPalette.concreteInk;
  static const concreteEdge = SheetPalette.concreteEdgeInk;

  /// The cover face and the dimension ink.
  static const coverFace = Color(0xFF7E93A8);
  static const dimension = Color(0xFFB9C7D4);

  // One colour per element type, and nowhere else.
  //
  // Tuned for absolute black: saturation at 80% of the old set and the
  // difference between elements carried in lightness rather than in loudness.
  // The cap gold moved from #C9A227 to #D2B36A on purpose: the old gold sat ten
  // degrees from the review yellow, and a symbol must not read as a state.
  //
  // Every module drew in the same blue: a slab tile, a beam tile and a footing
  // tile were the same colour, and the only thing that told them apart was the
  // word under the icon. These are hues the app did not have, kept away from
  // the three status colours on purpose - a slab is not a verdict, and a screen
  // that paints a slab amber makes the reader look for what failed.
  static const _elementDark = <String, Color>{
    'slab': Color(0xFF65C3B6),
    'beam': Color(0xFF88AEDD),
    'column': Color(0xFF8B71D6),
    'footing': Color(0xFFD57C9D),
    'wall': Color(0xFF8499AE),
    'stair': Color(0xFF98CDE1),
    'cap': Color(0xFFD2B36A),
    'combined': Color(0xFFD6A57B),
    'schedule': Color(0xFF93B7C8),
    'other': Color(0xFF8B99A7),
  };

  static const _elementLight = <String, Color>{
    'slab': Color(0xFF0E8C7C),
    'beam': Color(0xFF1E6FF3),
    'column': Color(0xFF6B4FD1),
    'footing': Color(0xFFB23A64),
    'wall': Color(0xFF4E6478),
    'stair': Color(0xFF14708F),
    'cap': Color(0xFF8A6E12),
    'combined': Color(0xFF9A5620),
    'schedule': Color(0xFF356C84),
    'other': Color(0xFF5D6B7A),
  };

  /// The colour of an element type in the theme it is drawn in.
  static Color element(String kind, Brightness brightness) =>
      (brightness == Brightness.dark ? _elementDark : _elementLight)[kind] ??
      (brightness == Brightness.dark ? _elementDark : _elementLight)['other']!;

  /// The element a bar-schedule code belongs to: S, X, C, F, W, ST, PC, CF.
  static String elementOfCode(String code) {
    final c = code.trim().toUpperCase();
    if (c.startsWith('CF')) return 'combined';
    if (c.startsWith('PC')) return 'cap';
    if (c.startsWith('ST')) return 'stair';
    return switch (c.isEmpty ? '' : c[0]) {
      'S' => 'slab',
      'X' || 'B' => 'beam',
      'C' => 'column',
      'F' => 'footing',
      'W' => 'wall',
      _ => 'other',
    };
  }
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
    required this.rebar,
    required this.review,
    required this.fail,
    required this.pass,
    required this.open,
    required this.label,
    required this.online,
    required this.diagramMoment,
    required this.diagramShear,
    required this.diagramAxial,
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

  final Color ground, groundTop, groundBottom, grid;
  final Color ink, inkSoft, muted, mutedDeep;
  final Color hairline, fill, brand;

  /// The longitudinal steel: the one colour a bar is drawn in.
  ///
  /// Ice blue, and it belongs to the bar alone - a link and a dimension line are
  /// grey, so a reader counts bars by the colour and not by the shape. It sits
  /// clear of the three chart colours the diagrams use (moment, shear, axial),
  /// which are all duller and further from cyan.
  final Color rebar;

  /// The raised surface a card sits on: one step off the ground in the dark
  /// theme and white on paper, so a card reads as a card in both.
  final Color card;

  /// The three status colours. They mean the same thing in both themes; in the
  /// light theme they are darkened so a verdict still reads as a verdict on
  /// paper and does not fade into the ground.
  final Color review, fail, pass;

  /// The fourth state: a value the engine computed but whose reference has not
  /// been read yet, and a value the inputs have not reached at all. It is not a
  /// verdict, so it is not green, amber or red: it is the blue-grey of a thing
  /// that is waiting.
  ///
  /// Declared here rather than in a screen, because a colour that means "not
  /// decided yet" appearing in three screens in three greys is the reader
  /// being told three different things about the same state.
  final Color open;

  /// The small print on the sheet: the line under the button on the first
  /// screen. One step above [mutedDeep] and one below [muted], so a caption is
  /// readable without competing with the name above it.
  final Color label;

  /// The dot that says the app works with no connection. It is the one green on
  /// the first screen, and it is a state, not decoration.
  final Color online;

  /// The three diagram colours: bending moment, shear and axial force. They are
  /// one set for every drawing in the app - the frame, the influence line, the
  /// continuous beam and the internal-forces screen - so a reader learns the
  /// code once.
  ///
  /// Chosen to stay apart from the status colours on purpose: a green moment
  /// diagram reads as a passing check, and a red one as a failing one. None of
  /// the three is green, red or amber, and each carries a different stroke as
  /// well as a different hue, because colour alone is not enough for every
  /// reader: the moment is a solid line, the shear dashed, the axial dotted.
  final Color diagramMoment, diagramShear, diagramAxial;

  /// Which theme this palette is. A block drawn inside a sheet needs it to
  /// hand the design-system [Palette] the brightness it is actually painted
  /// in, rather than asking the Material theme, which can be a different one.
  final Brightness brightness;

  /// The drawing sheet, black: the plan editor's own canvas, the way a drawing
  /// space looks in the CAD he already uses. Not a dark theme - a drawing
  /// ground - so the lines are bright on it and nothing is black on black.
  static const SheetPalette cad = SheetPalette(
    ground: Color(0xFF000000),
    groundTop: Color(0xFF0D0D0C),
    groundBottom: Color(0xFF0D0D0C),
    grid: Color(0xFF242424),
    ink: Color(0xFFF4F4F4),
    inkSoft: Color(0xFFD6D6D6),
    muted: Color(0xFF9C9C9C),
    mutedDeep: Color(0xFF7C7C7C),
    hairline: Color(0xFF2A2A26),
    card: Color(0xFF141413),
    fill: Color(0xFFFFFFFF),
    brand: Color(0xFFFF9A4D),
    review: Color(0xFFFFC24B),
    fail: Color(0xFFFF6B6B),
    pass: Color(0xFF4CD97B),
    rebar: Color(0xFF9FE0F0),
    open: Color(0xFF8C93A8),
    label: Color(0xFF9C9C98),
    online: Color(0xFF4CD97B),
    diagramMoment: Color(0xFF7CB0FF),
    diagramShear: Color(0xFFD96FAD),
    diagramAxial: Color(0xFFEFCB55),
    brightness: Brightness.dark,
  );

  /// The palette in force where [context] is drawn: the only reader of the
  /// palette in the app.
  ///
  /// A widget drawn outside the app's own tree (a bare golden, a painter built
  /// by a unit test) has no scope above it and gets the dark palette, which is
  /// the app's default theme.
  static SheetPalette of(BuildContext context) {
    final scope = SheetScope.maybeOf(context);
    // No scope is a bug in the caller, and it used to be a silent one.
    //
    // The fallback is [dark] whatever the page is drawn in, so a sheet built
    // outside a [SheetScope] on a light page draws near-white ink on a white
    // card: the text is there, the card is there, and nothing is readable. A
    // golden of exactly that passed, because a golden does not know what it is
    // supposed to look like. The app installs the scope once, above every
    // screen (main.dart); a harness that pumps a sheet has to do the same, and
    // this assert is how it finds out.
    assert(
      scope != null,
      'SheetPalette.of found no SheetScope above this widget. The palette is '
      'read from a SheetScope, not from the Material theme: without one this '
      'falls back to the dark palette, and a sheet on a light page comes out '
      'white on white. Wrap the tree in SheetScope(palette: ...) - test/'
      'app_frame.dart has the helper the other tests use.',
    );
    return scope ?? dark;
  }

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

  /// The dark sheet, in the colours the user chose on 24 Dec: an absolute
  /// black ground, a white accent, and nothing blue.
  ///
  /// Twenty files read this palette, and every one of them was navy - 0x06121F
  /// measured off the corner of the beam screen, pixel by pixel, after the
  /// token had already been changed somewhere else. The ground is the ground:
  /// it is zero here, so it is zero on the screen.

  /// The bar colour, declared once for the whole app. On a black sheet it is
  /// the ice blue the drawing was asked for; on paper it is the same hue deep
  /// enough to read, because a pale cyan on white is not a bar, it is a gap.
  static const Color linkInk = Color(0xFF9AA3AC);
  static const Color concreteInk = Color(0xFF2E2E2C);
  static const Color concreteEdgeInk = Color(0xFFD5D3CD);
  static const Color rebarInk = Color(0xFF9FE0F0);
  static const Color rebarOnPaperInk = Color(0xFF2C8CA6);

  /// The dark sheet, in the palette of his own design (branch
  /// design/his-dashboard, lib/theme/tokens.dart, read from the file and not
  /// from a picture): zinc neutrals and the ten-colour spectrum for data.
  ///
  /// The values are his hexes, unchanged. The names are the ones this app
  /// already reads, because twenty files read them and a rename is a second
  /// change inside a colour change.
  static const dark = SheetPalette(
    ground: Color(0xFF09090B),
    groundTop: Color(0xFF111113),
    groundBottom: Color(0xFF09090B),
    grid: Color(0xFF26262B),
    ink: Color(0xFFFAFAFA),
    inkSoft: Color(0xFFA1A1AA),
    muted: Color(0xFFA1A1AA),
    mutedDeep: Color(0xFF80808A),
    hairline: Color(0xFF26262B),
    card: Color(0xFF111113),
    fill: Color(0xFF17171A),
    brand: Color(0xFF5B9CFF),
    review: Color(0xFFFBBF24),
    fail: Color(0xFFFB7185),
    pass: Color(0xFF4ADE80),
    open: Color(0xFF80808A),
    label: Color(0xFF80808A),
    online: Color(0xFF4ADE80),
    rebar: Color(0xFF38BDF8),
    diagramMoment: Color(0xFF5B9CFF),
    diagramShear: Color(0xFFA78BFA),
    diagramAxial: Color(0xFF2DD4BF),
    brightness: Brightness.dark,
  );

  /// The light blueprint: the same drawing on paper, the grid and the ink
  /// inverted, so it reads as the same sheet in daylight. Values stay the
  /// heaviest thing on the screen: ink on paper, never a grey.
  static const light = SheetPalette(
    ground: Color(0xFFF6F6F4),
    groundTop: Color(0xFFFAFAF9),
    groundBottom: Color(0xFFF6F6F4),
    grid: Color(0xFFE4E4E0),
    ink: Color(0xFF0A0A0B),
    inkSoft: Color(0xFF5C5C63),
    muted: Color(0xFF5C5C63),
    mutedDeep: Color(0xFF74747C),
    hairline: Color(0xFFE4E4E0),
    card: Color(0xFFFFFFFF),
    fill: Color(0xFFFAFAF9),
    brand: Color(0xFF2563EB),
    rebar: Color(0xFF0284C7),
    review: Color(0xFFD97706),
    fail: Color(0xFFE11D48),
    pass: Color(0xFF16A34A),
    open: Color(0xFF74747C),
    label: Color(0xFF74747C),
    online: Color(0xFF16A34A),
    diagramMoment: Color(0xFF2563EB),
    diagramShear: Color(0xFF7C3AED),
    diagramAxial: Color(0xFF0D9488),
    brightness: Brightness.light,
  );
}

/// The palette in force where a widget is drawn.
///
/// One reader: [SheetPalette.of]. The app root puts a [SheetScope] above the
/// navigator, carrying the palette for the theme MaterialApp resolved, so every
/// screen below it - a route pushed before the switch included - depends on
/// that inherited widget and is rebuilt in the new palette on the frame the
/// reader taps. No widget reads the project setting to decide a colour: a
/// process-wide global did, and its value then depended on when it was read.
/// Publishes the sheet palette to everything below it.
///
/// It has to sit ABOVE the navigator, which means `MaterialApp.builder` (or the
/// root's own builder), not `MaterialApp.home`. A scope wrapped around `home`
/// is inside the navigator: the first screen finds it, and every screen pushed
/// as a route is built by the navigator above it and finds nothing - which is
/// a sheet with no palette, and now a failed assert. main.dart installs it in
/// the builder for exactly this reason, and test/app_frame.dart does the same
/// for a golden.
class SheetScope extends InheritedWidget {
  const SheetScope({super.key, required this.palette, required super.child});

  final SheetPalette palette;

  static SheetPalette? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetScope>()?.palette;

  @override
  bool updateShouldNotify(SheetScope oldWidget) =>
      !identical(oldWidget.palette, palette);
}

extension SheetPaletteOnContext on BuildContext {
  /// The palette this context is drawn in. Shorthand for [SheetPalette.of].
  SheetPalette get palette => SheetPalette.of(this);
}

/// The type scale on the sheet's ground. It takes the palette it is drawn in,
/// so a style is the same weight and size in both themes and only the ink moves.
class MTypeOnNavy {
  const MTypeOnNavy._(this.p);

  /// The scale for the palette in force where [context] is drawn.
  static MTypeOnNavy of(BuildContext context) =>
      MTypeOnNavy._(SheetPalette.of(context));

  final SheetPalette p;

  TextStyle get title => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: p.ink,
    height: lineHeight(1.2),
  );
  TextStyle get body => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: p.inkSoft,
    height: lineHeight(1.35),
  );
  TextStyle get caption => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: p.muted,
    height: lineHeight(1.3),
  );
}

/// A tracking value, in the reader's language.
///
/// Tracking is a Latin device. On Arabic it separates the letters of a joined
/// word, so an Arabic screen draws at zero.
double track(double latin) => isArabic ? 0 : latin;

/// A line box, in the reader's language.
///
/// Arabic sits on a deeper ascender and a deeper descender than Manrope: the
/// Latin box plus 0.35, floored at 1.55 and capped at 1.75.
double lineHeight(double latin) =>
    isArabic ? (latin + 0.35).clamp(1.55, 1.75).toDouble() : latin;

class MRadius {
  const MRadius._();
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 24.0;

  /// The corner of a chip that sits inside another one.
  ///
  /// Two nested corners read as concentric only when the inner one is the
  /// outer one minus the padding between them; the same radius on both makes
  /// the pair look like two rectangles stacked, and a hand-picked smaller
  /// number is right for exactly one padding. So the gap decides it:
  /// `inside(MRadius.md, 5)` is 9, and a chip that changes its padding changes
  /// its corner with it instead of keeping a number that no longer fits.
  static double inside(double parent, double padding) =>
      (parent - padding).clamp(0.0, parent);
}

/// The corners of shapes drawn ON a drawing.
///
/// A chip drawn on the picture is part of the drawing, not part of the
/// interface: it is sized against the paper it sits on, like the drawing's own
/// text ([MTypeDrawing]). It keeps its own values for the same reason the
/// drawing's text does - pulling these onto [MRadius] would make the drawing
/// change shape the day someone restyles a button.
abstract final class MRadiusDrawing {
  const MRadiusDrawing._();

  /// A tag drawn on the picture: what a mass is, what a line in the legend is.
  static const mark = 4.0;
}

/// Arabic needs more room than Latin at the same size.
///
/// Measured on a 360 px screen: 9.5 Arabic is read without effort, 8.5 is read
/// with difficulty, 7.5 is not read at all - the words are there and the eye
/// cannot separate them, which reads as a garbled sentence rather than as small
/// text. So a sentence in Arabic is never set below [MTypeSheet.unit] (9.5).
/// Anything smaller is a dimension on a drawing ([MTypeDrawing]): a number and
/// a unit, read against the paper, not a sentence read for meaning.
///
/// This is why the drawing's key and its caption are 9.5 while its dimensions
/// are 7.5, even though both sit on the same sheet.
///
/// The sizes of text drawn ON a drawing, named instead of typed.
///
/// A drawing is read at arm's length and its labels are set against the paper,
/// not against the interface: these are smaller than the sheet's own scale
/// ([MTypeSheet], whose floor is 8.5) and they must stay that size. They are
/// here so the reason is written down - a bare 7.2 in a screen is an invitation
/// to round it up "so it shows", which is how a dimension ends up wider than
/// the wall it measures.
abstract final class MTypeDrawing {
  /// A word on the drawing itself: what a chip is, a tag on a shape.
  static const label = 7.0;

  /// A dimension, a length, a count printed beside a shape.
  static const dim = 7.5;

  /// A line of prose on the drawing: the note under a picture, a caption.
  static const note = 8.0;

  /// The smallest step above [label]: a row of a list drawn over the sheet.
  static const micro = 7.2;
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
  const MTypeSheet._(this.p, {this.arabic = false});

  /// The scale for the palette in force where [context] is drawn.
  ///
  /// The Arabic flag comes from the tree's direction: the app root sets RTL
  /// only for Arabic. It decides two things a Latin style cannot share:
  /// Arabic is never letter-spaced, and it takes the taller line box.
  static MTypeSheet of(BuildContext context) => MTypeSheet._(
    SheetPalette.of(context),
    arabic: Directionality.of(context) == TextDirection.rtl,
  );

  /// The scale for a palette the caller already holds.
  ///
  /// For a widget that builds its children from a [SheetPalette] rather than
  /// from a context - a painter's panel, a table cell builder - so it still
  /// reads the one scale instead of writing 9 and 0.3 of its own.
  const MTypeSheet.forPalette(this.p, {this.arabic = false});

  final SheetPalette p;
  final bool arabic;

  /// Level 1: the screen's name.
  TextStyle get screen => TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: p.ink,
    height: lineHeight(1.15),
    letterSpacing: track(-0.2),
  );

  /// Level 2: a section inside the screen.
  TextStyle get section => TextStyle(
    fontSize: arabic ? 11.5 : 10.5,
    fontWeight: FontWeight.w700,
    color: p.inkSoft,
    height: arabic ? 1.7 : 1.2,
    letterSpacing: arabic ? 0 : 2.0,
  );

  /// Level 3: an item's own name.
  TextStyle get item => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: p.inkSoft,
    height: lineHeight(1.25),
  );

  /// Level 4: a value. Tabular figures, so digits line up down a column, and the
  /// heaviest ink on the screen in both themes.
  TextStyle get value => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: p.ink,
    height: lineHeight(1.2),
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// The quieter things beside a value: its unit, its cell, a state word.
  TextStyle get unit => TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w500,
    color: p.muted,
    height: lineHeight(1.2),
  );
  TextStyle get meta => TextStyle(
    fontSize: arabic ? 9.5 : 8.5,
    fontWeight: FontWeight.w500,
    color: p.mutedDeep,
    height: arabic ? 1.65 : 1.2,
    letterSpacing: arabic ? 0 : 0.7,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  TextStyle get eyebrow => TextStyle(
    fontSize: arabic ? 9.5 : 8.5,
    fontWeight: FontWeight.w600,
    color: p.muted,
    height: arabic ? 1.65 : 1.2,
    letterSpacing: arabic ? 0 : 1.4,
  );
}

/// One named ink per module.
///
/// The drawer, the tab, the card and the drawing all read a module's colour
/// from here, so a module cannot be blue in the drawer and green on its card.
/// The hexes are the sheet's own: the moment blue, the shear pink, the axial
/// amber, the rebar cyan, and the status three where a family needs a second
/// member. Nothing here is a new colour invented for navigation.
///
/// The ink is a way in, never the message. Every row that carries one also
/// carries its name, and a module that is not built loses the ink and keeps the
/// word - colour alone would leave a reader with no word at all.
abstract final class ModuleInk {
  /// The ink a module draws in, in this theme.
  ///
  /// The hexes below are the sheet's own, and the sheet is a dark page: on paper
  /// the same hue is a tint, and a tint that reads on black disappears on white.
  /// Measured, every one of them sat between 1.35:1 and 3.4:1 against the light
  /// page - below the 3:1 a mark needs to be a mark.
  ///
  /// So the light theme darkens the same hue until it clears 4.5:1 against the
  /// page, keeping hue and saturation: the module is still its own colour, only
  /// its lightness moves. The dark palette is handed back untouched, because on
  /// black these are already 5.6:1 to 14.4:1.
  static Color on(Color ink, SheetPalette p) {
    if (p.ground.computeLuminance() < 0.2) return ink;
    var hsl = HSLColor.fromColor(ink);
    var out = ink;
    while (hsl.lightness > 0.05) {
      final ratio = _contrast(out, p.ground);
      if (ratio >= 4.5) return out;
      hsl = hsl.withLightness(hsl.lightness - 0.02);
      out = hsl.toColor();
    }
    return out;
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  // The elements, in the order the drawer lists them.
  static const place = Color(0xFFA9C7B4); // the ground under the building
  static const beams = Color(0xFF7CB0FF); // diagramMoment
  static const slabs = Color(0xFF9FE0F0); // rebar
  static const punching = Color(0xFFD96FAD); // diagramShear
  static const columns = Color(0xFFEFCB55); // diagramAxial
  static const walls = Color(0xFFB79BD8); // the walls guide's violet
  static const footings = Color(0xFF8C93A8); // open
  static const pileCap = Color(0xFF8FB3E8);
  static const combinedFooting = Color(0xFF6E86A8);
  static const stairs = Color(0xFF9AD1B0);
  static const ribbed = Color(0xFFB9C6A0);
  static const panelled = Color(0xFFCBB08A);
  static const rigidFrame = Color(0xFF7F9FB8);

  // The inputs.
  static const inputs = Color(0xFF9C9C98); // label
  /// The project's own data: the sheet every other screen reads from, so
  /// its ink is the quietest of the group. It is a slate, not the label
  /// grey beside it, so the row that opens everything is told from the
  /// rows that open one thing.
  static const projectData = Color(0xFF8FA3B0);
  static const loads = Color(0xFFE0A65C);
  static const wind = Color(0xFF8FC7C9);
  static const seismic = Color(0xFFD98F7A);
  static const building = Color(0xFF8A93A0);
  static const plan = Color(0xFFA0B4C4);
  static const layout = Color(0xFFB4A48C);
  static const levels = Color(0xFFA8B0A0);
  static const loadChain = Color(0xFF8F9E86);

  // The tools.
  static const dashboard = Color(0xFF9C9C9C); // muted
  static const analysis = Color(0xFF7CB0FF);
  static const frameLoads = Color(0xFFC9A0C4);
  static const straining = Color(0xFFD96FAD);
  static const influence = Color(0xFF8FB3E8);
  static const charts = Color(0xFF6FA8C8);
  static const geotech = Color(0xFFB08F6A);
  static const aggregate = Color(0xFFA8A090);
  static const schedules = Color(0xFF9AA3AC); // linkInk
  static const barSchedules = Color(0xFF8C93A8);
  static const reports = Color(0xFF7FA08F);
  // The AutoCAD page: the set's own ink, the green of a plotted sheet.
  static const autocad = Color(0xFF79A79B);
  static const tools = Color(0xFF8C93A8);
  static const projects = Color(0xFF9C9C98);
  static const settings = Color(0xFF9C9C98);
  static const about = Color(0xFF9C9C98);
}
