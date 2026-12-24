// The minimum thickness is the larger of two requirements, never one of them.
//
// 6-2-1-2-2 item 2 and 6-2-1-3-2 both print «بأية حال»: the span/depth value is
// an absolute floor. Eq 4-82 is a permission to skip the deflection
// calculation, not a licence to go under that floor. The engine applied the
// floor on its fallback route only, so a panel whose conditions held was sized
// by the equation alone and could come out under a/35 with nothing saying so.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/slab_report.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_thickness_path.dart';
import 'package:astruct/slab_two_way.dart';

/// Eq 4-82 as the engine writes it, so a test can say which of the two routes
/// is the larger without copying a number out of a run.
double _equation({
  double shortMm = 4800,
  double longMm = 5760,
  double betaP = 0.5,
  double fy = 400,
}) {
  final ratio = longMm / shortMm;
  final eq = shortMm * (0.85 + fy / 1600) / (15 + 25 / ratio + 10 * betaP);
  return eq < 100 ? 100.0 : eq;
}

SlabThickness _path({
  double shortMm = 4800,
  double longMm = 5760,
  double betaP = 0.5,
  int continuity = 0,
  double liveKnm2 = 2.0,
}) => slabThickness(
  shortMm: shortMm,
  longMm: longMm,
  liveKnm2: liveKnm2,
  fy: 400,
  betaP: betaP,
  shortContinuity: continuity,
  ordinaryUse: true,
  finishesTolerate: true,
);

void main() {
  group('the span/depth floor holds under Eq 4-82', () {
    test('the ratio governs when it is the larger', () {
      // 4800/35 = 137.1 against the equation's 129.3, with the panel's five
      // conditions all standing: the floor is what sizes it.
      final p = _path(betaP: 0.5, continuity: 0);
      expect(p.route, SlabThicknessRoute.codeEquation);
      expect(p.requiredMm, closeTo(4800 / 35, 1e-9));
      expect(p.requiredMm, greaterThan(_equation(betaP: 0.5)));
      expect(p.floorGoverns, isTrue);
      expect(p.equationFloorMm, closeTo(_equation(betaP: 0.5), 1e-9));
      // The row says which of the two set the number.
      expect(p.rowText(), contains('span/depth minimum governs'));
    });

    test('the equation governs when it is the larger', () {
      // A panel with no continuous edge: beta_p 0, so the equation asks 147.3
      // against a/35 = 137.1.
      final p = _path(betaP: 0, continuity: 0);
      expect(p.route, SlabThicknessRoute.codeEquation);
      expect(p.requiredMm, closeTo(_equation(betaP: 0), 1e-9));
      expect(p.requiredMm, greaterThan(4800 / 35));
      expect(p.floorGoverns, isFalse);
      expect(p.rowText(), isNot(contains('span/depth minimum governs')));
    });

    test('every beta_p gives the larger of the two, not one of them', () {
      for (final b in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        final p = _path(betaP: b);
        final floor = math.max(4800 / 35, 80.0);
        expect(
          p.requiredMm,
          closeTo(math.max(_equation(betaP: b), floor), 1e-9),
          reason: 'beta_p $b',
        );
      }
    });

    test('the fallback route still floors at the same value', () {
      // A 6.00 m long side is outside Eq 4-82 (spans less than six metres), so
      // the ratio route runs: the same floor, not a different one.
      final p = _path(longMm: 6000);
      expect(p.route, SlabThicknessRoute.spanDepth);
      expect(p.requiredMm, closeTo(4800 / 35, 1e-9));
    });

    test('the floor is on a, the effective short span, not on L', () {
      // a/35 on 4800 mm = 137.1; on the 5760 mm long side it would be 164.6.
      final p = _path(betaP: 0.5);
      expect(p.requiredMm, closeTo(137.14, 0.01));
      expect(p.requiredMm, isNot(closeTo(5760 / 35, 0.5)));
    });

    test('the two-way design adopts the floored thickness', () {
      // The same panel through the engine the screen uses: 137.1 required, so
      // the adopted waist rounds up to 140, not down to 130 from the equation's
      // 129.3.
      final d = designTwoWaySolid(
        shortSpan: 4.8,
        longSpan: 5.76,
        wuKnm2: 12.853,
        wDeadKnm2: 6.895,
        wLiveKnm2: 2.0,
        fcu: 25,
        fy: 400,
        coverMm: 20,
        barMm: 10,
        // Short side free, both long edges continuous: beta_p 0.455, so the
        // equation asks 130.8 and a/35 asks 137.1.
        shortContinuity: 0,
        longContinuity: 2,
      )!;
      expect(d.thicknessPath.floorGoverns, isTrue);
      expect(d.thicknessRequired, closeTo(4800 / 35, 1e-9));
      expect(d.thickness, 140);
      expect(d.thicknessOk, isTrue);
    });

    test('the slab report names the route that set the requirement', () {
      final d = designTwoWaySolid(
        shortSpan: 4.8,
        longSpan: 5.76,
        wuKnm2: 12.853,
        wDeadKnm2: 6.895,
        wLiveKnm2: 2.0,
        fcu: 25,
        fy: 400,
        coverMm: 20,
        barMm: 10,
        shortContinuity: 0,
        longContinuity: 2,
      )!;
      final doc = slabReportDoc(
        projectName: 'P',
        inputs: const SlabInputs(
          fcu: 25,
          fy: 400,
          cover: 20,
          barDiameter: 10,
          thickness: 140,
        ),
        d: d,
      );
      final row = doc.sections
          .expand((s) => s.rows)
          .firstWhere((r) => r.label == 'Thickness required');
      // The report used to call this "his own solid-slab expression", which
      // named the sheet rather than the requirement the app applied.
      expect(row.source, contains('span/depth minimum'));
      expect(row.source, contains('6-2-1-3-2'));
      expect(row.value, '137.1');
    });
  });
}
