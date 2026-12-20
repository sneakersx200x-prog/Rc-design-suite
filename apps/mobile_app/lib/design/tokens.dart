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
      fontSize: 30, fontWeight: FontWeight.w700, color: MColors.ink, height: 1.15);
  static const title = TextStyle(
      fontSize: 22, fontWeight: FontWeight.w700, color: MColors.ink, height: 1.2);
  static const heading = TextStyle(
      fontSize: 17, fontWeight: FontWeight.w600, color: MColors.ink, height: 1.25);
  static const body = TextStyle(
      fontSize: 15, fontWeight: FontWeight.w400, color: MColors.ink, height: 1.35);
  static const label = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w600, color: MColors.muted, height: 1.3);
  static const caption = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w400, color: MColors.muted, height: 1.3);
  static const mono = TextStyle(
      fontSize: 15, fontWeight: FontWeight.w600, color: MColors.ink, height: 1.3,
      fontFeatures: [FontFeature.tabularFigures()]);
}

/// The type scale for the navy sheet screens: exactly four levels, plus the
/// cell reference that sits under a value. Nothing on a sheet screen sets its
/// own size or weight; it takes one of these, so a section header looks the same
/// on the beam screen and on the pile cap screen.
class MTypeSheet {
  const MTypeSheet._();

  /// Level 1: the screen's name.
  static const screen = TextStyle(
      fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white, height: 1.15, letterSpacing: -0.2);

  /// Level 2: a section inside the screen.
  static const section = TextStyle(
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      color: Color(0xFF8CA0B8),
      height: 1.2,
      letterSpacing: 1.8);

  /// Level 3: an item's own name.
  static const item = TextStyle(
      fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFE4EDF6), height: 1.25);

  /// Level 4: a value. Tabular figures, so digits line up down a column.
  static const value = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      height: 1.2,
      fontFeatures: [FontFeature.tabularFigures()]);

  /// The quieter things beside a value: its unit, its cell, a state word.
  static const unit = TextStyle(
      fontSize: 9.5, fontWeight: FontWeight.w500, color: Color(0xFF7E93AA), height: 1.2);
  static const meta = TextStyle(
      fontSize: 8.5,
      fontWeight: FontWeight.w500,
      color: Color(0xFF5F7590),
      height: 1.2,
      letterSpacing: 0.7,
      fontFeatures: [FontFeature.tabularFigures()]);
  static const eyebrow = TextStyle(
      fontSize: 8.5,
      fontWeight: FontWeight.w600,
      color: Color(0xFF7E93AA),
      height: 1.2,
      letterSpacing: 1.4);
}

/// The shell's own text styles, for the navy screens.
class MTypeOnNavy {
  const MTypeOnNavy._();
  static const title = TextStyle(
      fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white, height: 1.2);
  static const body = TextStyle(
      fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFFB9C7D8), height: 1.35);
  static const caption = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w400, color: Color(0xFF8CA0B8), height: 1.3);
}
