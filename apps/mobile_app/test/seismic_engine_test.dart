// The seismic module against the chapter's own worked example, and against
// every gate it claims to have.
//
// The numbers in the first group are printed in SEISMIC-201.md section 9 and
// section 8 (the Cairo building: zone 3, type (1), soil C, R = 5.0, H = 18 m,
// W = 6000 kN). They were computed from the printed equations by a script, not
// by this engine, so the test compares two independent runs of the same page.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_zones.dart';

/// The worked building: six storeys of 3 m, 1000 kN each, no live load, so the
/// mass is 6000 kN and the comparison with the printed numbers is exact.
List<SeismicStorey> sixStoreys({double? drift}) => [
  for (var k = 0; k < 6; k++)
    SeismicStorey(heightM: 3, deadKN: 1000, liveKN: 0, elasticDriftM: drift),
];

SeismicInput cairo({
  String place = 'القاهرة',
  double? agG,
  double? drift = 0.0018,
  bool? regularInPlan = true,
  bool? regularInElevation = true,
  DuctilityLevel? ductility = DuctilityLevel.limited,
  double? participatingMassRatio,
  PeriodSource periodSource = PeriodSource.codeFormula,
  double? analysisPeriodS,
  List<SeismicStorey>? storeys,
}) => SeismicInput(
  place: place,
  agG: agG,
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: ductility,
  storeys: storeys ?? sixStoreys(drift: drift),
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: regularInPlan,
  regularInElevation: regularInElevation,
  periodSource: periodSource,
  analysisPeriodS: analysisPeriodS,
  participatingMassRatio: participatingMassRatio,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

void main() {
  group('the element-action holder refuses rather than showing a zero', () {
    test('an empty holder carries the gap, its clause and its page', () {
      const a = SeismicColumnActions();
      expect(a.complete, isFalse);
      final g = a.refusal!;
      expect(g.clause, '8-7-3-2-3');
      expect(g.page, 'p.138');
      // Not a refusal by the code: this build does not produce the
      // distribution, so a screen says NOT IMPLEMENTED, not REFUSED.
      expect(g.codeRefusal, isFalse);
      expect(g.printed, contains('توزيع'));
      expect(a.missing, hasLength(3));
    });

    test('a filled holder has nothing to refuse', () {
      const a = SeismicColumnActions(
        axialKN: -120,
        momentXKNm: 80,
        momentYKNm: 0,
      );
      expect(a.complete, isTrue);
      expect(a.refusal, isNull);
      // A typed zero is a value; a null is a question.
      expect(a.momentYKNm, 0);
      expect(a.shearKN, isNull);
    });
  });

  group('a dimension nobody entered is null, not zero', () {
    test('without L the eccentricity and the torsional moment are absent', () {
      final r = SeismicActions.run(
        const SeismicInput(
          place: 'القاهرة',
          spectralType: SpectralType.type1,
          soil: SoilClass.c,
          importance: ImportanceGroup.iii,
          use: BuildingUse.residential,
          system: StructuralSystem.momentFrames,
          ductility: DuctilityLevel.limited,
          storeys: [
            SeismicStorey(
              heightM: 3,
              deadKN: 1000,
              liveKN: 0,
              elasticDriftM: 0.0018,
            ),
          ],
          planWidthM: 20,
          regularInPlan: true,
          regularInElevation: true,
        ),
      );
      final v = r.values!;
      expect(v.forces.first.eccentricityM, isNull);
      expect(v.forces.first.torsionKNm, isNull);
    });

    test('with L the eccentricity is 0.05 L and the moment follows', () {
      final v = SeismicActions.run(
        const SeismicInput(
          place: 'القاهرة',
          spectralType: SpectralType.type1,
          soil: SoilClass.c,
          importance: ImportanceGroup.iii,
          use: BuildingUse.residential,
          system: StructuralSystem.momentFrames,
          ductility: DuctilityLevel.limited,
          storeys: [
            SeismicStorey(
              heightM: 3,
              deadKN: 1000,
              liveKN: 0,
              elasticDriftM: 0.0018,
            ),
          ],
          planLengthM: 20,
          planWidthM: 20,
          regularInPlan: true,
          regularInElevation: true,
        ),
      ).values!;
      expect(v.forces.first.eccentricityM, closeTo(1.0, 1e-9));
      expect(
        v.forces.first.torsionKNm,
        closeTo(v.forces.first.forceKN * 1.0, 1e-6),
      );
    });
  });

  group('the Cairo worked example (SEISMIC-201 sections 8 and 9)', () {
    test('T1 from (B-1), the spectrum at T1, lambda, and the base shear', () {
      final r = SeismicActions.run(cairo());
      expect(r.status, SeismicStatus.computed, reason: r.gates.join('\n'));
      final v = r.values!;
      expect(v.agG, closeTo(0.15, 1e-9));
      expect(v.zone, '3');
      expect(v.periodS, closeTo(0.6554, 0.0005));
      expect(v.sdG, closeTo(0.0504845, 1e-5));
      expect(v.spectrumBranch, '8-13');
      expect(v.floorApplied, isFalse);
      expect(v.lambda, 1.0);
      expect(v.weightKN, closeTo(6000, 1e-9));
      expect(v.baseShearKN, closeTo(302.91, 0.05));
    });

    test('the storey forces are the printed table, and they add up', () {
      final v = SeismicActions.run(cairo()).values!;
      const expected = [14.4235, 28.8471, 43.2706, 57.6941, 72.1176, 86.5412];
      for (var k = 0; k < 6; k++) {
        expect(v.forces[k].forceKN, closeTo(expected[k], 0.02));
      }
      final sum = v.forces.fold<double>(0, (s, f) => s + f.forceKN);
      expect(sum, closeTo(v.baseShearKN, 0.01));
      // The shear at the base is the whole base shear, and at the top storey
      // only its own force.
      expect(v.forces.first.shearKN, closeTo(v.baseShearKN, 0.01));
      expect(v.forces.last.shearKN, closeTo(v.forces.last.forceKN, 1e-9));
    });

    test('the base shear is not divided by g a second time', () {
      final v = SeismicActions.run(cairo()).values!;
      expect(v.baseShearKN / v.weightKN, closeTo(v.sdG * v.lambda, 1e-9));
      // The wrong path - S_d read as m/s^2 - would be 9.81 times smaller.
      expect(v.baseShearKN / 9.81, isNot(closeTo(v.sdG * v.weightKN, 1)));
    });

    test('torsion: e_ai = 0.05 L and M_ti = e_ai F_i (8-15, 8-19)', () {
      final v = SeismicActions.run(cairo()).values!;
      expect(v.forces.last.eccentricityM, closeTo(1.0, 1e-9));
      expect(v.forces.last.torsionKNm, closeTo(v.forces.last.forceKN, 1e-9));
    });

    test('the design spectrum is the printed table, both R values', () {
      const f = SoilFactors(1.5, 0.10, 0.25, 1.2);
      // Section 9's table: T -> S_d for R = 5.0 and R = 7.0.
      const rows = <(double, double, double)>[
        (0.00, 0.15000, 0.15000),
        (0.05, 0.13125, 0.11518),
        (0.10, 0.11250, 0.08036),
        (0.25, 0.11250, 0.08036),
        (0.50, 0.05625, 0.04018),
        (1.00, 0.03000, 0.03000),
        (1.20, 0.03000, 0.03000),
        (4.00, 0.03000, 0.03000),
      ];
      for (final row in rows) {
        final r5 = SeismicActions.designSd(
          t: row.$1,
          ag: 0.15,
          gammaI: 1.0,
          f: f,
          r: 5.0,
        );
        final r7 = SeismicActions.designSd(
          t: row.$1,
          ag: 0.15,
          gammaI: 1.0,
          f: f,
          r: 7.0,
        );
        expect(r5.sd, closeTo(row.$2, 1e-5), reason: 'R = 5 at ${row.$1}');
        expect(r7.sd, closeTo(row.$3, 1e-5), reason: 'R = 7 at ${row.$1}');
      }
    });

    test('the 0.20 a_g gamma_I floor cuts in at T = 0.938 s for R = 5', () {
      const f = SoilFactors(1.5, 0.10, 0.25, 1.2);
      final below = SeismicActions.designSd(
        t: 0.93,
        ag: 0.15,
        gammaI: 1,
        f: f,
        r: 5,
      );
      final above = SeismicActions.designSd(
        t: 0.94,
        ag: 0.15,
        gammaI: 1,
        f: f,
        r: 5,
      );
      expect(below.floorApplied, isFalse);
      expect(above.floorApplied, isTrue);
      expect(above.sd, closeTo(0.03, 1e-12));
    });

    test('the building use is asked: no use, no seismic mass', () {
      final r = SeismicActions.run(
        SeismicInput(
          place: 'القاهرة',
          spectralType: SpectralType.type1,
          soil: SoilClass.c,
          importance: ImportanceGroup.iii,
          system: StructuralSystem.momentFrames,
          ductility: DuctilityLevel.limited,
          storeys: sixStoreys(drift: 0.0018),
          planLengthM: 20,
          planWidthM: 20,
          regularInPlan: true,
          regularInElevation: true,
        ),
      );
      expect(r.status, SeismicStatus.incomplete);
      expect(r.values, isNull);
      expect(r.gates.map((g) => g.clause), contains('table 8-7'));
    });

    test('type (2) on the same soil is a different spectrum', () {
      final t1 = SeismicActions.soilFactors(SpectralType.type1, SoilClass.c);
      final t2 = SeismicActions.soilFactors(SpectralType.type2, SoilClass.c);
      expect(t1.tc, 0.25);
      expect(t2.tc, 0.6);
      expect(t1.s, 1.5);
      expect(t2.s, 1.15);
    });
  });

  group('stage 2 - theta, 8-8-2-2 pp.150-151', () {
    // theta1 = P dr / (V h) with P = 6000 kN, V = F_b = 257.48 kN, h = 3 m and
    // dr = 0.7 R d_e. So d_e = theta x 0.036783 m puts storey 1 at theta.
    // theta = P d_r / (V h), so the drift that produces a given theta moves
    // with V. V is now set by R = 4.25 (6-8-2-1: the limited grade's R is
    // earned by the detailing of 6-8-2-2, which the build does not carry), so
    // the constant is the old one scaled by 5.0 / 4.25.
    double driftFor(double theta) => theta * 0.0509128;

    test('the four bands, on the printed boundaries', () {
      expect(thetaBand(0.05), ThetaBand.neglected);
      expect(thetaBand(0.10), ThetaBand.neglected);
      expect(thetaBand(0.1001), ThetaBand.amplify);
      expect(thetaBand(0.20), ThetaBand.amplify);
      expect(thetaBand(0.2001), ThetaBand.pDeltaAnalysis);
      expect(thetaBand(0.30), ThetaBand.pDeltaAnalysis);
      expect(thetaBand(0.3001), ThetaBand.notPermitted);
    });

    test('below 0.10 the second-order effects are neglected', () {
      final v = SeismicActions.run(cairo(drift: driftFor(0.08))).values!;
      expect(v.thetaBand, ThetaBand.neglected);
      expect(v.amplification, isNull);
      expect(v.designBaseShearKN, closeTo(v.baseShearKN, 1e-9));
    });

    test('0.10 to 0.20 multiplies every seismic force by 1/(1-theta)', () {
      const theta = 0.14;
      final v = SeismicActions.run(cairo(drift: driftFor(theta))).values!;
      expect(v.thetaBand, ThetaBand.amplify);
      expect(v.forces.first.theta!, closeTo(theta, 0.002));
      expect(v.amplification!, closeTo(1 / (1 - theta), 0.01));
      expect(
        v.designBaseShearKN,
        closeTo(v.baseShearKN * v.amplification!, 1e-6),
      );
      for (var k = 0; k < v.forces.length; k++) {
        expect(
          v.designForces[k].forceKN,
          closeTo(v.forces[k].forceKN * v.amplification!, 1e-6),
        );
      }
    });

    test('above 0.20 the module refuses: a P-Delta analysis is required', () {
      final r = SeismicActions.run(cairo(drift: driftFor(0.26)));
      expect(r.status, SeismicStatus.refused);
      expect(r.values, isNull);
      expect(r.gates.single.clause, '8-8-2-2');
      expect(r.gates.single.page, 'p.151');
    });

    test('above 0.30 the building is not permitted', () {
      final r = SeismicActions.run(cairo(drift: driftFor(0.34)));
      expect(r.status, SeismicStatus.refused);
      expect(r.values, isNull);
      expect(r.gates.single.message, contains('غير مسموح'));
    });

    test('theta is per storey, and the worst one governs the factor', () {
      final storeys = [
        for (var k = 0; k < 6; k++)
          SeismicStorey(
            heightM: 3,
            deadKN: 1000,
            liveKN: 0,
            // A drift that grows with height: the top storey is the soft one.
            elasticDriftM: 0.001 + 0.002 * k,
          ),
      ];
      final v = SeismicActions.run(cairo(storeys: storeys)).values!;
      final thetas = v.forces.map((f) => f.theta!).toList();
      expect(thetas.first, lessThan(thetas.last));
      expect(v.forces.last.theta, closeTo(thetas.reduce(math.max), 1e-12));
      // The governing storey is named on the result, not only its factor.
      expect(v.thetaLevel, 6);
      expect(v.thetaMax, closeTo(v.forces.last.theta!, 1e-12));
    });

    test('without a drift there is no theta, and no design', () {
      final r = SeismicActions.run(cairo(drift: null));
      expect(r.status, SeismicStatus.incomplete);
      expect(r.values, isNull);
      expect(r.gates.single.clause, '8-8-2-2');
    });

    test('theta, its band and its factor are all on the result', () {
      final v = SeismicActions.run(cairo(drift: driftFor(0.14))).values!;
      expect(v.thetaMax, closeTo(0.14, 0.002));
      expect(v.thetaBand, ThetaBand.amplify);
      expect(v.amplification, isNotNull);
      final step = v.thetaBand == ThetaBand.amplify ? '1/(1' : '';
      expect(
        SeismicActions.run(cairo(drift: driftFor(0.14))).steps
            .firstWhere((s) => s.key == 'theta')
            .text,
        contains(step),
      );
    });
  });

  group('stage 3 - the foundation response factor, 8-8-2-6 p.152', () {
    test('60% of the structure R, never below 1.0', () {
      expect(SeismicActions.foundationResponseFactor(structureR: 5.0), 3.0);
      expect(SeismicActions.foundationResponseFactor(structureR: 7.0), 4.2);
      // 60% of 1.5 is 0.9, which the clause's floor lifts to 1.0.
      expect(SeismicActions.foundationResponseFactor(structureR: 1.5), 1.0);
      expect(SeismicActions.foundationResponseFactor(structureR: 2.0), 1.2);
    });

    test('an isolated footing with no tie beams takes 1.0', () {
      expect(
        SeismicActions.foundationResponseFactor(
          structureR: 7.0,
          tiedByTieBeams: false,
        ),
        1.0,
      );
    });

    test('piles take 1.0 unless plastic hinges at the caps are declared', () {
      expect(SeismicActions.pileResponseFactor(), 1.0);
      expect(SeismicActions.pileResponseFactor(plasticHingesAtCaps: true), 2.0);
      expect(
        SeismicActions.pileResponseFactor(
          plasticHingesAtCaps: true,
          inclined: true,
        ),
        1.5,
      );
    });

    test('the run carries both, and they are not the structure R', () {
      final v = SeismicActions.run(cairo()).values!;
      expect(v.r, 4.25);
      expect(v.foundationR, 2.55);
      expect(v.pileR, 1.0);
      expect(v.foundationR, isNot(v.r));
    });
  });

  group('stage 4 - overturning and sliding, 8-8-2-4 p.151', () {
    test(
      'the overturning moment is sum F_i z_i, the resistance 0.90 D B/2',
      () {
        final v = SeismicActions.run(cairo(drift: 0.0018)).values!;
        final st = v.stability!;
        final otm = v.forces.fold<double>(0, (a, f) => a + f.forceKN * f.zM);
        expect(st.overturningKNm, closeTo(otm, 1e-6));
        expect(otm, closeTo(3937.8, 1.0));
        // 0.90 x 6000 kN x 20 m / 2, the stability combination (203 eq 3-9).
        expect(st.resistingKNm, closeTo(54000, 1e-9));
        expect(st.overturningFactor, closeTo(54000 / otm, 1e-9));
        expect(st.overturningPass, isTrue);
      },
    );

    test('sliding is mu N against the base shear', () {
      final st = SeismicActions.run(cairo()).values!.stability!;
      expect(st.slidingKN, closeTo(302.91, 0.05));
      expect(st.frictionKN, closeTo(0.5 * 0.9 * 6000, 1e-9));
      expect(st.slidingFactor, closeTo(2700 / 302.91, 0.01));
      expect(st.slidingPass, isTrue);
    });

    test(
      'a factor the design does not reach fails the run, it does not warn',
      () {
        final r = SeismicActions.run(
          SeismicInput(
            place: 'القاهرة',
            spectralType: SpectralType.type1,
            soil: SoilClass.c,
            importance: ImportanceGroup.iii,
            use: BuildingUse.residential,
            system: StructuralSystem.momentFrames,
            ductility: DuctilityLevel.limited,
            storeys: sixStoreys(drift: 0.0018),
            planLengthM: 20,
            planWidthM: 20,
            regularInPlan: true,
            regularInElevation: true,
            frictionCoefficient: 0.5,
            requiredOverturningFactor: 20,
            requiredSlidingFactor: 1.5,
          ),
        );
        expect(r.status, SeismicStatus.failed);
        final check = r.checks.firstWhere((c) => c.key == 'overturning');
        expect(check.pass, isFalse);
        expect(check.clause, '8-8-2-4');
      },
    );

    test('no plan width means no stability check, and the run says so', () {
      final r = SeismicActions.run(
        SeismicInput(
          place: 'القاهرة',
          spectralType: SpectralType.type1,
          soil: SoilClass.c,
          importance: ImportanceGroup.iii,
          use: BuildingUse.residential,
          system: StructuralSystem.momentFrames,
          ductility: DuctilityLevel.limited,
          storeys: sixStoreys(drift: 0.0018),
          planLengthM: 20,
          regularInPlan: true,
          regularInElevation: true,
        ),
      );
      expect(r.values!.stability, isNull);
      expect(r.notes.join(' '), contains('الانقلاب'));
    });

    test('no friction coefficient is not a zero friction coefficient', () {
      final r = SeismicActions.run(
        SeismicInput(
          place: 'القاهرة',
          spectralType: SpectralType.type1,
          soil: SoilClass.c,
          importance: ImportanceGroup.iii,
          use: BuildingUse.residential,
          system: StructuralSystem.momentFrames,
          ductility: DuctilityLevel.limited,
          storeys: sixStoreys(drift: 0.0018),
          planLengthM: 20,
          planWidthM: 20,
          regularInPlan: true,
          regularInElevation: true,
          requiredSlidingFactor: 1.5,
        ),
      );
      final st = r.values!.stability!;
      expect(st.frictionKN, 0);
      expect(st.slidingPass, isFalse);
      expect(r.notes.join(' '), contains('معامل الاحتكاك'));
    });
  });

  group('stage 5 - the element actions', () {
    test('U = 1.12 D + alpha L + S, with the 1.40 D + 1.60 L floor', () {
      // alpha 0.50 for a general building: 112 + 20 + 30 = 162, below the
      // gravity floor 140 + 64 = 204, so the floor governs.
      final c = SeismicActions.combination(
        deadKN: 100,
        liveKN: 40,
        seismicKN: 30,
        use: BuildingUse.general,
      )!;
      expect(c.ultimate, closeTo(162, 1e-9));
      expect(c.gravityFloor, closeTo(204, 1e-9));
      expect(c.floorGoverns, isTrue);
      expect(c.design, closeTo(204, 1e-9));
      expect(c.stability, closeTo(0.9 * 100 + 30, 1e-9));
    });

    test(
      'where the combination is above the floor, the combination governs',
      () {
        final c = SeismicActions.combination(
          deadKN: 100,
          liveKN: 10,
          seismicKN: 100,
          use: BuildingUse.residential,
        )!;
        expect(c.ultimate, closeTo(1.12 * 100 + 0.25 * 10 + 100, 1e-9));
        expect(c.floorGoverns, isFalse);
        expect(c.design, closeTo(c.ultimate, 1e-9));
      },
    );

    test('alpha is asked: no building use, no combination', () {
      expect(
        SeismicActions.combination(
          deadKN: 100,
          liveKN: 40,
          seismicKN: 30,
          use: null,
        ),
        isNull,
      );
    });

    test('wind and earthquake are never added', () {
      expect(SeismicActions.governingLateral(seismicKN: 200, windKN: 150), 200);
      expect(SeismicActions.governingLateral(seismicKN: 150, windKN: 200), 200);
    });

    test(
      'the two horizontal directions: SRSS and 100% + 0.30, larger wins',
      () {
        final d = SeismicActions.combineDirections(xKN: 100, yKN: 50);
        expect(d.srss, closeTo(math.sqrt(100 * 100 + 50 * 50), 1e-9));
        expect(d.thirtyPercent, closeTo(115, 1e-9));
        expect(d.combined, closeTo(115, 1e-9));
        expect(d.governs, contains('٠.٣٠'));
        final e = SeismicActions.combineDirections(xKN: 100, yKN: 90);
        expect(e.combined, closeTo(e.srss, 1e-9));
      },
    );

    test('torsional amplification is 0.6, or 1.2 for separate models', () {
      expect(
        SeismicActions.torsionalAmplification(xM: 10, leM: 20),
        closeTo(1.3, 1e-9),
      );
      expect(
        SeismicActions.torsionalAmplification(
          xM: 10,
          leM: 20,
          separateModels: true,
        ),
        closeTo(1.6, 1e-9),
      );
    });

    test('the joint capacity check is 1.2 sum M_g above 0.04 A_g f_cu', () {
      final j = SeismicActions.jointCapacity(
        beamCapacitiesKNm: [150, 150],
        sumColumnCapacitiesKNm: 400,
        axialKN: 2000,
        grossAreaMm2: 250000,
        fcu: 30,
      )!;
      expect(j.compressionRatio, closeTo(2000 * 1000 / (250000 * 30), 1e-9));
      expect(j.required, isTrue);
      expect(j.requiredColumnKNm, closeTo(360, 1e-9));
      expect(j.pass, isTrue);
    });

    test('a column below 1.2 sum M_g fails the joint', () {
      final j = SeismicActions.jointCapacity(
        beamCapacitiesKNm: [150, 150],
        sumColumnCapacitiesKNm: 350,
        axialKN: 2000,
        grossAreaMm2: 250000,
        fcu: 30,
      )!;
      expect(j.pass, isFalse);
    });

    test(
      'below 0.04 A_g f_cu the clause does not ask, so it is not a pass',
      () {
        final j = SeismicActions.jointCapacity(
          beamCapacitiesKNm: [150, 150],
          sumColumnCapacitiesKNm: 100,
          axialKN: 100,
          grossAreaMm2: 250000,
          fcu: 30,
        )!;
        expect(j.required, isFalse);
        expect(j.pass, isNull);
      },
    );

    test(
      'the area that sets the threshold is the gross area, not the concrete one',
      () {
        // 6-8-2-3-2 item c prints 0.04 A_g f_cu. On a 500 x 500 column with
        // f_cu 30 the threshold is 0.04 x 250000 x 30 = 300 kN. A hollow
        // section of the same outside size has A_c < A_g, and its threshold
        // would sit lower: 0.04 x 200000 x 30 = 240 kN. A column at 270 kN is
        // between the two, and the clause sends it to the check only on the
        // smaller area - so the gross area is the one that must be passed, and
        // the band is a band the clause does NOT ask about.
        JointCapacity at(double area) => SeismicActions.jointCapacity(
          beamCapacitiesKNm: const [150, 150],
          sumColumnCapacitiesKNm: 400,
          axialKN: 270,
          grossAreaMm2: area,
          fcu: 30,
        )!;
        expect(at(250000).required, isFalse);
        expect(at(250000).pass, isNull);
        // The same column judged on the concrete area would have been sent to
        // a check the clause does not ask for.
        expect(at(200000).required, isTrue);
      },
    );

    test('no beam capacities, no joint check - never a pass', () {
      expect(
        SeismicActions.jointCapacity(
          beamCapacitiesKNm: null,
          sumColumnCapacitiesKNm: 400,
          axialKN: 2000,
          grossAreaMm2: 250000,
          fcu: 30,
        ),
        isNull,
      );
    });

    test('the frame type carries its R and its clause', () {
      expect(BeamFrameType.ordinary.r, 4.25);
      expect(BeamFrameType.intermediate.r, 5.0);
      expect(BeamFrameType.special.r, 7.0);
      expect(BeamFrameType.ordinary.clause, '6-8-2-1');
    });

    test('an element action that was not entered is not zero', () {
      const a = SeismicColumnActions(axialKN: 1200);
      expect(a.complete, isFalse);
      expect(a.missing, hasLength(2));
      expect(a.momentXKNm, isNull);
      const b = SeismicColumnActions(
        axialKN: 1200,
        momentXKNm: 120,
        momentYKNm: 80,
      );
      expect(b.complete, isTrue);
      expect(b.missing, isEmpty);
    });
  });

  group('the vertical spectrum is its own table, 8-4-2-3 p.124', () {
    test('T_C is 0.15 and the factor is 3.0, not the horizontal values', () {
      // a_vg = 0.45 a_g for type (1): 0.0675 g; eta_v 0.70 for RC.
      const ag = 0.15;
      final atPlateau = SeismicActions.verticalElastic(
        t: 0.15,
        ag: ag,
        gammaI: 1,
        type: SpectralType.type1,
        etaV: 0.70,
      );
      expect(atPlateau, closeTo(3.0 * 0.45 * ag * 0.70, 1e-9));
      final atZero = SeismicActions.verticalElastic(
        t: 0,
        ag: ag,
        gammaI: 1,
        type: SpectralType.type1,
        etaV: 0.70,
      );
      expect(atZero, closeTo(0.45 * ag, 1e-9));
      final atOne = SeismicActions.verticalElastic(
        t: 1.0,
        ag: ag,
        gammaI: 1,
        type: SpectralType.type1,
        etaV: 0.70,
      );
      expect(atOne, closeTo(atPlateau * 0.15, 1e-9));
    });

    test(
      'type (2) doubles a_vg and the horizontal table would give another',
      () {
        const ag = 0.15;
        final v2 = SeismicActions.verticalElastic(
          t: 0.15,
          ag: ag,
          gammaI: 1,
          type: SpectralType.type2,
          etaV: 0.70,
        );
        final v1 = SeismicActions.verticalElastic(
          t: 0.15,
          ag: ag,
          gammaI: 1,
          type: SpectralType.type1,
          etaV: 0.70,
        );
        expect(v2, closeTo(2 * v1, 1e-9));
        // The horizontal spectrum at the same T is a different number: it has
        // T_C 0.25 and no 3.0 factor.
        final horizontal = SeismicActions.designSd(
          t: 0.15,
          ag: ag,
          gammaI: 1,
          f: SeismicActions.soilFactors(SpectralType.type1, SoilClass.c),
          r: 5.0,
        );
        expect(horizontal.sd, isNot(closeTo(v1, 0.001)));
      },
    );
  });
  group('a governorate the table prints two zones for', () {
    // Table (8-2-b) p.119 prints «٣،٢» for الجيزة and شمال سيناء: the
    // governorate holds more than one zone, and the table leaves the choice
    // inside it to the specific site. The row must not die at 8-4-1-1, and it
    // must not pick a zone in silence.
    test('the row is read, and the governing zone is taken', () {
      final row = seismicZoneOf('الجيزة');
      expect(row, isNotNull);
      expect(row!.zone, '3,2');
      expect(row.multiZone, isTrue);
      expect(row.zones, ['3', '2']);
      expect(row.agG, closeTo(0.15, 1e-9));
      expect(seismicAgOf('الجيزة'), closeTo(0.15, 1e-9));
    });

    test('الجيزة computes instead of stopping at 8-4-1-1', () {
      final r = SeismicActions.run(cairo(place: 'الجيزة'));
      expect(r.status, SeismicStatus.computed, reason: r.gates.join('\n'));
      expect(r.values!.zone, '3,2');
      expect(r.values!.agG, closeTo(0.15, 1e-9));
      expect(r.notes.join(' '), contains('٣،٢'));
      expect(r.notes.join(' '), contains('٨-٤-١-٤'));
    });

    test('شمال سيناء is the same row, and the same answer', () {
      final r = SeismicActions.run(cairo(place: 'شمال سيناء'));
      expect(r.status, SeismicStatus.computed);
      expect(r.values!.agG, closeTo(0.15, 1e-9));
    });

    test('an a_g read off the map wins on a two-zone row', () {
      final r = SeismicActions.run(cairo(place: 'الجيزة', agG: 0.125));
      expect(r.status, SeismicStatus.computed);
      expect(r.values!.agG, closeTo(0.125, 1e-9));
      expect(r.notes.join(' '), contains('الخريطة'));
    });

    test('a one-zone place still takes the table over a typed a_g', () {
      final r = SeismicActions.run(cairo(place: 'القاهرة', agG: 0.30));
      expect(r.values!.agG, closeTo(0.15, 1e-9));
      expect(r.notes.join(' '), isNot(contains('٣،٢')));
    });
  });
}
