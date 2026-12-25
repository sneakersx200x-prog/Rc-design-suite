import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/case_contract.dart';
import 'package:astruct/wind_card.dart';
import 'package:astruct/wind_case.dart';
import 'package:astruct/wind_engine.dart';
import 'package:astruct/wind_gates.dart';
import 'package:astruct/wind_special.dart';
import 'package:astruct/wind_tables.dart';

// The chapter's own numbers, the gates' two behaviours, and the lookups that
// must never become formulas.
//
// The test that matters most is the first one: Cairo at 33 m/s gives
// 0.680625 kN/m2, which the chapter prints as 0.68, and the card's own pair of
// nets comes out at 0.1 and -1.2. Everything else here is a guard around those.

void main() {
  group('the chapter worked example', () {
    test('q at Cairo, V = 33 m/s, C_t = C_s = 1.00', () {
      final q = basicPressure(vMps: 33, ct: 1.0, cs: 1.0);
      expect(q, closeTo(0.680625, 1e-9));
      // The chapter prints 0.68, and the physics agrees: 0.5 x 1.25 x 33^2
      // is 680.625 Pa, which is 0.680625 kN/m2.
      expect(q, closeTo(0.68, 0.005));
    });

    test('q at Marsa Matrouh, V = 42 m/s', () {
      expect(basicPressure(vMps: 42, ct: 1, cs: 1), closeTo(1.1025, 1e-9));
    });

    test('the sign rule of p. 7-84: 0.1 on the windward face, 1.2 leeward', () {
      // C_e +0.8 with C_i +0.7 is 0.1, not 1.5.
      expect(netOnSurface(ce: 0.8, ci: 0.7, k: 1, q: 1), closeTo(0.1, 1e-9));
      // C_e -0.5 with the same C_i is -1.2, which is 1.2 of suction.
      expect(netOnSurface(ce: -0.5, ci: 0.7, k: 1, q: 1), closeTo(-1.2, 1e-9));
      // Treating C_i as always with C_e would give 1.5 and 0.2, and this
      // asserts the two are not that.
      expect(
        netOnSurface(ce: 0.8, ci: 0.7, k: 1, q: 1),
        isNot(closeTo(1.5, 1e-9)),
      );
    });

    test('the +/- 0.3 case computes both signs and the worse governs', () {
      expect(netOnSurface(ce: 0.8, ci: 0.3, k: 1, q: 1), closeTo(0.5, 1e-9));
      expect(netOnSurface(ce: 0.8, ci: -0.3, k: 1, q: 1), closeTo(1.1, 1e-9));
    });
  });

  group('every input is named when it is missing', () {
    test('an empty input set refuses ten things, each by name', () {
      final r = windFor(const WindInputs());
      expect(r.path, isNull);
      final codes = [for (final x in r.refusals) x.code];
      expect(codes, contains('WIND_ROUTE_NOT_SET'));
      expect(codes, contains('WIND_SPEED_NOT_SET'));
      expect(codes, contains('WIND_TERRAIN_NOT_SET'));
      expect(codes, contains('WIND_EXPOSURE_NOT_SET'));
      expect(codes, contains('WIND_HEIGHT_NOT_SET'));
      expect(codes, contains('WIND_DIMENSIONS_NOT_SET'));
      expect(codes, contains('WIND_DIRECTION_NOT_SET'));
      expect(codes, contains('WIND_OPENINGS_NOT_SET'));
      expect(codes, contains('WIND_ROOF_NOT_SET'));
      expect(codes, contains('WIND_CS_NOT_ENTERED'));
      // Every refusal says what it stops, so none of them is a warning.
      for (final x in r.refusals) {
        expect(
          x.effect,
          isNotEmpty,
          reason: '${x.code} must say what it stops',
        );
      }
    });

    test(
      'C_s is not computed: the refusal says the chain is not implemented',
      () {
        final r = windFor(const WindInputs());
        final cs = r.refusals.firstWhere(
          (x) => x.code == 'WIND_CS_NOT_ENTERED',
        );
        expect(cs.why, contains('not implemented'));
        expect(cs.why, contains('0.67'));
        expect(cs.why, contains('5/3'));
      },
    );

    test('C_s of zero is refused, and C_s under 1 is raised to 1', () {
      final zero = windFor(_building(cs: 0));
      expect([
        for (final x in zero.refusals) x.code,
      ], contains('CS_NOT_POSITIVE'));
      final low = windFor(_building(cs: 0.9));
      expect(low.path, isNotNull);
      expect(low.path!.cs, 1.0);
      expect(low.path!.csBasis, contains('raised to 1.00'));
      expect(low.notes.any((n) => n.contains('entered as 0.900')), isTrue);
    });
  });

  group('the exposure coefficient', () {
    test('reads the printed band and never interpolates', () {
      expect(kAt(zM: 5, exposure: WindExposure.a)!.low, 1.00);
      expect(kAt(zM: 15, exposure: WindExposure.a)!.low, 1.15);
      expect(kAt(zM: 45, exposure: WindExposure.a)!.low, 1.60);
      expect(kAt(zM: 100, exposure: WindExposure.a)!.low, 2.10);
      expect(kAt(zM: 200, exposure: WindExposure.a)!.low, 2.50);
    });

    test('the open exposure is the highest and the city centre the lowest', () {
      final open = kAt(zM: 60, exposure: WindExposure.a)!.low;
      final city = kAt(zM: 60, exposure: WindExposure.c)!.low;
      expect(open, greaterThan(city));
      expect(open, 1.85);
      expect(city, 1.00);
    });

    test('a height on a band boundary reads the higher band, as declared', () {
      // 30 m is the top of 20-30 and the bottom of 30-50. The declared rule is
      // the higher band, so exposure B reads 1.05 and not 1.00.
      final reading = kAt(zM: 30, exposure: WindExposure.b)!;
      expect(reading.low, 1.05);
      expect(reading.note, contains('boundary'));
    });

    test('above 240 m there is no value and the page refuses', () {
      expect(kAt(zM: 241, exposure: WindExposure.a), isNull);
      final r = windFor(_building(height: 241));
      expect([for (final x in r.refusals) x.code], contains('K_ABOVE_TABLE'));
      expect(r.path, isNull);
    });
  });

  group('the special cases read their tables', () {
    test('a fence lifted is 67 percent over the same fence on the ground', () {
      final grounded = fenceDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindFenceInputs(
          lengthM: 60,
          heightM: 2,
          support: WindFenceSupport.grounded,
        ),
      );
      final lifted = fenceDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindFenceInputs(
          lengthM: 60,
          heightM: 2,
          support: WindFenceSupport.elevated,
        ),
      );
      expect(grounded.cf!.low, 1.20);
      expect(lifted.cf!.low, 2.00);
      expect(lifted.forceKn! / grounded.forceKn!, closeTo(2.0 / 1.2, 1e-9));
    });

    test('a fence with no support is refused, not assumed', () {
      final r = fenceDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindFenceInputs(lengthM: 60, heightM: 2, support: null),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'FENCE_SUPPORT_NOT_SET');
    });

    test('a chimney at h/d = 25 reads 0.90 circular and 2.00 square', () {
      final circular = chimneyDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindChimneyInputs(
          shape: WindChimneyShape.circular,
          diameterM: 2,
          heightM: 50,
          state: WindChimneyState.closed,
          protrusionDepthM: 0.04,
        ),
      );
      final square = chimneyDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindChimneyInputs(
          shape: WindChimneyShape.squarePerpendicular,
          diameterM: 2,
          heightM: 50,
          state: WindChimneyState.closed,
          wind: WindChimneyWind.perpendicularToFace,
        ),
      );
      expect(circular.cf!.low, 0.90);
      expect(square.cf!.low, 2.00);
      expect(square.forceKn! / circular.forceKn!, closeTo(2.0 / 0.9, 1e-9));
    });

    test('the printed roughness column 0.02 is read as printed', () {
      // d'/d = 0.02 is a column of its own. Reading it as the average of 0.00
      // and 0.08 would give 1.05 at h/d = 25 where the page prints 0.90.
      final r = chimneyDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindChimneyInputs(
          shape: WindChimneyShape.circular,
          diameterM: 2,
          heightM: 50,
          state: WindChimneyState.closed,
          protrusionDepthM: 0.04,
        ),
      );
      expect(r.cf!.low, 0.90);
    });

    test('a vault turns its sign over between the two positions', () {
      final above = vaultDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        heightM: 20,
        i: const WindVaultInputs(
          riseM: 2,
          spanM: 10,
          position: WindVaultPosition.aboveBuilding,
        ),
      );
      final ground = vaultDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        heightM: 20,
        i: const WindVaultInputs(
          riseM: 2,
          spanM: 10,
          position: WindVaultPosition.onGround,
        ),
      );
      expect(above.blocked, isFalse);
      final a = vaultCe(
        ratio: 0.2,
        position: WindVaultPosition.aboveBuilding,
        column: WindVaultColumn.a,
      )!;
      final g = vaultCe(
        ratio: 0.2,
        position: WindVaultPosition.onGround,
        column: WindVaultColumn.a,
      )!;
      expect(a.low * g.low, lessThan(0), reason: 'the signs are opposite');
      expect(a.isRange, isTrue, reason: 'the page prints a range on this row');
      expect(a.low, -0.90);
      expect(a.high, 0.00);
      expect(a.worst, -0.90, reason: 'the design takes the worse end');
      expect(ground.blocked, isFalse);
    });

    test('a tower is read row by row and never by a line', () {
      // The row at e = 0.5 is 2.05. A straight line from 4.00 at e = 0 to 2.00
      // at e = 1 would read 3.00 there, so this is the assertion that the
      // table is a lookup and not a formula.
      expect(towerCf(shape: WindTowerShape.squareFlat, e: 0.5)!.low, 2.05);
      expect(
        towerCf(shape: WindTowerShape.squareFlat, e: 0.5)!.low,
        isNot(3.00),
      );
      expect(towerCf(shape: WindTowerShape.squareFlat, e: 0.15), isNull);
    });

    test('a tower ratio between two printed rows is refused', () {
      final r = towerDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.a,
        i: const WindTowerInputs(
          e: 0.55,
          shape: WindTowerShape.squareFlat,
          memberAreaM2: 40,
          heightM: 60,
        ),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'TOWER_E_NOT_PRINTED');
    });

    test('the members area is the reference area, not the enclosed one', () {
      final r = towerDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.a,
        i: const WindTowerInputs(
          e: 0.5,
          shape: WindTowerShape.squareFlat,
          memberAreaM2: 40,
          enclosedAreaM2: 40,
          heightM: 60,
        ),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'TOWER_AREA_IS_ENCLOSED');
    });

    test('a canopy over 30 degrees is refused', () {
      final r = canopyDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        heightM: 6,
        i: const WindCanopyInputs(
          slopeDeg: 35,
          widthM: 10,
          depthM: 4,
          position: WindCanopyPosition.onGround,
        ),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'CANOPY_SLOPE_ABOVE_TABLE');
    });
  });

  group('the gates', () {
    test('d sqrt(q) is a validity gate in the chimney table', () {
      final r = chimneyDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindChimneyInputs(
          shape: WindChimneyShape.circular,
          diameterM: 0.15,
          heightM: 3,
          state: WindChimneyState.working,
          protrusionDepthM: 0,
        ),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'DSQRTQ_BELOW_LIMIT');
      expect(r.stoppingGates, isNotEmpty);
      expect(r.cf, isNull, reason: 'no coefficient is produced');
    });

    test('the same condition is a column selector in the frame table', () {
      final r = frameDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindFrameInputs(
          e: 0.5,
          shape: WindFrameShape.circular,
          depthM: 0.15,
          memberAreaM2: 20,
          heightM: 20,
        ),
      );
      expect(r.blocked, isFalse, reason: 'the work continues');
      expect(r.cf, isNotNull);
      expect(r.cf!.low, 1.10, reason: 'the lower circular column');
      expect(r.selectingGates, isNotEmpty);
      expect(r.selectingGates.first.code, 'DSQRTQ_BELOW_LIMIT');
    });

    test('a frame with no printed row at e = 0.60 is refused', () {
      final r = frameDesign(
        qKnm2: 0.680625,
        exposure: WindExposure.b,
        i: const WindFrameInputs(
          e: 0.6,
          shape: WindFrameShape.flat,
          depthM: 1,
          memberAreaM2: 20,
          heightM: 20,
        ),
      );
      expect(r.blocked, isTrue);
      expect(r.refusals.first.code, 'FRAME_E_IN_THE_GAP');
    });

    test('the two tower and frame tables meet at e = 1.00 with 2.00', () {
      expect(windTableIntegrity(), isEmpty);
      for (final shape in WindTowerShape.values) {
        expect(towerCf(shape: shape, e: 1.0)!.low, 2.00);
      }
      for (final shape in WindFrameShape.values) {
        expect(frameCf(shape: shape, e: 1.0, dSqrtQOverLimit: true)!.low, 2.00);
        expect(
          frameCf(shape: shape, e: 1.0, dSqrtQOverLimit: false)!.low,
          2.00,
        );
      }
      expect(integrityGate().passed, isTrue);
    });
  });

  group('the screen and the report print the same page', () {
    test('every refusal reaches the card, and the report keeps it', () {
      final r = windFor(const WindInputs());
      final rows = windCardRows(r);
      final lines = windReportLines(r).join('\n');
      for (final refusal in r.refusals) {
        expect(
          rows.any((row) => row.value == refusal.code),
          isTrue,
          reason: '${refusal.code} is on the card',
        );
        expect(lines, contains(refusal.code));
        expect(lines, contains(refusal.what));
      }
    });

    test('every limit sentence is on the card and in the report', () {
      final r = windFor(_building());
      final lines = windReportLines(r).join('\n');
      for (final l in windLimits()) {
        expect(lines, contains(l));
      }
      expect(windLimitRows().length, windLimits().length);
    });

    test('the computed page carries its caveats too', () {
      final r = windFor(_building());
      final rows = windCardRows(r);
      expect(rows.first.value, 'COMPUTED');
      expect(rows.any((x) => x.label == 'Note'), isTrue);
      expect(rows.any((x) => x.label == 'Units'), isTrue);
      expect(windReportLines(r).join('\n'), contains('kilonewtons'));
    });
  });
  group('the wind-to-case adapter', () {
    test('the worked example becomes one complete case per direction', () {
      final r = windFor(_building());
      final both = windCasesForBothAxes(
        result: r,
        exposure: WindExposure.b,
        bands: _bands(),
      );
      expect(both.violations, isEmpty);
      expect(both.cases.length, 2);
      final x = both.cases.first;
      expect(x.name, 'W-x');
      expect(x.type, LoadCaseType.wind);
      expect(x.complete, isTrue);
      // A = 20 m across the wind x 30 m of tributary height = 600 m2, and k at
      // 15 m in exposure B is 1.00. The two faces push the same way, so the
      // force is (0.8 - (-0.5)) x k x q x A = 1.3 x 0.680625 x 600.
      expect(x.effects[EffectKeys.shearX]!, closeTo(530.8875, 1e-6));
      expect(x.effects[EffectKeys.momentY]!, closeTo(530.8875 * 15, 1e-6));
      expect(x.effects.containsKey(EffectKeys.torsion), isFalse);
      // Two directions are alternatives, not a pair to be summed or refused.
      expect(x.alternative, isTrue);
      // Nothing on the case is factored: the factor is the consumer's.
      expect(x.effects[EffectKeys.shearX]!, closeTo(530.8875, 1e-6));
    });

    test('an incomplete wind produces one incomplete case and no numbers', () {
      final r = windFor(const WindInputs());
      final c = windCases(
        result: r,
        exposure: WindExposure.b,
        bands: _bands(),
      ).single;
      expect(c.complete, isFalse);
      expect(c.effects, isEmpty, reason: 'not a case of zero wind');
      expect(c.reason, contains('WIND_SPEED_NOT_SET'));
      expect(caseContractViolations(c), isEmpty);
    });

    test('no tributary area is refused, not defaulted to a footprint', () {
      final r = windFor(_building());
      final c = windCases(
        result: r,
        exposure: WindExposure.b,
        bands: null,
      ).single;
      expect(c.complete, isFalse);
      expect(c.effects, isEmpty);
      expect(caseContractViolations(c), isEmpty);
    });

    test('a face with no width is refused rather than carried as zero', () {
      final r = windFor(_building());
      final c = windCases(
        result: r,
        exposure: WindExposure.b,
        bands: const [
          WindStoreyBand(
            index: 0,
            levelM: 15,
            tributaryHeightM: 30,
            widthAcrossWindM: 0,
            depthAlongWindM: 40,
          ),
        ],
      ).single;
      expect(c.complete, isFalse);
      expect(c.effects, isEmpty);
    });

    test('torsion is carried only when an eccentricity is given', () {
      final r = windFor(_building());
      final withE = windCases(
        result: r,
        exposure: WindExposure.b,
        bands: _bands(),
        torsionalEccentricityM: 1.5,
      ).single;
      expect(withE.effects[EffectKeys.torsion]!, closeTo(530.8875 * 1.5, 1e-6));
      expect(caseContractViolations(withE), isEmpty);
    });

    test('the contract check is run on what the adapter produces', () {
      final r = windFor(_building());
      final both = windCasesForBothAxes(
        result: r,
        exposure: WindExposure.b,
        bands: _bands(),
      );
      for (final c in both.cases) {
        expect(caseContractViolations(c), isEmpty, reason: c.name);
      }
    });
  });
}

/// The bands the adapter tests use: one 30 m band, 20 m across the wind.

List<WindStoreyBand> _bands() => const [
  WindStoreyBand(
    index: 0,
    levelM: 15,
    tributaryHeightM: 30,
    widthAcrossWindM: 20,
    depthAlongWindM: 40,
  ),
];

/// A complete ordinary building, so a test can vary one input at a time.
WindInputs _building({double height = 30, double? cs = 1.0}) => WindInputs(
  route: WindRoute.ordinary,
  site: WindSite.cairo,
  terrain: WindTerrain.flat,
  exposure: WindExposure.b,
  heightM: height,
  lengthM: 40,
  widthM: 20,
  direction: WindDirection.onLongFace,
  buildingKind: WindBuildingKind.rectangular,
  openings: WindOpenings.windward,
  csEntered: cs,
  internalHeightM: 15,
);

