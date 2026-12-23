// What a reader can actually see, measured instead of judged.
//
// A line that disappears in one theme is an element missing from the app as far
// as the reader is concerned: he does not see "low contrast", he sees a drawing
// that is not there. So the colours that carry a shape are held to the 3:1 that
// a graphical object needs, in both themes, computed from the palette itself.
//
// Two things are deliberately outside this test, with the reason written here
// so nobody later "fixes" them into a heavier page:
//   - `grid`, the blueprint texture behind every sheet. It is the page's
//     material, not an object: 1.06:1 dark and 1.17:1 light, and it is meant to
//     be barely there.
//   - `hairline`, the separators between rows and sections. Same argument:
//     structure the eye follows by position, not by weight, at 1.30:1 and
//     1.28:1. A rule drawn at 3:1 turns a table into a grid of fences.
// The fade inside a drawing is treated the same way: the interior hatch of a cut
// may fade to nothing, the edges of the shape may not.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/tokens.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [fg] at [alpha] laid over [bg], the way a painter with a translucent ink
/// actually draws it.
Color _over(Color fg, Color bg, double alpha) =>
    Color.alphaBlend(fg.withValues(alpha: alpha), bg);

void main() {
  for (final entry in {
    'dark': SheetPalette.dark,
    'light': SheetPalette.light,
  }.entries) {
    final name = entry.key;
    final p = entry.value;

    test('every ink that carries meaning clears 3:1 on the $name page', () {
      for (final ground in {'ground': p.ground, 'card': p.card}.entries) {
        for (final ink in {
          'ink': p.ink,
          'inkSoft': p.inkSoft,
          'muted': p.muted,
          'mutedDeep': p.mutedDeep,
          'brand': p.brand,
        }.entries) {
          final ratio = _contrast(ink.value, ground.value);
          expect(
            ratio,
            greaterThanOrEqualTo(3.0),
            reason:
                '${ink.key} on ${ground.key} is ${ratio.toStringAsFixed(2)}:1 in '
                'the $name theme; a graphical object needs 3:1 to be seen at all',
          );
        }
      }
    });

    test('text on a card clears 4.5:1 in the $name theme', () {
      for (final ink in {
        'ink': p.ink,
        'inkSoft': p.inkSoft,
        'muted': p.muted,
        'mutedDeep': p.mutedDeep,
      }.entries) {
        for (final ground in {'card': p.card, 'ground': p.ground}.entries) {
          final ratio = _contrast(ink.value, ground.value);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${ink.key} on ${ground.key} is ${ratio.toStringAsFixed(2)}:1 in '
                'the $name theme; a line of text needs 4.5:1',
          );
        }
      }
    });

    test('a card is separated from the page it sits on in the $name theme', () {
      // Either the surface itself, or the edge drawn round it, has to clear
      // 3:1 - a card the reader cannot find is a card that is not there. The
      // edge is the one that does it in both themes; the fill alone is 1.09:1
      // on the dark page and 1.06:1 on the light one.
      final byFill = _contrast(p.card, p.ground);
      final edgeOnPage = _contrast(p.cardEdge, p.ground);
      final edgeOnCard = _contrast(p.cardEdge, p.card);
      expect(
        byFill >= 3.0 || (edgeOnPage >= 3.0 && edgeOnCard >= 3.0),
        isTrue,
        reason:
            'in the $name theme the card is ${byFill.toStringAsFixed(2)}:1 '
            'against the page, and its edge is '
            '${edgeOnPage.toStringAsFixed(2)}:1 on the page and '
            '${edgeOnCard.toStringAsFixed(2)}:1 on the card',
      );
    });

    test('the strokes that make a shape read clear 3:1 on the $name page', () {
      // The structural strokes of a drawing: the frame edges and the ground
      // line, drawn with the palette's fill at 78 per cent. This is the number
      // the isometric drawing's edges are held to, and it is the one that used
      // to fail - the fade ran them down to 12 per cent, about 1.2:1 on paper.
      for (final ground in {'ground': p.ground, 'card': p.card}.entries) {
        final stroke = _over(p.fill, ground.value, 0.78);
        final ratio = _contrast(stroke, ground.value);
        expect(
          ratio,
          greaterThanOrEqualTo(3.0),
          reason:
              'a structural stroke on ${ground.key} is '
              '${ratio.toStringAsFixed(2)}:1 in the $name theme',
        );
      }
    });
  }
}
