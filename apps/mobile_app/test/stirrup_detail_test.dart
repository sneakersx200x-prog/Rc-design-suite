// The tie's own numbers, and the promise that the screen's tie is the engine's
// tie.
//
// Two kinds of check here. The first computes the tie by hand from the section,
// the cover and the two bar sizes, so the formulas are tested against arithmetic
// written out in the test rather than against themselves. The second holds the
// engine to it: every row's quantity and count must be the tie object's, and the
// tie's cut length must be the number his workbook's own cell holds (1.76 m on a
// 450 square with a 25 mm cover, 1.96 m on a 500), which is the check that says
// this detail did not quietly become a different formula.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/design/tie_detail_drawing.dart';
import 'package:astruct/stirrup_detail.dart';

void main() {
  group('the tie by hand', () {
    test('a 450 square: 400 outside, two 80 mm hooks, 1.76 m of bar', () {
      final t = StirrupDetail.of(
        bMm: 450,
        hMm: 450,
        coverMm: 25,
        diaMm: 8,
        barDiaMm: 16,
        spacingMidMm: 200,
        spacingEndMm: 100,
        count: 64,
        innerTieCount: 1,
      );
      expect(t.shape, TieShape.square);
      expect(t.widthNetMm, 400);
      expect(t.depthNetMm, 400);
      expect(t.perimeterMm, 1600);
      expect(t.hook.angleDeg, 135);
      expect(t.hook.returnMm, 80);
      expect(t.cutLengthMm, 1760);
      expect(t.cutLengthM, 1.76);
      // 8 mm bar: 64 / 162.2 kg per metre.
      expect(t.outerKg, closeTo(64 * 1.76 * 64 / 162.2, 1e-9));
      expect(t.innerKg, closeTo(t.outerKg * 0.6, 1e-9));
      expect(t.totalKg, closeTo(t.outerKg * 1.6, 1e-9));
      expect(t.oneSpacing, isFalse);
    });

    test('a 500 by 300 is a rectangle, not a square', () {
      final t = StirrupDetail.of(
        bMm: 500,
        hMm: 300,
        coverMm: 25,
        diaMm: 8,
        barDiaMm: 16,
        spacingMidMm: 200,
        spacingEndMm: 200,
        count: 10,
        innerTieCount: 0,
      );
      expect(t.shape, TieShape.rectangle);
      expect(t.widthNetMm, 450);
      expect(t.depthNetMm, 250);
      expect(t.perimeterMm, 1400);
      expect(t.cutLengthMm, 1560);
      expect(t.oneSpacing, isTrue);
    });

    test('a circular tie measures its circumference on the outside face', () {
      final t = StirrupDetail.circular(
        diameterMm: 600,
        coverMm: 40,
        diaMm: 10,
        barDiaMm: 20,
        spacingMidMm: 200,
        spacingEndMm: 100,
        count: 30,
        innerTieCount: 0,
      );
      expect(t.shape, TieShape.circle);
      expect(t.widthNetMm, 520);
      expect(t.depthNetMm, 520);
      expect(t.perimeterMm, closeTo(3.141592653589793 * 520, 1e-9));
      // 10 dia: the return is 100 mm, so the 75 mm floor does not bind.
      expect(t.hook.returnMm, 100);
      expect(t.cutLengthMm, closeTo(3.141592653589793 * 520 + 200, 1e-9));
    });

    test('the hook is bent around the bar, not beside it', () {
      final t = StirrupDetail.of(
        bMm: 450,
        hMm: 450,
        coverMm: 25,
        diaMm: 8,
        barDiaMm: 16,
        spacingMidMm: 200,
        spacingEndMm: 100,
        count: 1,
        innerTieCount: 0,
      );
      // The bend's centreline sits half a tie and half a bar out, which is the
      // radius that touches the bar it turns around.
      expect(t.hook.bendRadiusMm, 12);
      expect(t.hook.wrapsTheBar, isTrue);
      expect(t.hook.returnMm, 10 * t.diaMm);
    });

    test('the return follows the diameter, and so does the label', () {
      StirrupDetail tieAt(double d) => StirrupDetail.of(
        bMm: 450,
        hMm: 450,
        coverMm: 25,
        diaMm: d,
        barDiaMm: 16,
        spacingMidMm: 200,
        spacingEndMm: 100,
        count: 10,
        innerTieCount: 0,
      );
      // The number on the drawing is computed from the bar, not typed into it:
      // change the tie and the dimension follows.
      expect(tieAt(8).hook.returnMm, 80);
      expect(TieDetailLabels.of(tieAt(8)).hookReturn, '10Ø = 80');
      expect(TieDetailLabels.of(tieAt(8)).diameter, 'Ø8');

      expect(tieAt(10).hook.returnMm, 100);
      expect(TieDetailLabels.of(tieAt(10)).hookReturn, '10Ø = 100');
      expect(TieDetailLabels.of(tieAt(10)).diameter, 'Ø10');
      // Two returns of 20 mm more each: the cut grows by 40 mm and no more.
      expect(tieAt(10).cutLengthMm - tieAt(8).cutLengthMm, 40);
    });

    test('the return keeps his 75 mm floor, so a 6 mm tie still hooks 75', () {
      expect(tieHookReturnMm(6), 75);
      expect(tieHookReturnMm(8), 80);
      expect(tieHookReturnMm(12), 120);
    });
  });

  group('the engine quantifies the tie it draws', () {
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));

    test('every row: length, count and weight are the tie object\'s', () {
      expect(design.groups, isNotEmpty);
      for (final g in design.groups) {
        expect(g.stirrupLengthM, g.tie.cutLengthM, reason: '${g.code} length');
        expect(g.stirrupCount, g.tie.count, reason: '${g.code} count');
        expect(
          g.stirrupSteelKg,
          closeTo(g.tie.totalKg, 1e-9),
          reason: '${g.code} steel',
        );
      }
    });

    test('every row: the tie is cut from this row\'s section and cover', () {
      for (final g in design.groups) {
        expect(g.tie.bMm, g.bMm, reason: '${g.code} width');
        expect(g.tie.hMm, g.hMm, reason: '${g.code} depth');
        expect(g.tie.coverMm, design.config.coverMm, reason: '${g.code} cover');
        expect(
          g.tie.widthNetMm,
          g.bMm - 2 * design.config.coverMm,
          reason: '${g.code} net width',
        );
        expect(
          g.tie.depthNetMm,
          g.hMm - 2 * design.config.coverMm,
          reason: '${g.code} net depth',
        );
        // The hook wraps the longitudinal bar this row actually has.
        expect(g.tie.barDiaMm, g.barDiaMm, reason: '${g.code} bar');
        expect(g.tie.spacingMidMm, g.stirrupMidMm, reason: '${g.code} s mid');
        expect(g.tie.spacingEndMm, g.stirrupEndMm, reason: '${g.code} s end');
        expect(g.tie.hook.wrapsTheBar, isTrue, reason: g.code);
        // A closed tie in a column is hooked at 135 degrees with a 10 dia
        // return: never a 90 degree hook, which is not a closed tie.
        expect(g.tie.hook.angleDeg, 135, reason: '${g.code} hook angle');
        expect(
          g.tie.hook.returnMm,
          math.max(10 * g.stirrupDiaMm, 75),
          reason: '${g.code} hook return',
        );
      }
    });

    test('the cut length is still the workbook\'s number', () {
      // Columns sheet, build311, the cached cut-length cells, by section: 1.16 m
      // on the 300, 1.56 m on the 400, 1.76 m on the 450 and 1.96 m on the 500,
      // all with a 25 mm cover and a dia 8 tie. Held here as his numbers, not as
      // this file's formula run again.
      const workbookCut = <int, double>{
        300: 1.16,
        400: 1.56,
        450: 1.76,
        500: 1.96,
      };
      for (final g in design.groups) {
        final want = workbookCut[g.bMm.round()];
        expect(
          want,
          isNotNull,
          reason: '${g.code} on ${g.bMm} has no cell here',
        );
        expect(
          g.tie.cutLengthM,
          closeTo(want!, 1e-9),
          reason: '${g.code} on ${g.bMm}',
        );
      }
    });

    test('the zones add up to the count the schedule prints', () {
      // The elevation's zones and the schedule's count are one arithmetic: so
      // many at each end of a storey, so many in the middle, over the storeys,
      // plus the closing tie.
      for (final g in design.groups) {
        final t = g.tie;
        expect(t.hasZones, isTrue, reason: g.code);
        expect(t.count, t.countFromZones, reason: '${g.code} zones vs count');
        expect(
          t.tiesPerStorey,
          2 * t.endZoneTies + t.midZoneTies,
          reason: g.code,
        );
        expect(t.storeys, greaterThan(0), reason: g.code);
        // The ties in the end zones sit at the end spacing, and there are as
        // many of them as the confinement length allows.
        expect(
          t.endZoneTies,
          (t.confineLengthMm / t.spacingEndMm).ceil(),
          reason: g.code,
        );
      }
    });

    test('the inner-tie allowance is still his 0.6 per inner tie', () {
      for (final g in design.groups) {
        final inner = (g.barCount > 6 ? 1 : 0) + (g.barCount >= 12 ? 1 : 0);
        expect(g.tie.innerTieCount, inner, reason: g.code);
        expect(
          g.tie.innerKg,
          closeTo(g.tie.outerKg * 0.6 * inner, 1e-9),
          reason: g.code,
        );
      }
    });
  });
}
