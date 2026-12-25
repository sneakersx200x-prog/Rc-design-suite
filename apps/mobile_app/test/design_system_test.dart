import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/dashboard_palette.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/design/tokens.dart' show SheetPalette;

// The design system's own contract. The palette values are the brief's, so a
// change to one of them is a change to the identity and has to be deliberate.

void main() {
  test('both adapters use the exact neutral deck palette', () {
    for (final (system, sheet, ground, card, text, muted, rule) in [
      (
        Palette.light,
        SheetPalette.light,
        0xFFF6F6F4,
        0xFFFFFFFF,
        0xFF0A0A0B,
        0xFF5C5C63,
        0xFFE4E4E0,
      ),
      (
        Palette.dark,
        SheetPalette.dark,
        0xFF09090B,
        0xFF111113,
        0xFFFAFAFA,
        0xFFA1A1AA,
        0xFF26262B,
      ),
    ]) {
      expect(system.background, Color(ground));
      expect(system.surface, Color(card));
      expect(system.textPrimary, Color(text));
      expect(system.textSecondary, Color(muted));
      expect(system.border, Color(rule));
      expect(system.brand, Color(text));
      expect(sheet.ground, system.background);
      expect(sheet.card, system.surface);
      expect(sheet.ink, system.textPrimary);
      expect(sheet.muted, system.textSecondary);
      expect(sheet.hairline, system.border);
    }
    expect(Palette.light.info, DeckLight.blue);
    expect(Palette.dark.info, DeckLight.blue);
    expect(Palette.dark.warning, Palette.light.warning);
    expect(Palette.dark.success, Palette.light.success);
    expect(Palette.dark.error, Palette.light.error);
    // The axial curve keeps one hue in both themes, at the degree each
    // ground needs: the deep 600 teal is ink for paper, and it goes under
    // the 0.25 luminance floor on the black ground.
    expect(SheetPalette.light.diagramAxial, DeckLight.teal);
    expect(SheetPalette.dark.diagramAxial, DeckDark.teal);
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

  test('sheet secondary text stays readable and CAD remains black', () {
    for (final p in [SheetPalette.light, SheetPalette.dark, SheetPalette.cad]) {
      for (final ink in [p.muted, p.mutedDeep, p.label]) {
        final a = ink.computeLuminance(), b = p.card.computeLuminance();
        final ratio = a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
    }
    expect(SheetPalette.cad.ground, const Color(0xFF000000));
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
