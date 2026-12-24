// The minimum thickness of a solid slab, from the two clauses that set one.
//
// One-way: cl. 6-2-1-2-1 item 2, p. 6-4 - L/30 simply supported, L/35 continuous one
// end, L/40 continuous both ends, on the effective span, with an absolute
// minimum of 80 mm for a slab cast in place under static loads and 120 mm under
// dynamic or moving loads.
// Two-way: cl. 6-2-1-3-2, pp. 6-7 and 6-8 - a/35, a/40, a/45 by end continuity
// on the effective short span, required in any case.
//
// The clause number was 6-2-1-2-1 everywhere in this app, and that is the
// clause for bending moments on the same page - a reader who followed it found
// a real clause and believed the citation. The minimum thickness is 6-2-1-2-1,
// read on printed p.6-4: item 1 lets the deflection calculation be skipped
// against Table 4-10, item 2 is the floor that applies in any case.
//
// These tests hold the clause's own numbers, not the engine's rounding: the
// engine had no thickness check at all before this file existed, and a 60 mm
// slab came back with moments, steel and no word about the section.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_engine.dart';

void main() {
  PanelResult panel({
    double span = 5,
    double other = 11,
    double thickness = 140,
    int continuity = 1,
    bool dynamic = false,
  }) => designOneWayPanel(
    spanM: span,
    otherSpanM: other,
    wu: 12.853,
    fcu: 30,
    fy: 400,
    thickness: thickness,
    cover: 20,
    barDiameter: 10,
    continuity: continuity,
    dynamicLoads: dynamic,
  );

  group('one-way minimum thickness, cl. 6-2-1-2-1, p. 6-4', () {
    test('L/35 on a 5 m span continuous one end: 140 mm is under it', () {
      final r = panel();
      expect(r.minThickness.requiredMm, closeTo(5000 / 35, 1e-9));
      expect(r.minThickness.ratioMm, closeTo(5000 / 35, 1e-9));
      expect(r.thicknessOk, isFalse);
      // The verdict names the required thickness, not only the failure.
      expect(r.thicknessVerdict, startsWith('FAIL'));
      expect(r.thicknessVerdict, contains('143'));
      expect(r.thicknessVerdict, contains('6-2-1-2-1'));
      expect(r.thicknessVerdict, contains('p 6-4'));
    });

    test('the same panel at the required thickness passes', () {
      final r = panel(thickness: 143);
      expect(r.thicknessOk, isTrue);
      expect(r.thicknessVerdict, startsWith('PASS'));
    });

    test('the divisor follows the end continuity: L/30, L/35, L/40', () {
      expect(
        panel(continuity: 0).minThickness.requiredMm,
        closeTo(5000 / 30, 1e-9),
      );
      expect(
        panel(continuity: 1).minThickness.requiredMm,
        closeTo(5000 / 35, 1e-9),
      );
      expect(
        panel(continuity: 2).minThickness.requiredMm,
        closeTo(5000 / 40, 1e-9),
      );
    });

    test('a 60 mm slab on a short span is caught by the 80 mm floor', () {
      final r = panel(span: 2, other: 9, thickness: 60, continuity: 2);
      // 2000/40 = 50 mm, so the floor governs and the verdict names 80.
      expect(r.minThickness.ratioMm, closeTo(50, 1e-9));
      expect(r.minThickness.requiredMm, 80);
      expect(r.minThickness.floorGoverns, isTrue);
      expect(r.thicknessOk, isFalse);
      expect(r.thicknessVerdict, contains('80'));
      expect(r.thicknessVerdict, contains('absolute minimum'));
    });

    test('dynamic or moving loads raise the floor to 120 mm', () {
      final r = panel(
        span: 2,
        other: 9,
        thickness: 100,
        continuity: 2,
        dynamic: true,
      );
      expect(r.minThickness.requiredMm, 120);
      expect(r.thicknessOk, isFalse);
      expect(
        panel(
          span: 2,
          other: 9,
          thickness: 120,
          continuity: 2,
          dynamic: true,
        ).thicknessOk,
        isTrue,
      );
    });

    test('a one-way panel is still designed, and its thickness is a separate verdict', () {
      final r = panel();
      expect(r.applicable, isTrue);
      expect(r.flexureOk, isTrue);
      expect(r.shearOk, isTrue);
      // The section is under the minimum even though every other check passes.
      expect(r.thicknessOk, isFalse);
    });
  });

  group('the slab minimum is a slab rule, not the rib rule', () {
    test('no span gives span/10: that limit belongs to the rib, 6-2-1-3-1', () {
      // 6-2-1-3-1 gives a ribbed slab's rib a depth of L/10 and its topping its
      // own limits. A rib is a different element with its own clause; applying
      // its L/10 to a solid slab would treble the thickness, and applying the
      // slab's L/30 to a rib would leave it a third of what it needs.
      for (final span in [2000.0, 3000.0, 5000.0, 6000.0]) {
        for (final c in [0, 1, 2]) {
          expect(
            slabMinThickness(spanMm: span, continuity: c).requiredMm,
            isNot(closeTo(span / 10, 1e-6)),
            reason: 'one-way $span mm, continuity $c',
          );
          expect(
            slabMinThickness(
              spanMm: span,
              continuity: c,
              twoWay: true,
            ).requiredMm,
            isNot(closeTo(span / 10, 1e-6)),
            reason: 'two-way $span mm, continuity $c',
          );
        }
      }
      // The numbers it does give, for the record: a 3 m slab at L/30 is 100 mm,
      // not the 300 mm a rib's L/10 would ask.
      expect(slabMinThickness(spanMm: 3000, continuity: 0).requiredMm, 100);
    });
  });

  group('two-way minimum thickness, cl. 6-2-1-3-2, pp. 6-7 and 6-8', () {
    test('a/35 on a 4 m short span: the panel is not designed here, but its thickness is checked', () {
      final r = panel(span: 4, other: 6, thickness: 100, continuity: 0);
      expect(r.applicable, isFalse);
      expect(r.note, contains('two-way'));
      expect(r.minThickness.twoWay, isTrue);
      expect(r.minThickness.requiredMm, closeTo(4000 / 35, 1e-9));
      expect(r.thicknessOk, isFalse);
      expect(r.thicknessVerdict, startsWith('FAIL'));
      expect(r.thicknessVerdict, contains('114'));
      expect(r.thicknessVerdict, contains('6-2-1-3-2'));
      expect(r.thicknessVerdict, contains('a/35'));
    });

    test('the two-way divisor follows the short direction continuity', () {
      expect(
        panel(span: 4, other: 6, continuity: 0).minThickness.requiredMm,
        closeTo(4000 / 35, 1e-9),
      );
      expect(
        panel(span: 4, other: 6, continuity: 1).minThickness.requiredMm,
        closeTo(4000 / 40, 1e-9),
      );
      expect(
        panel(span: 4, other: 6, continuity: 2).minThickness.requiredMm,
        closeTo(4000 / 45, 1e-9),
      );
    });

    test('a two-way panel at 120 mm clears the 4 m short span', () {
      final r = panel(span: 4, other: 6, thickness: 120);
      expect(r.thicknessOk, isTrue);
      expect(r.thicknessVerdict, startsWith('PASS'));
    });
  });
}
