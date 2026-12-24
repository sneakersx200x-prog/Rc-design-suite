// The layout suggestion, checked against the rules it claims to follow.
//
// The bay bound is the one number that decides the whole grid, so it is checked
// twice: against its own algebra, and against the slab engine the app designs
// with - if the two ever disagree, a bay this screen calls acceptable is one the
// slab screen will not carry, and that is the kind of error that reaches a
// drawing.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/layout_engine.dart';

SiteInput rectangle({
  double w = 20,
  double d = 15,
  double thickness = 140,
  double? minBay,
}) => SiteInput(
  boundary: rectangleBoundary(w, d),
  floors: 5,
  liveLoadKnm2: 2.0,
  slabThicknessMm: thickness,
  fyMpa: 400,
  fcuMpa: 30,
  minBayM: minBay,
  use: 'residential',
);

double _sumTributary(LayoutSuggestion s) =>
    s.columns.fold<double>(0, (a, c) => a + c.tributaryM2);

void main() {
  group('the bay bound', () {
    test('is the slab expression solved for the short span', () {
      // t = s (0.85 + fy/1600) / (15 + 25/1 + 10 * 0) at fy 400, t 140.
      final s = maxShortSpanForThicknessM(
        thicknessMm: 140,
        fyMpa: 400,
        ratio: 1,
        betaP: 0,
      );
      expect(s, closeTo(140 * 40 / (1000 * 1.1), 1e-12));
      expect(s, closeTo(5.0909, 1e-3));
    });

    test('the equation matches the clause worked by hand, on every continuity case', () {
      // beta_p is the continuous share of the perimeter: n edges of length l and
      // o edges of length s against 2(s+l).
      for (final c in [
        [0, 0],
        [1, 0],
        [0, 1],
        [1, 1],
        [2, 0],
        [2, 1],
        [1, 2],
        [2, 2],
      ]) {
        for (final spans in [
          [4.0, 5.0],
          [4.0, 4.0],
        ]) {
          final a = spans[0], b = spans[1];
          final bp = (c[0] * b + c[1] * a) / (2 * (a + b));
          final byHand =
              a * 1000 * (0.85 + 400 / 1600) / (15 + 25 / (b / a) + 10 * bp);
          final mine = panelThickness(
            shortSpanM: a,
            longSpanM: b,
            fyMpa: 400,
            shortContinuity: c[0],
            longContinuity: c[1],
          ).eqMm;
          expect(
            mine,
            closeTo(byHand, 1e-9),
            reason: 'panel $a x $b, continuity ${c[0]}/${c[1]}',
          );
        }
      }
    });

    test('a square bay carries more than a 2:1 bay of the same short span', () {
      // 100 mm keeps both bounds under the 6 m the equation covers, so the
      // aspect ratio is the only thing changing between them.
      final square = maxShortSpanForThicknessM(
        thicknessMm: 100,
        fyMpa: 400,
        ratio: 1,
        betaP: 0,
      );
      final long = maxShortSpanForThicknessM(
        thicknessMm: 100,
        fyMpa: 400,
        ratio: 2,
        betaP: 0,
      );
      expect(long, lessThan(square));
      expect(long, closeTo(100 * 27.5 / 1100, 1e-9));
    });

    test('the bound never leaves the 6 m the equation covers', () {
      // A thick slab carries 6.55 m by the equation, but the equation's own
      // condition stops at 6 m, so the bay does too.
      final square = maxShortSpanForThicknessM(
        thicknessMm: 180,
        fyMpa: 400,
        ratio: 1,
        betaP: 0,
      );
      final long = maxShortSpanForThicknessM(
        thicknessMm: 180,
        fyMpa: 400,
        ratio: 2,
        betaP: 0,
      );
      expect(square, lessThan(6.0));
      expect(square, closeTo(6.0, 1e-5));
      expect(long, closeTo(3.0, 1e-5));
    });

    test('a panel is held to both limits, and the larger one governs', () {
      // 5 x 5 m, interior: Eq 4-82 gives 137.5 mm, a/45 gives 111.1 mm, so the
      // equation governs. The two are reported apart, never merged.
      final p = panelThickness(
        shortSpanM: 5,
        longSpanM: 5,
        fyMpa: 400,
        shortContinuity: 2,
        longContinuity: 2,
      );
      // beta_p = 1, so the equation's denominator is 15 + 25 + 10 = 50.
      expect(p.eqMm, closeTo(5000 * 1.1 / 50, 1e-6));
      expect(p.ratioMm, closeTo(5000 / 45, 1e-6));
      expect(p.requiredMm, closeTo(p.ratioMm, 1e-6));
    });

    test(
      'the a/divisor minimum governs when the equation comes out under it',
      () {
        // A simply supported 3 x 3 m panel, no continuous edge: beta_p = 0, so
        // Eq 4-82 gives 3000 x 1.1 / 40 = 82.5 mm, and a/35 gives 85.71 mm. The
        // ratio governs, and the 80 mm floor of cl. 6-2-1-2-2 sits under both.
        final p = panelThickness(
          shortSpanM: 3,
          longSpanM: 3,
          fyMpa: 400,
          shortContinuity: 0,
          longContinuity: 0,
        );
        expect(p.eqMm, closeTo(3000 * 1.1 / 40, 1e-6));
        expect(p.ratioMm, closeTo(3000 / 35, 1e-6));
        expect(p.floorMm, 80);
        expect(p.requiredMm, closeTo(3000 / 35, 1e-6));
        expect(p.governedBy, 'a/35');
      },
    );

    test(
      'the floor is 80 mm, and 120 where the slab carries live or dynamic load',
      () {
        // A 1.40 m panel: every clause gives under 80, so the floor is the number.
        final small = panelThickness(
          shortSpanM: 1.4,
          longSpanM: 1.4,
          fyMpa: 400,
          shortContinuity: 2,
          longContinuity: 2,
        );
        expect(small.requiredMm, 80);
        expect(small.governedBy, 'floor');
        final live = panelThickness(
          shortSpanM: 1.4,
          longSpanM: 1.4,
          fyMpa: 400,
          shortContinuity: 2,
          longContinuity: 2,
          dynamicOrMovingLoads: true,
        );
        expect(live.requiredMm, 120);
        expect(live.governedBy, 'floor');
      },
    );

    test(
      'at 6.00 m the equation is out of its licence and the panel says so',
      () {
        final six = panelThickness(
          shortSpanM: 6.0,
          longSpanM: 6.0,
          fyMpa: 400,
          shortContinuity: 2,
          longContinuity: 2,
        );
        expect(six.eq482Applicable, isFalse);
        // a/45 = 6000/45 = 133.33 mm, and that is what governs.
        expect(six.ratioMm, closeTo(6000 / 45, 1e-6));
        expect(six.requiredMm, closeTo(6000 / 45, 1e-6));
        expect(six.governedBy, 'a/45');
      },
    );

    test('a panel past 6 m or under a heavy load is outside both clauses, and says so', () {
      expect(panelWithinClause(shortSpanM: 5, longSpanM: 7), isFalse);
      expect(
        panelWithinClause(shortSpanM: 5, longSpanM: 5, liveKnm2: 6),
        isFalse,
      );
      expect(
        panelWithinClause(shortSpanM: 5, longSpanM: 5, liveKnm2: 5),
        isTrue,
      );
      // Outside the clause the number is still reported for the reader, but it
      // is not a size: the panel needs a deflection calculation.
      final past = twoWayThicknessRequiredMm(
        shortSpanM: 5,
        longSpanM: 7,
        fyMpa: 400,
        shortContinuity: 2,
        longContinuity: 2,
      );
      expect(past, greaterThan(0));
    });

    test('a longer panel never comes out thinner by the equation', () {
      // Same 4.00 m short span, both ends continuous, growing long span. The
      // equation's own number rises with the aspect ratio; the 100 mm floor is
      // what keeps the square panel from dropping under it, so the comparison is
      // made on the equation before the floor.
      var previous = 0.0;
      for (final long in [4.0, 5.0, 6.0, 7.0]) {
        final eq = panelThickness(
          shortSpanM: 4,
          longSpanM: long,
          fyMpa: 400,
          shortContinuity: 2,
          longContinuity: 2,
        ).eqMm;
        expect(
          eq,
          greaterThan(previous),
          reason: '4.00 x $long m came out thinner than the panel before it',
        );
        previous = eq;
      }
      // 4.00 x 7.00 m, both ends continuous: beta_p = 22/22 = 1.
      expect(previous, closeTo(4000 * 1.1 / (15 + 25 / 1.75 + 10), 1e-6));
    });
  });

  group('every grid sits on the plot it was drawn for', () {
    // The failure this pins: a plan whose bay labels summed to 20.00 m on an
    // 18.00 m plot, which puts columns outside the ground.
    final cases = <String, List<SitePoint>>{
      '20 x 15': [
        const SitePoint(0, 0),
        const SitePoint(20, 0),
        const SitePoint(20, 15),
        const SitePoint(0, 15),
      ],
      '18 x 12': [
        const SitePoint(0, 0),
        const SitePoint(18, 0),
        const SitePoint(18, 12),
        const SitePoint(0, 12),
      ],
      'L 20 x 15': [
        const SitePoint(0, 0),
        const SitePoint(20, 0),
        const SitePoint(20, 15),
        const SitePoint(6, 15),
        const SitePoint(6, 20),
        const SitePoint(0, 20),
      ],
      'triangle': [
        const SitePoint(0, 0),
        const SitePoint(24, 0),
        const SitePoint(12, 14),
      ],
    };

    for (final entry in cases.entries) {
      test(
        '${entry.key}: the bays add up to the plot, and every column is inside it',
        () {
          final s = suggestColumnLayout(
            SiteInput(
              boundary: entry.value,
              floors: 5,
              liveLoadKnm2: 2.0,
              slabThicknessMm: 140,
              fyMpa: 400,
              fcuMpa: 30,
            ),
          );
          // The extent of the plot along the grid's own axes.
          double extent(SitePoint axis) {
            var lo = double.infinity, hi = -double.infinity;
            for (final p in entry.value) {
              final d = p.dot(axis);
              if (d < lo) lo = d;
              if (d > hi) hi = d;
            }
            return hi - lo;
          }

          final alongU = s.baysU.fold<double>(0, (a, b) => a + b);
          final alongV = s.baysV.fold<double>(0, (a, b) => a + b);
          expect(
            alongU,
            closeTo(extent(s.axisU), 1e-6),
            reason: 'the bays across U do not add up to the plot',
          );
          expect(
            alongV,
            closeTo(extent(s.axisV), 1e-6),
            reason: 'the bays across V do not add up to the plot',
          );

          for (final c in s.columns) {
            expect(
              pointInPolygon(entry.value, c.at),
              isTrue,
              reason: 'column ${c.id} at ${c.at} stands outside the plot',
            );
          }
        },
      );
    }
  });

  group('a 20 x 15 m plot, 140 mm slab', () {
    late LayoutSuggestion s;
    setUpAll(() => s = suggestColumnLayout(rectangle()));

    test('is 4 bays by 3, every bay inside the slab bound', () {
      expect(s.baysU.length, 4);
      expect(s.baysV.length, 3);
      for (final b in [...s.baysU, ...s.baysV]) {
        expect(b, closeTo(5.0, 1e-9));
        expect(b, lessThanOrEqualTo(s.maxShortSpanM + 1e-9));
      }
    });

    test('puts 20 columns on the 5 x 4 intersections: 4 corners, 10 edge, 6 inside', () {
      expect(s.columns.length, 20);
      expect(s.columns.where((c) => c.kind == 'corner').length, 4);
      expect(s.columns.where((c) => c.kind == 'edge').length, 10);
      expect(s.columns.where((c) => c.kind == 'interior').length, 6);
    });

    test('every column stands inside the plot', () {
      for (final c in s.columns) {
        expect(
          pointInPolygon(s.boundary, c.at),
          isTrue,
          reason: '${c.id} at ${c.at}',
        );
        // A corner or edge column stands on the boundary itself; an interior
        // one is clear of it.
        if (c.kind == 'interior') {
          expect(c.edgeDistanceM, greaterThanOrEqualTo(kEdgeClearanceM));
        } else {
          expect(c.edgeDistanceM, lessThan(1e-6));
        }
      }
    });

    test('the tributary areas add up to the plot', () {
      expect(_sumTributary(s), closeTo(300, 1e-6));
      for (final c in s.columns) {
        expect(c.tributaryM2, greaterThan(0));
      }
    });

    test('every panel passes the thickness it was planned against', () {
      expect(s.panels.length, 12);
      for (final p in s.panels) {
        expect(
          p.thicknessOk,
          isTrue,
          reason: 'panel ${p.i},${p.j} needs ${p.thicknessRequiredMm}',
        );
        expect(p.thicknessRequiredMm, lessThanOrEqualTo(140 + 1e-6));
        expect(p.twoWay, isTrue);
      }
    });

    test(
      'carries the load the live load and the floors put on each column',
      () {
        final total = s.columns.fold<double>(0, (a, c) => a + c.liveLoadKN);
        expect(total, closeTo(300 * 5 * 2.0, 1e-6));
      },
    );

    test('says why, and names the fy correction it made', () {
      expect(s.reasons, isNotEmpty);
      // The sub-clause is 4-3-1-3-2: 4-3-1-5-2 is not in the print, and the
      // replacement is recorded in /workspace/citation-verification.md. This
      // asserted the old number until the register was read.
      expect(s.reasons.any((r) => r.source.contains('4-3-1-3-2')), isTrue);
      expect(s.hasSevereWarning, isFalse);
      // The project is at fy 400, not the 420 the table is stated for, so the
      // one warning is the correction the page prints, applied as printed - not
      // a defect in the grid.
      expect(s.warnings.length, 1);
      expect(s.warnings.single.text, contains('prints "divide by Eq (4-81)"'));
      expect(s.warnings.single.text, contains('divided by 0.40 + fy/700'));
      expect(s.warnings.single.text, contains('400'));
    });

    test('is a grid the Model screen can take', () {
      expect(s.fitsModelGrid, isTrue);
      expect(s.angleDeg.abs(), lessThan(1e-9));
    });
  });

  group('an L-shaped plot', () {
    late LayoutSuggestion s;
    setUpAll(
      () => s = suggestColumnLayout(
        SiteInput(
          boundary: lBoundary(20, 15, 6, 5),
          floors: 4,
          liveLoadKnm2: 3.0,
          slabThicknessMm: 150,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      ),
    );

    test('is not assumed to be a rectangle', () {
      expect(s.fitsModelGrid, isFalse);
      expect(s.boundary.length, 6);
    });

    test('keeps every column inside the L', () {
      for (final c in s.columns) {
        expect(
          pointInPolygon(s.boundary, c.at),
          isTrue,
          reason: '${c.id} at ${c.at}',
        );
      }
    });

    test('its tributary areas still add up to the L area', () {
      expect(s.areaM2, closeTo(20 * 15 - 6 * 5, 1e-9));
      expect(_sumTributary(s), closeTo(s.areaM2, 1e-6));
    });

    test('stands columns at the six corners of the L', () {
      final corners = s.columns.where((c) => c.kind == 'corner').toList();
      expect(corners.length, 6);
      for (final v in s.boundary) {
        expect(
          corners.any((c) => c.at.distanceTo(v) < 1e-6),
          isTrue,
          reason: 'corner $v has no column',
        );
      }
    });

    test('no panel is over the two-way limit', () {
      for (final p in s.panels) {
        if (p.cutByBoundary) continue;
        expect(p.ratio, lessThanOrEqualTo(kTwoWayRatioLimit + 1e-9));
      }
      expect(s.hasSevereWarning, isFalse);
    });
  });

  group('a triangle', () {
    late LayoutSuggestion s;
    setUpAll(
      () => s = suggestColumnLayout(
        SiteInput(
          boundary: triangleBoundary(24, 14, 10),
          floors: 3,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 130,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      ),
    );

    test('lays out inside the triangle, with the area it actually has', () {
      expect(s.areaM2, closeTo(0.5 * 24 * 14, 1e-9));
      expect(_sumTributary(s), closeTo(s.areaM2, 1e-6));
      for (final c in s.columns) {
        expect(
          pointInPolygon(s.boundary, c.at),
          isTrue,
          reason: '${c.id} at ${c.at}',
        );
      }
    });

    test('has a column at each of its three corners', () {
      expect(s.columns.where((c) => c.kind == 'corner').length, 3);
    });

    test('does not call a panel cut to a triangle a one-way panel', () {
      final cut = s.panels.where((p) => p.cutByBoundary).toList();
      expect(cut, isNotEmpty);
      expect(s.hasSevereWarning, isFalse);
    });
  });

  group('a plot turned off the axes', () {
    test('turns the grid with it and keeps the area', () {
      const side = 18.0;
      const deg = 30.0;
      final a = deg * math.pi / 180;
      // A square 18 x 18 turned 30 degrees about its centre.
      final pts = [
        for (final p in rectangleBoundary(side, side))
          SitePoint(
            (p.x - side / 2) * math.cos(a) -
                (p.y - side / 2) * math.sin(a) +
                side / 2,
            (p.x - side / 2) * math.sin(a) +
                (p.y - side / 2) * math.cos(a) +
                side / 2,
          ),
      ];
      final s = suggestColumnLayout(
        SiteInput(
          boundary: pts,
          floors: 5,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 140,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      );
      expect(s.areaM2, closeTo(side * side, 1e-6));
      expect(_sumTributary(s), closeTo(side * side, 1e-6));
      // The grid is parallel to one of the square's sides, which is 30 degrees.
      final off = s.angleDeg % 90;
      expect(
        (off - 30).abs() < 0.5 || (off - 60).abs() < 0.5,
        isTrue,
        reason: 'angle ${s.angleDeg}',
      );
      expect(s.fitsModelGrid, isFalse);
    });
  });

  group('the spacing between two columns', () {
    double closest(LayoutSuggestion s) {
      var best = double.infinity;
      for (var i = 0; i < s.columns.length; i++) {
        for (var j = i + 1; j < s.columns.length; j++) {
          final d = s.columns[i].at.distanceTo(s.columns[j].at);
          if (d < best) best = d;
        }
      }
      return best;
    }

    test('is computed from the column and its footing, not typed in', () {
      // column + 200 mm projection each side + 300 mm between two footings.
      expect(kDefaultColumnSideM, 0.50);
      expect(kFootingProjectionM, 0.20);
      expect(kFootingWorkingGapM, 0.30);
      expect(minColumnSpacingM, closeTo(1.20, 1e-12));
      // A 300 mm column allows 1.00 m, a 700 mm one 1.50 m: the limit follows
      // the column the project actually has.
      expect(minColumnSpacingFor(0.30), closeTo(1.00, 1e-12));
      expect(minColumnSpacingFor(0.70), closeTo(1.40, 1e-12));
    });

    test('a narrower column tightens the limit and the layout follows it', () {
      final wide = suggestColumnLayout(
        SiteInput(
          boundary: triangleBoundary(24, 14, 10),
          floors: 3,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 130,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      );
      final narrow = suggestColumnLayout(
        SiteInput(
          boundary: triangleBoundary(24, 14, 10),
          floors: 3,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 130,
          fyMpa: 400,
          fcuMpa: 30,
          columnSideM: 0.30,
        ),
      );
      expect(narrow.minSpacingM, closeTo(1.00, 1e-12));
      expect(narrow.closestPairM, greaterThanOrEqualTo(1.00 - 1e-9));
      expect(wide.minSpacingM, closeTo(1.20, 1e-12));
      expect(narrow.closestPairM, lessThanOrEqualTo(wide.closestPairM + 1e-9));
    });

    // Every shape the screen offers, plus a hand-entered polygon: no pair of
    // columns may be closer than the rule, whatever the boundary.
    final shapes = <String, List<SitePoint>>{
      'rectangle': rectangleBoundary(20, 15),
      'L': lBoundary(20, 15, 6, 5),
      'triangle': triangleBoundary(24, 14, 10),
      'pentagon': const [
        SitePoint(0, 0),
        SitePoint(18, 0),
        SitePoint(22, 8),
        SitePoint(11, 13),
        SitePoint(0, 9),
      ],
      'narrow': rectangleBoundary(26, 9),
      'small': rectangleBoundary(8, 7),
    };

    for (final entry in shapes.entries) {
      test('holds on a ${entry.key} plot', () {
        final s = suggestColumnLayout(
          SiteInput(
            boundary: entry.value,
            floors: 5,
            liveLoadKnm2: 2.0,
            slabThicknessMm: 140,
            fyMpa: 400,
            fcuMpa: 30,
          ),
        );
        expect(
          s.closestPairM,
          greaterThanOrEqualTo(minColumnSpacingM - 1e-9),
          reason:
              '${entry.key}: closest pair ${s.closestPair} at ${s.closestPairM} m',
        );
        expect(closest(s), closeTo(s.closestPairM, 1e-9));
        expect(
          s.hasSevereWarning,
          isFalse,
          reason: '${entry.key} warns: ${s.warnings.map((w) => w.text)}',
        );
      });
    }

    test('the L shape had a 1.00 m pair and now has none', () {
      final s = suggestColumnLayout(
        SiteInput(
          boundary: lBoundary(20, 15, 6, 5),
          floors: 4,
          liveLoadKnm2: 3.0,
          slabThicknessMm: 150,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      );
      // The notch corner and the grid line 1.00 m inside it used to stand as two
      // columns; one of them is gone.
      expect(s.mergedCandidates, greaterThanOrEqualTo(1));
      expect(s.closestPairM, greaterThanOrEqualTo(minColumnSpacingM - 1e-9));
      expect(s.columns.length, 20);
    });

    test('a pair closer than the rule is merged, and the survivor carries the area', () {
      final s = suggestColumnLayout(
        SiteInput(
          boundary: lBoundary(20, 15, 6, 5),
          floors: 4,
          liveLoadKnm2: 3.0,
          slabThicknessMm: 150,
          fyMpa: 400,
          fcuMpa: 30,
        ),
      );
      expect(_sumTributary(s), closeTo(s.areaM2, 1e-6));
      // Every column still carries floor: the merged one carries both cells.
      expect(s.columns.every((c) => c.tributaryM2 > 0.5), isTrue);
    });

    test(
      'the gap a merge leaves on the boundary is filled, not left as a warning',
      () {
        final s = suggestColumnLayout(
          SiteInput(
            boundary: lBoundary(20, 15, 6, 5),
            floors: 4,
            liveLoadKnm2: 3.0,
            slabThicknessMm: 150,
            fyMpa: 400,
            fcuMpa: 30,
          ),
        );
        // The notch edge lost its 15.00 m column to the merge, which left a 6.00 m
        // run against a 5.00 m bay; a column is put back in the middle of it.
        expect(
          s.warnings.any((w) => w.text.contains('longer than a bay')),
          isFalse,
          reason: s.warnings.map((w) => w.text).join(' | '),
        );
        expect(
          s.reasons.any((r) => r.text.contains('put back along the boundary')),
          isTrue,
        );
        // Every edge run is now within a bay.
        expect(s.closestPairM, greaterThanOrEqualTo(minColumnSpacingM - 1e-9));
      },
    );

    test(
      'a pair whose footings would touch is named for the footings module',
      () {
        final tri = suggestColumnLayout(
          SiteInput(
            boundary: triangleBoundary(24, 14, 10),
            floors: 3,
            liveLoadKnm2: 2.0,
            slabThicknessMm: 130,
            fyMpa: 400,
            fcuMpa: 30,
          ),
        );
        expect(tri.combinedFootingPairs, isNotEmpty);
        for (final p in tri.combinedFootingPairs) {
          expect(p.distanceM, lessThan(kCombinedFootingSpacingM));
          expect(
            tri.warnings.any((w) => w.text.contains('${p.a} and ${p.b}')),
            isTrue,
          );
        }
        // The rectangle is clear of the threshold.
        final rect = suggestColumnLayout(rectangle());
        expect(rect.combinedFootingPairs, isEmpty);
      },
    );

    test('the engineer can set his own spacing, and it is enforced', () {
      final s = suggestColumnLayout(
        SiteInput(
          boundary: rectangleBoundary(20, 15),
          floors: 5,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 140,
          fyMpa: 400,
          fcuMpa: 30,
          minSpacingM: 6.0,
        ),
      );
      expect(s.minSpacingM, 6.0);
      expect(s.closestPairM, greaterThanOrEqualTo(6.0 - 1e-9));
    });
  });

  group('missing inputs', () {
    test('no slab thickness means no suggestion', () {
      final s = SiteInput(
        boundary: rectangleBoundary(20, 15),
        floors: 5,
        liveLoadKnm2: 2.0,
        slabThicknessMm: null,
        fyMpa: 400,
        fcuMpa: 30,
      );
      expect(s.isComplete, isFalse);
      expect(() => suggestColumnLayout(s), throwsStateError);
    });

    test('no live load means no suggestion', () {
      final s = SiteInput(
        boundary: rectangleBoundary(20, 15),
        floors: 5,
        liveLoadKnm2: null,
        slabThicknessMm: 140,
        fyMpa: 400,
        fcuMpa: 30,
      );
      expect(s.problems().any((p) => p.contains('Live load')), isTrue);
      expect(() => suggestColumnLayout(s), throwsStateError);
    });

    test('a boundary that crosses itself is refused', () {
      final s = SiteInput(
        boundary: const [
          SitePoint(0, 0),
          SitePoint(10, 10),
          SitePoint(10, 0),
          SitePoint(0, 10),
        ],
        floors: 5,
        liveLoadKnm2: 2.0,
        slabThicknessMm: 140,
        fyMpa: 400,
        fcuMpa: 30,
      );
      expect(s.isComplete, isFalse);
    });

    test('no smallest bay means no lower limit, and it says so', () {
      final s = suggestColumnLayout(rectangle());
      expect(
        s.reasons.any((r) => r.text.contains('No smallest bay was entered')),
        isTrue,
      );
    });

    test(
      'a smallest bay the slab cannot carry is reported, not quietly dropped',
      () {
        final s = suggestColumnLayout(rectangle(w: 12, d: 12, minBay: 5.0));
        expect(s.hasSevereWarning, isTrue);
        expect(s.warnings.any((w) => w.text.contains('smallest bay')), isTrue);
        // What it did give is still inside the slab bound: the short span of a
        // bay, at that bay's own aspect ratio, is what the thickness carries.
        final short = [...s.baysU, ...s.baysV].reduce(math.min);
        final long = [...s.baysU, ...s.baysV].reduce(math.max);
        final allowed = maxShortSpanForThicknessM(
          thicknessMm: 140,
          fyMpa: 400,
          ratio: long / short,
          betaP: 0,
        );
        expect(short, lessThanOrEqualTo(allowed + 1e-9));
        expect(short, lessThan(5.0));
      },
    );
  });

  group('an opening in the slab', () {
    final opening = [
      const SitePoint(8, 5),
      const SitePoint(12, 5),
      const SitePoint(12, 10),
      const SitePoint(8, 10),
    ];

    test('takes its grid positions out, and its floor out of the columns', () {
      final without = suggestColumnLayout(rectangle());
      final with_ = suggestColumnLayout(
        SiteInput(
          boundary: rectangleBoundary(20, 15),
          floors: 5,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 140,
          fyMpa: 400,
          fcuMpa: 30,
          openings: [opening],
        ),
      );
      // The 10.00, 5.00 and 10.00, 10.00 intersections are inside the hole.
      expect(with_.columnCount, lessThan(without.columnCount));
      expect(with_.columnsInOpening, greaterThan(0));
      for (final c in with_.columns) {
        expect(
          pointInPolygon(opening, c.at),
          isFalse,
          reason: '${c.id} stands in the opening',
        );
      }
      // The hole's floor is not carried: the tributary areas add up to the plot
      // less the opening.
      expect(_sumTributary(with_), closeTo(300 - 20, 1e-6));
      expect(with_.openingAreaM2, closeTo(20, 1e-9));
      expect(with_.reasons.any((r) => r.text.contains('opening')), isTrue);
    });

    test('with no opening the same plot keeps its columns', () {
      final s = suggestColumnLayout(rectangle());
      expect(s.columnsInOpening, 0);
      expect(_sumTributary(s), closeTo(300, 1e-6));
    });
  });

  group('hand edits', () {
    test('the areas follow the columns that are on the plan', () {
      final boundary = rectangleBoundary(20, 15);
      final pts = [
        const SitePoint(0, 0),
        const SitePoint(20, 0),
        const SitePoint(20, 15),
        const SitePoint(0, 15),
      ];
      final four = tributaryAreas(boundary: boundary, points: pts);
      expect(four.fold<double>(0, (a, b) => a + b), closeTo(300, 1e-6));
      // Take one out: its area goes to the others, and the total is unchanged.
      final three = tributaryAreas(
        boundary: boundary,
        points: pts.sublist(0, 3),
      );
      expect(three.fold<double>(0, (a, b) => a + b), closeTo(300, 1e-6));
      expect(three.first, greaterThan(four.first));
    });

    test('a hand-placed column is refused where it cannot stand', () {
      final boundary = rectangleBoundary(20, 15);
      final existing = [const SitePoint(5, 5), const SitePoint(10, 5)];
      expect(
        columnPlacementProblem(
          at: const SitePoint(15, 10),
          boundary: boundary,
          existing: existing,
        ),
        isNull,
      );
      expect(
        columnPlacementProblem(
          at: const SitePoint(25, 10),
          boundary: boundary,
          existing: existing,
        ),
        contains('outside'),
      );
      expect(
        columnPlacementProblem(
          at: const SitePoint(5.5, 5),
          boundary: boundary,
          existing: existing,
        ),
        contains('closer'),
      );
      final withOpening = columnPlacementProblem(
        at: const SitePoint(15, 10),
        boundary: boundary,
        existing: existing,
        openings: [
          [
            const SitePoint(13, 8),
            const SitePoint(17, 8),
            const SitePoint(17, 12),
            const SitePoint(13, 12),
          ],
        ],
      );
      expect(withOpening, contains('opening'));
    });
  });

  group('the slope', () {
    test('drops the levels and leaves the plan alone', () {
      final flat = suggestColumnLayout(rectangle());
      final sloped = suggestColumnLayout(
        SiteInput(
          boundary: rectangleBoundary(20, 15),
          floors: 5,
          liveLoadKnm2: 2.0,
          slabThicknessMm: 140,
          fyMpa: 400,
          fcuMpa: 30,
          slopePercent: 2.0,
          slopeDirectionDeg: 0,
        ),
      );
      expect(sloped.columns.length, flat.columns.length);
      expect(sloped.levelDropM, closeTo(20 * 0.02, 1e-9));
      for (final c in sloped.columns) {
        expect(c.levelOffsetM, lessThanOrEqualTo(1e-9));
        expect(c.levelOffsetM, greaterThanOrEqualTo(-20 * 0.02 - 1e-9));
      }
      expect(sloped.reasons.any((r) => r.text.contains('falls')), isTrue);
    });
  });

  group('table (4-10), the deflection waiver', () {
    test('a simply supported 6.00 m solid slab is 6000/25 = 240 mm', () {
      final w = deflectionWaiver(
        shortSpanM: 6.0,
        fyMpa: 420,
        shortContinuity: 0,
      );
      expect(w.applies, isTrue);
      expect(w.ratio, closeTo(25, 1e-9));
      expect(w.requiredMm, closeTo(240, 1e-9));
      // The clause contradicts itself at exactly six metres, and the engine
      // says so instead of deciding which paragraph wins.
      expect(w.atSixMetreBoundary, isTrue);
    });

    test('a 4.00 m slab, both ends continuous: 4000/31 = 129.03 mm', () {
      final w = deflectionWaiver(
        shortSpanM: 4.0,
        fyMpa: 420,
        shortContinuity: 2,
      );
      expect(w.ratio, closeTo(31, 1e-9));
      expect(w.requiredMm, closeTo(4000 / 31, 1e-9));
      expect(w.atSixMetreBoundary, isFalse);
    });

    test('para (b): at fy 400 the table is divided by Eq [4-81], and the correction is flagged', () {
      // The page prints a division: 25 / (0.40 + 400/700) = 34.31, a larger
      // ratio and so a thinner slab than at 420, because weaker steel means
      // more of it for the same moment. The reader is told the correction was
      // made and which way it went.
      final w = deflectionWaiver(
        shortSpanM: 4.0,
        fyMpa: 400,
        shortContinuity: 0,
      );
      expect(w.ratio, closeTo(25 / (0.40 + 400 / 700), 1e-9));
      expect(w.fyCorrectionPending, isTrue);
      final at420 = deflectionWaiver(
        shortSpanM: 4.0,
        fyMpa: 420,
        shortContinuity: 0,
      );
      expect(at420.fyCorrectionPending, isFalse);
    });

    test(
      'over 500 MPa, over 6 m, or a heavy live load: the table does not apply',
      () {
        expect(
          deflectionWaiver(
            shortSpanM: 4,
            fyMpa: 520,
            shortContinuity: 1,
          ).applies,
          isFalse,
        );
        expect(
          deflectionWaiver(
            shortSpanM: 6.5,
            fyMpa: 420,
            shortContinuity: 1,
          ).applies,
          isFalse,
        );
        expect(
          deflectionWaiver(
            shortSpanM: 4,
            fyMpa: 420,
            shortContinuity: 1,
            liveKnm2: 6,
          ).applies,
          isFalse,
        );
      },
    );
  });
}
