// 6-8-2-3-2 on the standalone frame, and the four rows it produces.
//
// The point of these tests is that the check is load-bearing: a frame that
// clears the rows, a frame that fails each row on its own, and the states where
// the clause does not ask or the model cannot answer - because a check that
// cannot fail is worse than no check, and a row that says "not asked" is not a
// tick.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/frame_joint_checks.dart';
import 'package:astruct/portal_frame_engine.dart';
import 'package:astruct/seismic_engine.dart' show DuctilityLevel;

void main() {
  /// One set of numbers a 500 x 500 column with 400 kN of compression gives:
  /// the clause asks for the strong-column sum, and the column carries more
  /// than 1.2 times the beam's.
  List<FrameJointCheck> base({
    double leastMm = 500,
    double largestMm = 500,
    double depthAlongBeamMm = 500,
    double? beamBarMm = 16,
    List<double>? beams = const [180.0],
    double? below = 400,
    double? above = 0,
    double? axial = 400,
    double? area = 250000,
    double? fcu = 30,
    DuctilityLevel? grade = DuctilityLevel.adequate,
  }) => frameJointChecks(
    grade: grade,
    columnLeastMm: leastMm,
    columnLargestMm: largestMm,
    columnDepthAlongBeamMm: depthAlongBeamMm,
    largestBeamBarThroughJointMm: beamBarMm,
    beamCapacitiesKNm: beams,
    columnCapacityBelowKNm: below,
    columnCapacityAboveKNm: above,
    axialKN: axial,
    grossAreaMm2: area,
    fcu: fcu,
  );

  FrameJointCheck byKey(List<FrameJointCheck> checks, String key) =>
      checks.firstWhere((c) => c.key == key);

  group('the four rows of 6-8-2-3-2', () {
    test('a column that clears them all passes each, with two numbers', () {
      final checks = base();
      expect(checks.length, 4);
      for (final c in checks) {
        expect(
          c.state,
          FrameJointCheckState.passed,
          reason: '${c.key} is ${c.state} — ${c.note}',
        );
        expect(c.hasBothNumbers, isTrue, reason: c.key);
        expect(c.valueLine, contains('≥'));
      }
      expect(byKey(checks, 'c').value, 400);
      expect(byKey(checks, 'c').limit, closeTo(216, 1e-9)); // 1.2 x 180
    });

    test('(أ) the smallest side: 250 mm against 300, and the section is the '
        'problem', () {
      final a1 = byKey(base(leastMm: 250, largestMm: 250), 'a1');
      expect(a1.state, FrameJointCheckState.failed);
      expect(a1.value, 250);
      expect(a1.limit, 300);
      expect(a1.valueLine, '250 mm < 300 mm');
      // The ratio row is a separate comparison: a square 250 section passes
      // it while failing the size, so one number cannot stand for the other.
      expect(
        byKey(base(leastMm: 250, largestMm: 250), 'a2').state,
        FrameJointCheckState.passed,
      );
    });

    test('(أ) the ratio: 300 x 900 meets the size and only misses a '
        'recommendation', () {
      final checks = base(leastMm: 300, largestMm: 900);
      expect(byKey(checks, 'a1').state, FrameJointCheckState.passed);
      final a2 = byKey(checks, 'a2');
      // The page says «ويفضل ألا تقل ... عن ٠.٤٠»: a preference, so a section
      // that misses it is reported and not failed. The row still carries both
      // numbers, because a reader has to see what it is being compared with.
      expect(a2.state, FrameJointCheckState.advisory);
      expect(a2.note, contains('يفضل'));
      expect(a2.note, contains('توصية'));
      expect(a2.value, closeTo(300 / 900, 1e-9));
      expect(a2.valueLine, '0.33 < 0.40');
    });

    test('(ب) the depth against 20 bar diameters, both sides of the limit', () {
      // 20 x 25 = 500: exactly on the limit passes.
      final onLimit = byKey(base(beamBarMm: 25), 'b');
      expect(onLimit.limit, 500);
      expect(onLimit.state, FrameJointCheckState.passed);
      // 20 x 30 = 600: the same column is short.
      final short = byKey(base(beamBarMm: 30), 'b');
      expect(short.state, FrameJointCheckState.failed);
      expect(short.valueLine, '500 mm < 600 mm');
      // No bar entered: not computed, never a pass.
      final unknown = byKey(base(beamBarMm: null), 'b');
      expect(unknown.state, FrameJointCheckState.notComputed);
      expect(unknown.hasBothNumbers, isFalse);
      expect(unknown.valueLine, '');
    });

    test('(ج) ΣM_c against 1.2 ΣM_g, with both sums in the note', () {
      final c = byKey(base(), 'c');
      expect(c.state, FrameJointCheckState.passed);
      expect(c.valueLine, '400.0 kN.m ≥ 216.0 kN.m');
      expect(c.note, contains('ΣM_c'));
      expect(c.note, contains('١٫٢'));
      // 200 against 1.2 x 180 = 216 is short, and the two numbers are printed.
      final short = byKey(base(below: 200), 'c');
      expect(short.state, FrameJointCheckState.failed);
      expect(short.valueLine, '200.0 kN.m < 216.0 kN.m');
    });

    test(
      '(ج) the column above is part of the sum, and a missing one is not 0',
      () {
        final withAbove = byKey(base(below: 200, above: 200), 'c');
        expect(withAbove.value, 400);
        final missing = byKey(base(above: null), 'c');
        expect(missing.state, FrameJointCheckState.notComputed);
        expect(missing.note, contains('فوق الوصلة'));
        expect(missing.value, isNull);
      },
    );

    test('(ج) below 0.04 A_g f_cu the clause does not ask, and that is not a '
        'pass', () {
      final c = byKey(base(axial: 100), 'c'); // 0.04 x 250000 x 30 = 300 kN
      expect(c.state, FrameJointCheckState.notAsked);
      expect(c.pass, isFalse);
      expect(c.valueLine, '');
      expect(c.note, contains('٠٫٠٤'));
    });

    test('a frame the clause does not ask is not asked, and says which clause '
        'governs', () {
      for (final grade in [DuctilityLevel.limited, null]) {
        final checks = base(grade: grade);
        expect(checks.length, 4);
        for (final c in checks) {
          expect(c.state, FrameJointCheckState.notAsked);
          expect(c.hasBothNumbers, isFalse);
          expect(c.valueLine, '');
          expect(c.pass, isFalse);
        }
      }
      expect(
        base(grade: DuctilityLevel.limited).first.note,
        contains('٦-٨-٢-٢-٣'),
      );
    });

    test('no beam capacity: not computed, never a pass', () {
      final c = byKey(base(beams: null), 'c');
      expect(c.state, FrameJointCheckState.notComputed);
      expect(c.hasBothNumbers, isFalse);
    });
  });

  group('the check on the frame path', () {
    test('an adequate frame carries the four rows, and its verdict is not '
        'moved by a row that was not asked', () {
      final d = designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          fy: 400,
          ductility: DuctilityLevel.adequate,
          columnContinuous: false,
        ),
      );
      expect(d.jointChecks.length, 4);
      expect(byKey(d.jointChecks, 'a1').state, FrameJointCheckState.passed);
      expect(byKey(d.jointChecks, 'a2').state, FrameJointCheckState.passed);
      expect(byKey(d.jointChecks, 'b').state, FrameJointCheckState.passed);
      // 90 kN of compression against 0.04 x 300 x 500 x 30 = 180 kN: the
      // strong-column condition is not asked of this frame.
      expect(byKey(d.jointChecks, 'c').state, FrameJointCheckState.notAsked);
      expect(d.verdict, isNot('FAIL'));
    });

    test('a 250 mm column fails (أ) and the verdict says 6-8-2-3-2', () {
      final d = designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          fy: 400,
          ductility: DuctilityLevel.adequate,
          columnContinuous: false,
          columnWidthMm: 250,
        ),
      );
      expect(d.verdict, 'FAIL');
      expect(d.reason, contains('6-8-2-3-2'));
      expect(d.reason, contains('250'));
    });

    test(
      'the same frame with no grade declared is not judged on the clause',
      () {
        final d = designPortalFrame(
          const PortalFrameInput(
            fcu: 30,
            fy: 400,
            columnWidthMm: 250,
            columnContinuous: false,
          ),
        );
        for (final c in d.jointChecks) {
          expect(c.state, FrameJointCheckState.notAsked);
        }
        expect(d.reason, isNot(contains('6-8-2-3-2')));
      },
    );
  });

  group('6-8-2-2-3, the limited frame\'s column', () {
    List<FrameJointCheck> limited({
      double fy = 420,
      double bar = 16,
      double stirrup = 8,
      double least = 300,
      int faces = 3,
      double? spacing = 120,
      DuctilityLevel? grade = DuctilityLevel.limited,
    }) => limitedColumnChecks(
      grade: grade,
      fyColumn: fy,
      smallestColumnBarMm: bar,
      stirrupDiaMm: stirrup,
      leastSectionMm: least,
      barsPerFace: faces,
      providedSpacingMm: spacing,
    );

    test('s_o is the smallest of four, and 420 steel takes 8 d_b', () {
      // 8 x 16 = 128, 24 x 8 = 192, 300/2 = 150, 150 -> s_o = 128.
      final so = byKey(limited(), 'so');
      expect(so.clause, '6-8-2-2-3');
      expect(so.page, 'p.6-84');
      expect(so.limit, 128);
      expect(so.state, FrameJointCheckState.passed);
      expect(so.valueLine, '120 mm ≤ 128 mm');
    });

    test('500 steel takes 6 d_b, and the same spacing fails', () {
      // 6 x 16 = 96 -> s_o = 96, and 120 mm is over it.
      final so = byKey(limited(fy: 500), 'so');
      expect(so.limit, 96);
      expect(so.state, FrameJointCheckState.failed);
      expect(so.value, 120);
    });

    test('a 400 steel has no row on the page, so s_o is not computed', () {
      final so = byKey(limited(fy: 400), 'so');
      expect(so.state, FrameJointCheckState.notComputed);
      expect(so.hasBothNumbers, isFalse);
      expect(so.note, contains('400'));
      // And the row over the rest of the height follows it, because its limit
      // is built on the same s_o.
      expect(
        byKey(limited(fy: 400), 'soRest').state,
        FrameJointCheckState.notComputed,
      );
    });

    test('the rest of the height is 2 s_o, capped at 200', () {
      // s_o = 128 -> 2 s_o = 256, so the cap governs: 200.
      final rest = byKey(limited(spacing: 190), 'soRest');
      expect(rest.limit, 200);
      expect(rest.state, FrameJointCheckState.passed);
      // 190 mm passes the rest of the height and fails the critical region.
      expect(
        byKey(limited(spacing: 190), 'so').state,
        FrameJointCheckState.failed,
      );
    });

    test('a spacing nobody entered is not computed, never a pass', () {
      final so = byKey(limited(spacing: null), 'so');
      expect(so.state, FrameJointCheckState.notComputed);
      expect(so.pass, isFalse);
      expect(so.note, contains('ناقصة'));
    });

    test('(ب) three bars a face', () {
      expect(
        byKey(limited(faces: 2), 'faces').state,
        FrameJointCheckState.failed,
      );
      expect(
        byKey(limited(faces: 3), 'faces').state,
        FrameJointCheckState.passed,
      );
    });

    test('an adequate frame is not asked the limited clause', () {
      final rows = limited(grade: DuctilityLevel.adequate);
      for (final r in rows) {
        expect(r.state, FrameJointCheckState.notAsked);
        expect(r.clause, '6-8-2-2-3');
        expect(r.note, contains('٦-٨-٢-٣-٢'));
      }
    });

    test('on the frame path: a limited frame carries the three rows and a '
        'failing spacing turns the verdict', () {
      // The default cage is two bars a face, and (ب) asks three: the frame
      // fails on the bars before the spacing is even entered.
      final defaultCage = designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          fy: 400,
          ductility: DuctilityLevel.limited,
          columnContinuous: false,
        ),
      );
      expect(defaultCage.jointChecks.length, 3);
      expect(defaultCage.jointChecks.first.clause, '6-8-2-2-3');
      expect(
        byKey(defaultCage.jointChecks, 'faces').state,
        FrameJointCheckState.failed,
      );
      expect(defaultCage.verdict, 'FAIL');
      expect(defaultCage.reason, contains('6-8-2-2-3 (ب)'));

      // Three bars a face, 400 steel: s_o has no row on the page, so the
      // spacing is not computed and does not move the verdict.
      final steel400 = designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          fy: 400,
          ductility: DuctilityLevel.limited,
          columnFaceBars: 3,
          columnStirrupSpacingMm: 120,
          columnContinuous: false,
        ),
      );
      expect(
        byKey(steel400.jointChecks, 'so').state,
        FrameJointCheckState.notComputed,
      );
      expect(steel400.reason, isNot(contains('(أ)')));

      // With 420 steel the same frame computes, and 200 mm is over s_o = 128.
      final failing = designPortalFrame(
        const PortalFrameInput(
          fcu: 30,
          ductility: DuctilityLevel.limited,
          columnFaceBars: 3,
          fy: 420,
          columnStirrupSpacingMm: 200,
          columnContinuous: false,
        ),
      );
      expect(
        byKey(failing.jointChecks, 'so').state,
        FrameJointCheckState.failed,
      );
      expect(failing.verdict, 'FAIL');
      expect(failing.reason, contains('6-8-2-2-3 (أ)'));
      expect(failing.reason, contains('200'));
    });
  });
}
