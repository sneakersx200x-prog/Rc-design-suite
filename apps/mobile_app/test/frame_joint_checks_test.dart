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
      expect(byKey(base(leastMm: 250, largestMm: 250), 'a2').state,
          FrameJointCheckState.passed);
    });

    test('(أ) the ratio: 300 x 900 is big enough and still fails 0.40', () {
      final checks = base(leastMm: 300, largestMm: 900);
      expect(byKey(checks, 'a1').state, FrameJointCheckState.passed);
      final a2 = byKey(checks, 'a2');
      expect(a2.state, FrameJointCheckState.failed);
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

    test('(ج) the column above is part of the sum, and a missing one is not 0',
        () {
      final withAbove = byKey(base(below: 200, above: 200), 'c');
      expect(withAbove.value, 400);
      final missing = byKey(base(above: null), 'c');
      expect(missing.state, FrameJointCheckState.notComputed);
      expect(missing.note, contains('فوق الوصلة'));
      expect(missing.value, isNull);
    });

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
      expect(base(grade: DuctilityLevel.limited).first.note, contains('٦-٨-٢-٢-٣'));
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
          ductility: DuctilityLevel.adequate,
          columnContinuous: false,
          columnWidthMm: 250,
        ),
      );
      expect(d.verdict, 'FAIL');
      expect(d.reason, contains('6-8-2-3-2'));
      expect(d.reason, contains('250'));
    });

    test('the same frame with no grade declared is not judged on the clause',
        () {
      final d = designPortalFrame(
        const PortalFrameInput(columnWidthMm: 250, columnContinuous: false),
      );
      for (final c in d.jointChecks) {
        expect(c.state, FrameJointCheckState.notAsked);
      }
      expect(d.reason, isNot(contains('6-8-2-3-2')));
    });
  });
}
