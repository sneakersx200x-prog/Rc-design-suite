// The interaction diagram, held to the engine it is drawn from.
//
// Every number on the diagram has to come from the same section model the
// design path uses, and the diagram has to close on the axial capacity the
// design path prints. A diagram drawn from one model with a point from another
// is a failure of this file, not a rounding difference.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_biaxial_check.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_interaction.dart';

ColumnSectionInput sectionOf(ColumnGroupResult row, ColumnsConfig config) {
  final dPrime = config.coverMm + config.stirrupDiaMm + row.barDiaMm / 2;
  return ColumnSectionInput(
    depthMm: row.bMm,
    widthMm: row.hMm,
    dPrimeMm: dPrime,
    faceBars: row.barsPerFaceH,
    sideBars: row.barsPerFaceB,
    barDiaMm: row.barDiaMm,
    fcu: config.fcu!,
    fy: config.fy!,
  );
}

void main() {
  final model = BuildingModel();
  final design = modelColumnDesign(
    model,
    const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
  );

  test('the top of the diagram is the engine\'s axial capacity, number for number', () {
    expect(design.groups, isNotEmpty);
    for (final row in design.groups) {
      final curve = ColumnInteractionCurve.of(sectionOf(row, design.config));
      // The engine's own line: (0.35 fcu (A - As) + 0.67 fy As) / 1000.
      expect(
        curve.axialCapacityKN,
        closeTo(row.pCapKN, 1e-9),
        reason:
            '${row.code}: the diagram closed on a different axial than the row',
      );
      // And the diagram ends there, on the axial axis.
      final top = curve.points.last;
      expect(top.nKN, closeTo(row.pCapKN, 1e-9));
      expect(top.mKNm, 0);
    }
  });

  test('a column carrying axial only sits on the axis, and its capacity is the engine\'s', () {
    final row = design.groups.first;
    final curve = ColumnInteractionCurve.of(sectionOf(row, design.config));

    // A column with no moment at all: the point is on the axial axis, at the
    // axial capacity, and the resistance there is the engine's own number.
    final point = InteractionPoint(0, curve.axialCapacityKN);
    expect(point.mKNm, 0);
    expect(point.nKN, closeTo(row.pCapKN, 1e-9));
    expect(curve.contains(0, row.pCapKN), isTrue);
    expect(curve.contains(0, row.pCapKN * 1.001), isFalse);

    // The engine's own verdict on the same axial: pd against pCap.
    expect(curve.contains(0, row.pdKN), row.pdKN <= row.pCapKN);

    // And the diagram still has a moment at zero axial, so the axis point is on
    // a curve and not on a flat line.
    expect(curve.momentCapacityAt(0), greaterThan(0));
  });

  test('moment only: the pure-bending end is on the horizontal axis', () {
    final row = design.groups.first;
    final section = sectionOf(row, design.config);
    final curve = ColumnInteractionCurve.of(section);

    // The moment at zero axial, solved on the same section model: the depth at
    // which the section carries no axial at all.
    final s = section.response;
    var lo = 0.0;
    var hi = section.depthMm * 8;
    for (var i = 0; i < 200; i++) {
      final mid = (lo + hi) / 2;
      if (s.axialAt(mid) < 0) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final m0 = s.momentAt((lo + hi) / 2);

    expect(curve.momentCapacityAt(0), closeTo(m0, 0.02 * m0));
    expect(curve.contains(m0 * 0.999, 0), isTrue);
    expect(curve.contains(m0 * 1.02, 0), isFalse);
    // The diagram is symmetric about the axial axis: no negative moment side.
    for (final p in curve.points) {
      expect(p.mKNm, greaterThanOrEqualTo(0));
    }
  });

  test('his C5-G1 comes out on the sheet\'s own strain-compatibility moment', () {
    // Columns DG74 = 247.288526721905 at Pu = AV74 = 2633.75291159704,
    // b = h = 500, d' = 41, 3 bars on the b face, 4 on the h face, fcu 30, fy 400.
    const pu = 2633.75291159704;
    final section = const ColumnSectionInput(
      depthMm: 500,
      widthMm: 500,
      dPrimeMm: 41,
      faceBars: 4,
      sideBars: 3,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
    );
    final curve = ColumnInteractionCurve.of(section);
    final crossCheck = strainCompatCheck(
      bMm: 500,
      hMm: 500,
      dPrimeMm: 41,
      barsFaceB: 3,
      barsFaceH: 4,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
      puKN: pu,
      mEqXKNm: 65.8438227899261,
      mEqYKNm: 113.54217263528307,
    );
    // The diagram and the cross-check are the same section model, so the moment
    // at his axial has to be the same moment.
    expect(crossCheck.mCapXKNm, closeTo(247.288526721905, 0.01));
    expect(
      curve.momentCapacityAt(pu),
      closeTo(crossCheck.mCapXKNm, 0.03 * crossCheck.mCapXKNm),
    );
    // His axial capacity at that section, from the engine's line.
    final as = 10 * 3.141592653589793 * 16 * 16 / 4;
    final pCap = (0.35 * 30 * (500 * 500 - as) + 0.67 * 400 * as) / 1000;
    expect(curve.axialCapacityKN, closeTo(pCap, 1e-9));
  });

  test('a point outside is called outside, and the distance is the measure that fails', () {
    final row = design.groups.first;
    final curve = ColumnInteractionCurve.of(sectionOf(row, design.config));

    // Twenty per cent over the axial capacity: the axial is what fails.
    final overAxial = curve.axialCapacityKN * 1.20;
    expect(curve.contains(0, overAxial), isFalse);
    expect(curve.outsidePct(0, overAxial), closeTo(20, 1e-6));

    // Thirty per cent over the moment at zero axial: the moment is what fails.
    final m0 = curve.momentCapacityAt(0);
    expect(curve.contains(m0 * 1.30, 0), isFalse);
    expect(curve.outsidePct(m0 * 1.30, 0), closeTo(30, 1e-6));

    // And a point exactly on the curve is inside, not outside by a rounding.
    expect(curve.contains(m0, 0), isTrue);
    expect(curve.outsidePct(m0, 0), closeTo(0, 1e-9));
  });

  test('the curve moves when the section or the steel moves', () {
    const small = ColumnSectionInput(
      depthMm: 400,
      widthMm: 400,
      dPrimeMm: 41,
      faceBars: 2,
      sideBars: 2,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
    );
    final big = small.withSection(depthMm: 500, widthMm: 500);
    final steeled = small.withSection(faceBars: 3, sideBars: 3);

    final a = ColumnInteractionCurve.of(small);
    final b = ColumnInteractionCurve.of(big);
    final c = ColumnInteractionCurve.of(steeled);

    expect(b.axialCapacityKN, greaterThan(a.axialCapacityKN));
    expect(c.axialCapacityKN, greaterThan(a.axialCapacityKN));
    expect(b.momentCapacityAt(0), greaterThan(a.momentCapacityAt(0)));
    expect(c.momentCapacityAt(0), greaterThan(a.momentCapacityAt(0)));

    // A demand that one section carries and the other does not: the verdict is
    // the section's, not a flag.
    final m = (a.momentCapacityAt(0) + b.momentCapacityAt(0)) / 2;
    expect(a.contains(m, 0), isFalse);
    expect(b.contains(m, 0), isTrue);
  });

  test('what would bring a point inside is computed, not estimated', () {
    const small = ColumnSectionInput(
      depthMm: 300,
      widthMm: 300,
      dPrimeMm: 41,
      faceBars: 2,
      sideBars: 2,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
    );
    final curve = ColumnInteractionCurve.of(small);
    final m = curve.momentCapacityAt(0) * 1.25;
    expect(curve.contains(m, 0), isFalse);

    final options = optionsToFit(
      section: small,
      mKNm: m,
      nKN: 0,
      maxDimMm: 1000,
      barDiaMm: 16,
      maxSteelPct: 4,
    );
    expect(options, isNotEmpty);
    final first = options.firstWhere((o) => o.works);
    // The option's own section, swept again from nothing: the point it claims to
    // carry is carried.
    final again = ColumnInteractionCurve.of(
      small.withSection(
        depthMm: first.bMm,
        widthMm: first.hMm,
        faceBars: first.faceBars,
        sideBars: first.sideBars,
      ),
    );
    expect(again.axialCapacityKN, closeTo(first.axialCapacityKN, 1e-9));
    expect(
      again.momentCapacityAt(0),
      closeTo(first.momentCapacityKNm, 0.02 * first.momentCapacityKNm),
    );
    expect(again.contains(m, 0), isTrue);
    expect(first.utilisation, lessThanOrEqualTo(1));
  });

  test('a measure with no capacity is a sentence, never an infinity', () {
    final row = design.groups.first;
    final curve = ColumnInteractionCurve.of(sectionOf(row, design.config));

    // Above the axial capacity the section has no moment capacity at all, so
    // there is no ratio to take. The reading must say which measure is over and
    // must stay finite.
    final r = curve.demandAt(50, curve.axialCapacityKN * 2.13);
    expect(r.inside, isFalse);
    expect(r.axialOnly, isTrue);
    expect(r.utilisation.isFinite, isTrue);
    expect(r.utilisation, closeTo(2.13, 1e-6));
    expect(r.overPct.isFinite, isTrue);
    expect(r.overPct, closeTo(113, 1e-6));
    // The ratio accessor returns the axial's own ratio, not a division by the
    // moment capacity that does not exist.
    expect(
      curve.utilisation(50, curve.axialCapacityKN * 2.13),
      closeTo(2.13, 1e-6),
    );

    // A section with no moment capacity but an axial one: still finite, and it
    // says the axial governs.
    final atCap = curve.demandAt(0, curve.axialCapacityKN);
    expect(atCap.inside, isTrue);
    expect(atCap.utilisation.isFinite, isTrue);
    expect(atCap.utilisation, closeTo(1, 1e-9));

    // Every reading on the diagram, inside or out, is a real number.
    for (final p in curve.points) {
      final d = curve.demandAt(p.mKNm, p.nKN);
      expect(d.utilisation.isFinite, isTrue);
      expect(d.overPct.isFinite, isTrue);
    }
  });

  test(
    'the steel ceiling follows the column position, and it is the clause\'s',
    () {
      // ECP 203 cl. 6-4-7-b, p.6-55.
      expect(SteelLimit.maxPctFor(ColumnType.interior), 4.0);
      expect(SteelLimit.maxPctFor(ColumnType.edge), 5.0);
      expect(SteelLimit.maxPctFor(ColumnType.corner), 6.0);

      // The case that found the gap: 48 bars of 16 in 250 x 500.
      const s = ColumnSectionInput(
        depthMm: 250,
        widthMm: 500,
        dPrimeMm: 41,
        faceBars: 13,
        sideBars: 13,
        barDiaMm: 16,
        fcu: 30,
        fy: 400,
      );
      final pct = s.steelAreaMm2 / s.grossAreaMm2 * 100;
      final limit = SteelLimit(
        pct: pct,
        maxPct: SteelLimit.maxPctFor(ColumnType.interior),
        type: ColumnType.interior,
      );
      expect(pct, closeTo(7.72, 0.01));
      expect(limit.over, isTrue);
      expect(limit.sentence, contains('4% interior-column maximum'));
      expect(limit.sentence, contains('6-4-7-b'));

      // The same ring on a corner column is over its own ceiling too, and the
      // sentence says which ceiling it broke.
      final corner = SteelLimit(
        pct: pct,
        maxPct: SteelLimit.maxPctFor(ColumnType.corner),
        type: ColumnType.corner,
      );
      expect(corner.over, isTrue);
      expect(corner.sentence, contains('6% corner-column maximum'));
    },
  );

  test('the steel ceiling the row is held to follows the column position', () {
    // ECP 203 cl. 6-4-7-b, p.6-55: 4% interior, 5% edge, 6% corner. One flat
    // number for every column held an edge column to the interior ceiling.
    const c = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
    expect(c.muMaxFor(ColumnType.interior), 0.04);
    expect(c.muMaxFor(ColumnType.edge), 0.05);
    expect(c.muMaxFor(ColumnType.corner), 0.06);

    // The test that fails on the old behaviour: 4.5% of steel on an edge column
    // passes, and the same 4.5% on an interior column does not. With one flat
    // 4% for every column the edge column was rejected for a ring the code
    // allows.
    const pct = 4.5;
    expect(
      pct > c.muMaxFor(ColumnType.edge) * 100,
      isFalse,
      reason: '4.5% is under the 5% an edge column is allowed',
    );
    expect(
      pct > c.muMaxFor(ColumnType.interior) * 100,
      isTrue,
      reason: '4.5% is over the 4% an interior column is allowed',
    );

    // And every designed row carries its own ceiling, not the config's.
    for (final row in design.groups) {
      expect(row.steelMaxPct, closeTo(c.muMaxFor(row.type) * 100, 1e-9));
      expect(row.steelOverMax, row.steelPct > row.steelMaxPct + 1e-9);
    }
  });

  test('the biaxial chord is the engine\'s own inequality', () {
    final row = design.groups.first;
    final curve = ColumnInteractionCurve.of(sectionOf(row, design.config));
    final contour = BiaxialContour.of(row, design.config);
    // The chart's utilisation is the row's own bending utilisation, on the same
    // numbers: the two cannot disagree.
    expect(contour.utilisation, closeTo(row.bendingUtil, 1e-9));
    expect(contour.inside, row.bendingUtil <= 1 + 1e-9);
    // And the ratios it plots are the demands over the capacities it names.
    expect(contour.ratioX, closeTo(row.mdXKNm / row.mCapXKNm, 1e-12));
    expect(contour.ratioY, closeTo(row.mdYKNm / row.mCapYKNm, 1e-12));
    // The curve is not needed for the chord but must still be a curve at that
    // axial, or the screen would draw a chord beside nothing.
    expect(curve.momentCapacityAt(row.puKN), greaterThan(0));
  });

  group('the balanced boundary', () {
    final curve = ColumnInteractionCurve.of(
      const ColumnSectionInput(
        depthMm: 500,
        widthMm: 500,
        dPrimeMm: 45,
        faceBars: 3,
        sideBars: 4,
        barDiaMm: 16,
        fcu: 30,
        fy: 400,
      ),
    );
    final bal = curve.balanced;

    test('the depth is d * 0.003 / (0.003 + f_yd/E_s)', () {
      final ey = (400 / 1.15) / 200000;
      expect(bal.cMm, closeTo(500 * 0.003 / (0.003 + ey), 1e-9));
      expect(bal.steelStrain, closeTo(ey, 1e-12));
      expect(bal.cMm, lessThan(500));
    });

    test('the balanced point sits on the curve the chart draws', () {
      // The boundary marker is drawn on the diagram, so its moment has to be
      // the diagram's own read at that axial.
      expect(bal.nKN, greaterThan(0));
      expect(bal.nKN, lessThan(curve.axialCapacityKN));
      expect(bal.mKNm, greaterThan(0));
      expect(
        curve.momentCapacityAt(bal.nKN),
        closeTo(bal.mKNm, 1.0 + bal.mKNm * 0.02),
      );
    });

    test(
      'the balanced axial is below the axial capacity and above the peak',
      () {
        expect(bal.nKN, lessThan(curve.axialCapacityKN));
        expect(bal.nKN, greaterThan(0));
      },
    );
  });
}
