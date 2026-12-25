import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;

// The design system's own contract. The palette values are the brief's, so a
// change to one of them is a change to the identity and has to be deliberate.

void main() {
  test('the light palette is the brief\'s, value for value', () {
    const p = Palette.light;
    expect(p.background, const Color(0xFFF4F6F9));
    expect(p.surface, const Color(0xFFFFFFFF));
    expect(p.surfaceAlt, const Color(0xFFEDF1F5));
    expect(p.textPrimary, const Color(0xFF172436));
    expect(p.textSecondary, const Color(0xFF66758A));
    expect(p.brand, const Color(0xFF2457A6));
    expect(p.accent, const Color(0xFF19A7A0));
    expect(p.border, const Color(0xFFE2E8F0));
  });

  test('the dark palette is the sheet\'s, value for value', () {
    // The dark theme is the drawing sheet, and it was changed deliberately
    // when the plan sheet went black: the ground is absolute black, the
    // surfaces are one and two steps of depth above it, and the accent is the
    // sheet's own ink rather than the navy and teal of the old brief. A
    // palette value is the identity, so this test carries the new ones and a
    // later change has to come here and say what it did.
    const p = Palette.dark;
    expect(p.background, const Color(0xFF000000));
    expect(p.surface, const Color(0xFF141413));
    expect(p.surfaceAlt, const Color(0xFF0D0D0C));
    expect(p.textPrimary, const Color(0xFFFFFFFF));
    expect(p.textSecondary, const Color(0xFFA6BFD8));
    expect(p.brand, const Color(0xFFF2F2EE));
    expect(p.accent, const Color(0xFFF2F2EE));
    expect(p.border, const Color(0xFF274158));
  });

  test(
    'text on its own background meets a readable contrast in both themes',
    () {
      double luminance(Color c) => c.computeLuminance();
      double contrast(Color a, Color b) {
        final la = luminance(a), lb = luminance(b);
        final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
        return (hi + 0.05) / (lo + 0.05);
      }

      for (final p in [Palette.light, Palette.dark]) {
        expect(
          contrast(p.textPrimary, p.background),
          greaterThan(7.0),
          reason: 'primary text on the page, ${p.brightness}',
        );
        expect(
          contrast(p.textSecondary, p.surface),
          greaterThan(4.5),
          reason: 'secondary text on a card, ${p.brightness}',
        );
        expect(
          contrast(p.textPrimary, p.surface),
          greaterThan(7.0),
          reason: 'a value on a card, ${p.brightness}',
        );
      }
    },
  );

  test('secondary ink remains blue and readable on each sheet', () {
    for (final p in [SheetPalette.light, SheetPalette.dark, SheetPalette.cad]) {
      for (final ink in [p.muted, p.mutedDeep, p.label]) {
        expect(ink.b - ink.r, greaterThan(0.1));
        final a = ink.computeLuminance(), b = p.card.computeLuminance();
        final ratio = a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
      expect(p.hairline.b - p.hairline.r, greaterThan(0.1));
    }
  });

  test('every numeric style carries tabular figures', () {
    for (final p in [Palette.light, Palette.dark]) {
      expect(
        Type.value(p).fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        Type.valueLarge(p).fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        Type.unit(p).fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    }
  });

  test('the theme builds for both brightnesses and carries the palette', () {
    for (final b in Brightness.values) {
      final t = buildAstructTheme(b);
      final p = Palette.of(b);
      expect(t.brightness, b);
      expect(t.scaffoldBackgroundColor, p.background);
      expect(t.colorScheme.primary, p.brand);
      expect(t.colorScheme.surface, p.surface);
      expect(t.appBarTheme.backgroundColor, p.surface);
    }
  });
}
