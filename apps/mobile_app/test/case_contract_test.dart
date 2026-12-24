// The case contract, checked from both ends: a producer that satisfies it, a
// consumer that accepts it, and the violations that keep a case out.
//
// FakeProducer is deliberately not the gravity engine, not the seismic module
// and not the wind module. It is a producer written against the contract alone,
// so the wind and seismic agents can check their output shape against the same
// test without waiting for each other, and this test proves the contract is
// satisfiable without either of them existing.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combination_engine.dart';
import 'package:astruct/seismic_engine.dart' show BuildingUse;

/// A producer that implements the contract and nothing else.
///
/// It reports what a real module reports: one case per load type, the canonical
/// effect keys, and - when it cannot finish - a case marked incomplete with its
/// reason, never a zero.
class FakeProducer {
  const FakeProducer({
    this.axialKN = 100,
    this.windKN = 30,
    this.seismicKN = 50,
    this.seismicDriftMissing = false,
  });

  final double axialKN;
  final double windKN;
  final double seismicKN;

  /// The condition a real producer hits: the analysis did not give a drift, so
  /// the seismic case cannot be finished.
  final bool seismicDriftMissing;

  List<LoadCase> produce() => [
    LoadCase(
      name: 'D',
      type: LoadCaseType.dead,
      effects: {EffectKeys.axial: axialKN, EffectKeys.momentX: 0.0},
    ),
    LoadCase(
      name: 'L',
      type: LoadCaseType.live,
      effects: {EffectKeys.axial: 0.4 * axialKN, EffectKeys.momentX: 0.0},
    ),
    LoadCase(
      name: 'W',
      type: LoadCaseType.wind,
      effects: {EffectKeys.axial: windKN, EffectKeys.shearX: windKN},
    ),
    if (seismicDriftMissing)
      const LoadCase(
        name: 'S',
        type: LoadCaseType.seismic,
        effects: {},
        complete: false,
        reason: 'إزاحة الدور المرنة (d_e) مش مدخلة، فالقص الزلزالي مش محسوب.',
      )
    else
      LoadCase(
        name: 'S',
        type: LoadCaseType.seismic,
        effects: {EffectKeys.axial: seismicKN, EffectKeys.shearX: seismicKN},
      ),
  ];
}

void main() {
  group(
    'a producer can satisfy the contract with no consumer in the build',
    () {
      test('every case the fake produces passes the contract', () {
        for (final c in const FakeProducer().produce()) {
          expect(caseContractViolations(c), isEmpty, reason: c.name);
        }
      });

      test('the fake uses the published keys and their units', () {
        final cases = const FakeProducer().produce();
        for (final c in cases) {
          for (final key in c.effects.keys) {
            expect(
              c.unitOf(key),
              isNotNull,
              reason: '$key has no published unit',
            );
          }
        }
        expect(EffectKeys.units[EffectKeys.axial], 'kN');
        expect(EffectKeys.units[EffectKeys.momentX], 'kNm');
      });

      test('a case that cannot be finished says so, with its reason', () {
        final cases = const FakeProducer(seismicDriftMissing: true).produce();
        final s = cases.firstWhere((c) => c.type == LoadCaseType.seismic);
        expect(s.complete, isFalse);
        expect(s.reason, isNotNull);
        expect(caseContractViolations(s), isEmpty);
      });
    },
  );

  group('the consumer accepts the contract', () {
    test('a contract-satisfying producer combines without a gate', () {
      final r = runCombinations(
        cases: const FakeProducer().produce(),
        use: BuildingUse.residential,
        deadTotalKN: 100,
        liveTotalKN: 40,
      );
      expect(r.gates, isEmpty, reason: r.gates.join('\n'));
      expect(r.effects, contains(EffectKeys.axial));
      expect(r.envelopeMax[EffectKeys.axial], isNotNull);
    });

    test('an incomplete case never enters an envelope', () {
      final r = runCombinations(
        cases: const FakeProducer(seismicDriftMissing: true).produce(),
        use: BuildingUse.residential,
      );
      expect(r.complete, isFalse);
      expect(r.gates.map((g) => g.message).join(' '), contains('ناقصة'));
      // No combination that needs S was produced, so no envelope value can
      // have come from it.
      for (final c in r.results) {
        expect(c.combination.types.contains(LoadCaseType.seismic), isFalse);
      }
      expect(r.results.map((c) => c.combination.id), isNot(contains('3-5')));
    });

    test('the two families stay apart with a real producer shape', () {
      final r = runCombinations(
        cases: const FakeProducer().produce(),
        use: BuildingUse.residential,
      );
      expect(
        r.results.map((c) => c.combination.id),
        containsAll(<String>['3-4', '3-5']),
      );
      for (final c in r.results) {
        expect(
          c.combination.types.contains(LoadCaseType.wind) &&
              c.combination.types.contains(LoadCaseType.seismic),
          isFalse,
        );
      }
    });
  });

  group('the violations that keep a case out', () {
    test('no name, no effects, no reason, or a reason on a complete case', () {
      expect(
        caseContractViolations(
          const LoadCase(name: ' ', type: LoadCaseType.dead, effects: {'N': 1}),
        ),
        hasLength(1),
      );
      expect(
        caseContractViolations(
          const LoadCase(name: 'D', type: LoadCaseType.dead, effects: {}),
        ),
        hasLength(1),
      );
      expect(
        caseContractViolations(
          const LoadCase(
            name: 'S',
            type: LoadCaseType.seismic,
            effects: {'N': 1},
            complete: false,
          ),
        ),
        hasLength(1),
      );
      expect(
        caseContractViolations(
          const LoadCase(
            name: 'D',
            type: LoadCaseType.dead,
            effects: {'N': 1},
            reason: 'سبب مش موجود',
          ),
        ),
        hasLength(1),
      );
    });

    test('a value that is not a finite number is a violation', () {
      final bad = LoadCase(
        name: 'D',
        type: LoadCaseType.dead,
        effects: {EffectKeys.axial: double.nan},
      );
      expect(caseContractViolations(bad).single, contains('مش رقم منتهي'));
    });

    test('the consumer refuses a case that breaks the contract', () {
      final r = runCombinations(
        cases: const [
          LoadCase(name: '', type: LoadCaseType.dead, effects: {}),
          LoadCase(name: 'L', type: LoadCaseType.live, effects: {'N': 40}),
        ],
        use: BuildingUse.residential,
      );
      expect(r.complete, isFalse);
      expect(r.gates.length, greaterThanOrEqualTo(2));
    });
  });
}
