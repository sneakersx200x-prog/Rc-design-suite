import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

RibbedDimensions _dims({
  RibbedKind kind = RibbedKind.ribbed,
  double e = 600,
  double b = 120,
  double ts = 70,
  double t = 300,
}) => RibbedDimensions(
  kind: kind,
  ribSpacingMm: e,
  ribWidthMm: b,
  toppingMm: ts,
  depthMm: t,
);

void main() {
  group('the ribbed limits of 6-2-2-1', () {
    test('a panel inside every limit reports nothing', () {
      expect(_dims().failures(), isEmpty);
    });

    test('e above 700 mm is refused, naming the clause and the limit', () {
      // 800 mm also lifts the topping requirement to e/10 = 80, so the spacing
      // is the one asked about here.
      final f = _dims(e: 800)
          .failures()
          .firstWhere((f) => f.what == 'the clear space between ribs');
      expect(f.clause, '6-2-2-1 p.6-14');
      expect(f.what, 'the clear space between ribs');
      expect(f.required, contains('700'));
    });

    test('the rib width is a third of the depth, not a quarter', () {
      expect(
        _dims(b: 99).failures().map((f) => f.what),
        contains('the rib width'),
      );
      expect(_dims(b: 100).failures(), isEmpty);
      expect(
        _dims(b: 190, t: 600).failures().map((f) => f.what),
        contains('the rib width'),
      );
    });

    test('the topping is e/10 or 50, whichever is larger', () {
      expect(
        _dims(e: 600, ts: 55).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(_dims(e: 600, ts: 60).failures(), isEmpty);
      expect(
        _dims(e: 400, ts: 45).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(_dims(e: 400, ts: 50).failures(), isEmpty);
    });
  });

  group('the waffle limits of 6-2-2-5', () {
    test('the spacing is 1500 mm, not 700', () {
      expect(
        _dims(kind: RibbedKind.waffle, e: 1400, ts: 120).failures(),
        isEmpty,
      );
      expect(
        _dims(
          kind: RibbedKind.waffle,
          e: 1600,
          ts: 140,
        ).failures().map((f) => f.what),
        contains('the spacing between rib centres'),
      );
    });

    test('the rib width is a quarter of the depth, not a third', () {
      expect(
        _dims(kind: RibbedKind.waffle, b: 100, t: 400).failures(),
        isEmpty,
      );
      expect(
        _dims(b: 100, t: 400).failures().map((f) => f.what),
        contains('the rib width'),
      );
    });

    test('the topping is e/12', () {
      expect(
        _dims(
          kind: RibbedKind.waffle,
          e: 1200,
          ts: 99,
        ).failures().map((f) => f.what),
        contains('the topping'),
      );
      expect(
        _dims(kind: RibbedKind.waffle, e: 1200, ts: 100).failures(),
        isEmpty,
      );
    });
  });

  group('the branch of 6-2-2-3', () {
    test('incomplete flange: table 6-2-b at any live load', () {
      for (final ll in [2.0, 5.0, 8.0]) {
        final b = ribbedTwoWayBranch(liveLoadKnm2: ll, flangeComplete: false);
        expect(b.table, RibbedTwoWayTable.incompleteFlange, reason: 'll=$ll');
      }
    });

    test('complete flange at or below 5 kN/m2: table 6-2-a', () {
      for (final ll in [2.0, 5.0]) {
        final b = ribbedTwoWayBranch(liveLoadKnm2: ll, flangeComplete: true);
        expect(b.table, RibbedTwoWayTable.completeFlange, reason: 'll=$ll');
      }
    });

    test('complete flange above 5 kN/m2: refused, not sent to 6-2-a', () {
      final b = ribbedTwoWayBranch(liveLoadKnm2: 6.0, flangeComplete: true);
      expect(b.table, isNull);
      expect(b.hasTable, isFalse);
      expect(b.refusal, contains('table (6-3)'));
      expect(
        ribbedTwoWayAlphaBeta(r: 1.4, liveLoadKnm2: 6.0, flangeComplete: true),
        isNull,
      );
    });

    test('the distribution comes from the branch, and the two disagree', () {
      final light = ribbedTwoWayAlphaBeta(
        r: 1.4,
        liveLoadKnm2: 3.0,
        flangeComplete: true,
      )!;
      final incomplete = ribbedTwoWayAlphaBeta(
        r: 1.4,
        liveLoadKnm2: 3.0,
        flangeComplete: false,
      )!;
      expect(light.alpha, closeTo(0.660, 1e-9));
      expect(light.sum, lessThan(1.0));
      expect(incomplete.alpha, closeTo(0.797, 1e-9));
      expect(incomplete.sum, closeTo(1.0, 1e-9));
      expect(incomplete.basis, 'Table 6-2-b, p.6-15');
      expect(light.basis, 'Table 6-2-a, p.6-9');
    });
  });
}
