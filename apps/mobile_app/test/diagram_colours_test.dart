// The three diagram colours are one set for the whole app, and they are chosen
// so a reader cannot mistake a curve for a verdict: green means a passing check,
// red a failing one, amber a review, and none of the three curves wears them.
//
// Colour alone is not enough for every reader, so the strokes differ too, and
// this holds the set together: distinct hues, none of them a status colour, and
// the same three in both themes.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/tokens.dart';

void main() {
  test('the three curves are three different colours in both themes', () {
    for (final p in [SheetPalette.dark, SheetPalette.light]) {
      final set = {p.diagramMoment, p.diagramShear, p.diagramAxial};
      expect(
        set.length,
        3,
        reason: 'two curves share a colour in ${p.brightness}',
      );
      expect(p.diagramMoment, isNot(p.diagramShear));
      expect(p.diagramShear, isNot(p.diagramAxial));
      expect(p.diagramMoment, isNot(p.diagramAxial));
    }
  });

  test('no curve wears a status colour', () {
    for (final p in [SheetPalette.dark, SheetPalette.light]) {
      for (final curve in [p.diagramMoment, p.diagramShear, p.diagramAxial]) {
        expect(curve, isNot(p.pass), reason: 'a curve is the success green');
        expect(curve, isNot(p.fail), reason: 'a curve is the failure red');
        expect(curve, isNot(p.review), reason: 'a curve is the review amber');
      }
    }
  });

  test('the curves are light enough to read on a black ground', () {
    final p = SheetPalette.dark;
    for (final curve in [p.diagramMoment, p.diagramShear, p.diagramAxial]) {
      expect(
        curve.computeLuminance(),
        greaterThan(0.25),
        reason: 'a curve disappears on black: $curve',
      );
    }
  });
}
