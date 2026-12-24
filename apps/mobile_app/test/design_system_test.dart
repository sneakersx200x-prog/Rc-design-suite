import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/tokens.dart';

// The design system's own contract. The palette values are the brief's, so a
// change to one of them is a change to the identity and has to be deliberate.
//
// The brief these were written from was the blue one (background #F4F6F9, text
// #172436). The identity moved to the sheet's warm paper - the palette the home
// page, the splash and every design screen are drawn on now, and the one he has
// seen and approved in screenshots - so the values below are the shipped ones.
// `Palette` is no longer a second definition either: it is `SheetPalette`
// through `asPalette`, and that is what one_palette_test guards.

void main() {
  test('the light palette is the brief\'s, value for value', () {
    final p = Palette.light;
    expect(p.background, const Color(0xFFF4F2ED));
    expect(p.surface, const Color(0xFFFCFBF8));
    expect(p.surfaceAlt, const Color(0xFFFAF8F4));
    expect(p.textPrimary, const Color(0xFF191814));
    expect(p.textSecondary, const Color(0xFF3A3833));
    expect(p.brand, const Color(0xFF191814));
    expect(p.accent, const Color(0xFF19A7A0));
    expect(p.border, const Color(0xFFDBD5C8));
  });

  test('the dark palette is the brief\'s, value for value', () {
    final p = Palette.dark;
    expect(p.background, const Color(0xFF0B0B0A));
    expect(p.surface, const Color(0xFF131312));
    expect(p.surfaceAlt, const Color(0xFF111110));
    expect(p.textPrimary, const Color(0xFFF3F0E8));
    expect(p.textSecondary, const Color(0xFFB8B2A6));
    expect(p.brand, const Color(0xFFE7E2D6));
    expect(p.accent, const Color(0xFF40C5B5));
    expect(p.border, const Color(0xFF262421));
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
