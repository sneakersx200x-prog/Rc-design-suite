// The combination engine against the clause's own equations, one at a time,
// and against the three rules the clause states in words: no wind with
// earthquake, no U below (3-1), and alpha asked rather than assumed.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combination_engine.dart';
import 'package:astruct/seismic_engine.dart' show BuildingUse;

LoadCase dead(double n) =>
    LoadCase(name: 'D', type: LoadCaseType.dead, effects: {'N': n});
LoadCase live(double n) =>
    LoadCase(name: 'L', type: LoadCaseType.live, effects: {'N': n});
LoadCase wind(double n) =>
    LoadCase(name: 'W', type: LoadCaseType.wind, effects: {'N': n});
LoadCase seismic(double n) =>
    LoadCase(name: 'S', type: LoadCaseType.seismic, effects: {'N': n});

double? valueOf(CombinationReport r, String id, String effect) {
  for (final c in r.results) {
    if (c.combination.id == id) return c.values[effect];
  }
  return null;
}

void main() {
  group('the equations, one at a time', () {
    test('gravity: (3-1), (3-2), (3-6) and the service cases', () {
      final r = runCombinations(
        cases: [dead(100), live(40)],
        use: BuildingUse.residential,
        deadTotalKN: 100,
        liveTotalKN: 40,
      );
      expect(r.gates, isEmpty, reason: r.gates.join('\n'));
      expect(valueOf(r, '3-1', 'N'), closeTo(204, 1e-9));
      // L 40 <= 75% of D 100, so (3-2) applies: 1.50 x 140.
      expect(valueOf(r, '3-2', 'N'), closeTo(210, 1e-9));
      expect(valueOf(r, '3-6', 'N'), closeTo(90, 1e-9));
      expect(valueOf(r, '3-13-a', 'N'), closeTo(140, 1e-9));
      expect(valueOf(r, '3-14-a', 'N'), closeTo(90, 1e-9));
      expect(r.envelopeMax['N']!.value, closeTo(210, 1e-9));
      expect(r.envelopeMax['N']!.combinationId, '3-2');
      expect(r.envelopeMin['N']!.value, closeTo(90, 1e-9));
    });

    test(
      '(3-2) does not apply when the live load is above 75% of the dead',
      () {
        final r = runCombinations(
          cases: [dead(100), live(80)],
          use: BuildingUse.residential,
          deadTotalKN: 100,
          liveTotalKN: 80,
        );
        expect(valueOf(r, '3-2', 'N'), isNull);
        expect(r.notes.join(' '), contains('٣-٢'));
      },
    );

    test('seismic: (3-5) is 1.12 D + alpha L + S, and (3-9) is 0.90 D + S', () {
      final r = runCombinations(
        cases: [dead(100), live(40), seismic(100)],
        use: BuildingUse.general,
      );
      expect(
        valueOf(r, '3-5', 'N'),
        closeTo(1.12 * 100 + 0.50 * 40 + 100, 1e-9),
      );
      expect(valueOf(r, '3-9', 'N'), closeTo(90 + 100, 1e-9));
    });

    test('the (3-1) floor raises a combination that came out lower', () {
      // 1.12 x 100 + 0.25 x 40 + 10 = 132, below 1.40 x 100 + 1.60 x 40 = 204.
      final r = runCombinations(
        cases: [dead(100), live(40), seismic(10)],
        use: BuildingUse.residential,
      );
      expect(valueOf(r, '3-5', 'N'), closeTo(204, 1e-9));
      final c = r.results.firstWhere((x) => x.combination.id == '3-5');
      expect(c.floorGoverns, isTrue);
      expect(r.notes.join(' '), contains('٣-١'));
    });

    test('wind: (3-4) is 0.80 x (1.40 D + 1.60 L + 1.60 W), (3-8) is 0.90 D + 1.30 W', () {
      final r = runCombinations(
        cases: [dead(100), live(40), wind(100)],
        use: BuildingUse.residential,
      );
      expect(
        valueOf(r, '3-4', 'N'),
        closeTo(1.12 * 100 + 1.28 * 40 + 1.28 * 100, 1e-9),
      );
      expect(valueOf(r, '3-8', 'N'), closeTo(0.90 * 100 + 1.30 * 100, 1e-9));
    });

    test('thermal: (3-11) is a floor on (3-10)', () {
      final r = runCombinations(
        cases: [
          dead(100),
          live(0),
          const LoadCase(
            name: 'T',
            type: LoadCaseType.thermal,
            effects: {'N': 100},
          ),
        ],
        use: BuildingUse.residential,
      );
      // (3-10) = 1.12 x 100 + 1.12 x 100 = 224; (3-11) = 1.40 x 200 = 280.
      expect(valueOf(r, '3-10', 'N'), closeTo(280, 1e-9));
      final c = r.results.firstWhere((x) => x.combination.id == '3-10');
      expect(c.floorGoverns, isTrue);
    });

    test('service (3-13-c): D + alpha L / 1.20 + S / 1.40', () {
      final r = runCombinations(
        cases: [dead(100), live(40), seismic(70)],
        use: BuildingUse.general,
      );
      expect(
        valueOf(r, '3-13-c', 'N'),
        closeTo(100 + 0.50 * 40 / 1.20 + 70 / 1.40, 1e-9),
      );
    });
  });

  group('the clause rules that are not equations', () {
    test('wind and earthquake never share a combination', () {
      final r = runCombinations(
        cases: [dead(100), live(40), wind(30), seismic(50)],
        use: BuildingUse.residential,
      );
      for (final c in r.results) {
        final types = c.combination.types;
        expect(
          types.contains(LoadCaseType.wind) &&
              types.contains(LoadCaseType.seismic),
          isFalse,
          reason: c.combination.id,
        );
      }
      expect(r.notes.join(' '), contains('الرياح والزلزال'));
    });

    test('no building use, no seismic combination - and the gate says why', () {
      final r = runCombinations(
        cases: [dead(100), live(40), seismic(50)],
        use: null,
      );
      expect(r.complete, isFalse);
      expect(valueOf(r, '3-5', 'N'), isNull);
      expect(valueOf(r, '3-9', 'N'), isNull);
      expect(r.gates.single.message, contains('α'));
    });

    test('a missing dead case stops the run', () {
      final r = runCombinations(
        cases: [live(40)],
        use: BuildingUse.residential,
      );
      expect(r.complete, isFalse);
      expect(r.gates.first.message, contains('D'));
    });

    test('two cases of one type is ambiguous, not a sum', () {
      final r = runCombinations(
        cases: [dead(100), dead(50), live(40)],
        use: BuildingUse.residential,
      );
      expect(r.complete, isFalse);
      expect(r.gates.first.message, contains('أكثر من حالة'));
    });

    test('a combination is not produced when its case is absent', () {
      final r = runCombinations(
        cases: [dead(100), live(40)],
        use: BuildingUse.residential,
      );
      expect(valueOf(r, '3-4', 'N'), isNull);
      expect(valueOf(r, '3-8', 'N'), isNull);
    });

    test('two alternatives of one type are enumerated, never summed', () {
      final r = runCombinations(
        cases: [
          dead(100),
          live(40),
          const LoadCase(
            name: 'W-x',
            type: LoadCaseType.wind,
            effects: {'N': 30},
            alternative: true,
          ),
          const LoadCase(
            name: 'W-y',
            type: LoadCaseType.wind,
            effects: {'N': 90},
            alternative: true,
          ),
        ],
        use: BuildingUse.residential,
        deadTotalKN: 100,
        liveTotalKN: 40,
      );
      expect(r.gates, isEmpty, reason: r.gates.join('\n'));
      final windCombos = r.results.where((c) => c.combination.id == '3-4');
      expect(windCombos, hasLength(2));
      expect(windCombos.map((c) => c.label).join(' '), contains('W-x'));
      expect(windCombos.map((c) => c.label).join(' '), contains('W-y'));
      // 3-4 with W-x: 1.12x100 + 1.28x40 + 1.28x30 = 201.6, lifted by the
      // (3-1) floor to 204. With W-y: 278.4, and that is the one that governs.
      expect(r.envelopeMax['N']!.value, closeTo(278.4, 1e-9));
      expect(r.envelopeMax['N']!.combinationId, '3-4');
      // The sum of the two directions appears nowhere.
      expect(
        r.results.any((c) => (c.values['N']! - 480).abs() < 1e-6),
        isFalse,
      );
    });

    test('a mixed pair - one alternative, one not - is refused', () {
      final r = runCombinations(
        cases: [
          dead(100),
          live(40),
          const LoadCase(
            name: 'W-x',
            type: LoadCaseType.wind,
            effects: {'N': 30},
            alternative: true,
          ),
          const LoadCase(
            name: 'W-y',
            type: LoadCaseType.wind,
            effects: {'N': 90},
          ),
        ],
        use: BuildingUse.residential,
      );
      expect(r.complete, isFalse);
      expect(r.gates.first.message, contains('alternative'));
      expect(valueOf(r, '3-4', 'N'), isNull);
    });

    test('the envelope carries the combination that produced each value', () {
      final r = runCombinations(
        cases: [dead(100), live(40), seismic(50)],
        use: BuildingUse.residential,
      );
      final top = r.envelopeMax['N']!;
      final least = r.envelopeMin['N']!;
      expect(
        r.results.map((x) => x.combination.id),
        contains(top.combinationId),
      );
      expect(
        r.results.map((x) => x.combination.id),
        contains(least.combinationId),
      );
      expect(top.value, greaterThanOrEqualTo(least.value));
    });
  });
}
