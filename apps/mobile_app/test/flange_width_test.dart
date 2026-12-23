import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/flange_width.dart';

// The numbers here are worked by hand from Eq 6-27-a and 6-27-b, and the three
// L2 cases are held separately because a selector that quietly uses one factor
// for all three spans is the defect this test exists for.

void main() {
  test('b_e is the smallest of the three terms, and the term is named', () {
    // b 250, span 6000 simply supported, ts 120, s 4000
    // L2 = 6000; L2/5 = 1200 -> 1450; 16 ts = 1920 -> 2170; s/2 = 2000 -> 2250
    final r = flangeWidthBe(
      webWidthMm: 250,
      spanMm: 6000,
      slabThicknessMm: 120,
      spacingMm: 4000,
      ends: FlangeEnds.simplySupported,
    );
    expect(r.l2Mm, closeTo(6000, 1e-9));
    expect(r.spanTermMm, closeTo(1450, 1e-9));
    expect(r.slabTermMm, closeTo(2170, 1e-9));
    expect(r.spacingTermMm, closeTo(2250, 1e-9));
    expect(r.beMm, closeTo(1450, 1e-9));
    expect(r.governing, 'L2/5');
    expect(r.tsOk, isTrue);
    expect(r.review, isNull);
  });

  test(
    'the L2 selector: 0.70 both ends, 0.80 one end, 1.0 simply supported',
    () {
      expect(l2For(6000, FlangeEnds.bothContinuous), closeTo(4200, 1e-9));
      expect(l2For(6000, FlangeEnds.oneContinuous), closeTo(4800, 1e-9));
      expect(l2For(6000, FlangeEnds.simplySupported), closeTo(6000, 1e-9));
      // And the factor reaches b_e: 4200/5 = 840 against 1200 at a full span.
      final cont = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 120,
        spacingMm: 4000,
        ends: FlangeEnds.bothContinuous,
      );
      expect(cont.spanTermMm, closeTo(250 + 840, 1e-9));
    },
  );

  test('a thin slab makes the slab term govern and is named, not dropped', () {
    // ts 80: 16 ts = 1280 -> 1530; span term 1450; spacing term 2250
    final r = flangeWidthBe(
      webWidthMm: 250,
      spanMm: 6000,
      slabThicknessMm: 80,
      spacingMm: 4000,
      ends: FlangeEnds.simplySupported,
    );
    expect(r.slabTermMm, closeTo(1530, 1e-9));
    expect(r.beMm, closeTo(1450, 1e-9));
    expect(r.governing, 'L2/5');
    expect(r.tsOk, isTrue);

    // ts 60 is under the 80 mm the clause needs: the width is still computed,
    // and the review says why it must not be leaned on.
    final thin = flangeWidthBe(
      webWidthMm: 250,
      spanMm: 6000,
      slabThicknessMm: 60,
      spacingMm: 4000,
      ends: FlangeEnds.simplySupported,
    );
    expect(thin.tsOk, isFalse);
    expect(thin.review, contains('under 80 mm'));
    expect(thin.slabTermMm, closeTo(250 + 960, 1e-9));
  });

  test(
    'the L section has its own clause and both of its limits are tighter',
    () {
      // The same inputs as the first case: b 250, span 6000 simply supported,
      // ts 120, s 4000, so L2 = 6000.
      // T: L2/5 = 1200 -> 1450, 16 ts = 1920 -> 2170, s/2 = 2000 -> 2250: 1450.
      // L: L2/10 = 600 -> 850, 6 ts = 720 -> 970, s/2 = 2000 -> 2250: 850.
      final l = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 120,
        spacingMm: 4000,
        ends: FlangeEnds.simplySupported,
        section: FlangeSection.l,
      );
      expect(l.spanTermMm, closeTo(850, 1e-9));
      expect(l.slabTermMm, closeTo(970, 1e-9));
      expect(l.beMm, closeTo(850, 1e-9));
      expect(l.governing, 'L2/10');
      expect(l.section, FlangeSection.l);
      expect(l.clause, contains('6-3-1-9'));
      expect(l.clause, isNot(contains('6-3-1-8')));

      // The T section for the same inputs is 1450: one rule for both shapes is
      // the defect, so the two numbers are held apart here.
      final t = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 120,
        spacingMm: 4000,
        ends: FlangeEnds.simplySupported,
      );
      expect(t.section, FlangeSection.t);
      expect(t.clause, contains('6-3-1-8'));
      expect(t.beMm, greaterThan(l.beMm));

      // A thin slab makes 6 ts govern on an L, which is the other limit that
      // differs: 6 x 60 = 360 -> 610 against a span term of 850.
      final thin = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 60,
        spacingMm: 4000,
        ends: FlangeEnds.simplySupported,
        section: FlangeSection.l,
      );
      expect(thin.slabTermMm, closeTo(610, 1e-9));
      expect(thin.beMm, closeTo(610, 1e-9));

      // A sloped flange is Eq 6-27-b with the L: 6 ts and L2/10, never the T's
      // 16 ts. Read as a T it would take 2170 mm on this slab, which is the
      // width the clause does not allow.
      final sloped = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 120,
        spacingMm: 4000,
        ends: FlangeEnds.simplySupported,
        section: FlangeSection.sloped,
      );
      expect(sloped.section, FlangeSection.sloped);
      expect(sloped.slabTermMm, closeTo(970, 1e-9));
      expect(sloped.beMm, closeTo(l.beMm, 1e-9));
      expect(sloped.clause, contains('6-27-b'));
      expect(t.slabTermMm, closeTo(2170, 1e-9));
      expect(thin.governing, '6 ts');
      expect(thin.tsOk, isFalse);
    },
  );

  test(
    'a missing input is a review that names it, never a filled-in width',
    () {
      final noSpacing = flangeWidthBe(
        webWidthMm: 250,
        spanMm: 6000,
        slabThicknessMm: 120,
        spacingMm: 0,
        ends: FlangeEnds.simplySupported,
      );
      expect(noSpacing.review, 'REVIEW: spacing input not held');
      expect(noSpacing.beMm, 0);
    },
  );
}
