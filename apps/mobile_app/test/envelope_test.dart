// The envelope must bound every case it solved, and every value it reports must
// be reproduced by the case it names.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';
import 'package:astruct/influence/load_cases.dart';

void main() {
  final twoSpan = BeamModel(
    spans: const [6, 6],
    supports: const [SupportKind.pin, SupportKind.roller, SupportKind.roller],
  );
  const dead = [BeamLoad.uniform(0, 12, 4)];
  const live = [BeamLoad.uniform(0, 12, 6)];

  test('it solves the dead case, the full case and one per span', () {
    final e = buildEnvelope(twoSpan, dead: dead, live: live, stations: 40);
    expect(e.stable, isTrue, reason: e.error);
    expect(e.caseCount, 4);
    expect(e.cases.first, 'دائم فقط');
    expect(e.cases[1], 'دائم + حيّ كامل');
  });

  test('the envelope bounds every case at every station', () {
    final e = buildEnvelope(twoSpan, dead: dead, live: live, stations: 40);
    for (final (name, loads) in beamCases(twoSpan, dead, live)) {
      final s = solveBeam(twoSpan.withLoads(loads));
      for (var i = 0; i < e.xs.length; i++) {
        final m = s.momentAt(e.xs[i]);
        expect(
          m,
          lessThanOrEqualTo(e.maxM[i] + 1e-9),
          reason: '$name at ${e.xs[i]}',
        );
        expect(
          m,
          greaterThanOrEqualTo(e.minM[i] - 1e-9),
          reason: '$name at ${e.xs[i]}',
        );
      }
    }
  });

  test('every reported value is reproduced by the case it names', () {
    final e = buildEnvelope(twoSpan, dead: dead, live: live, stations: 40);
    final byName = <String, BeamSolution>{
      for (final (name, loads) in beamCases(twoSpan, dead, live))
        name: solveBeam(twoSpan.withLoads(loads)),
    };
    for (var i = 0; i < e.xs.length; i++) {
      final named = byName[e.maxMCase[i]]!;
      expect(
        named.momentAt(e.xs[i]),
        closeTo(e.maxM[i], 1e-9),
        reason: 'max M at ${e.xs[i]} from ${e.maxMCase[i]}',
      );
      final namedMin = byName[e.minMCase[i]]!;
      expect(
        namedMin.momentAt(e.xs[i]),
        closeTo(e.minM[i], 1e-9),
        reason: 'min M at ${e.xs[i]} from ${e.minMCase[i]}',
      );
    }
  });

  test('the worst hogging comes from live on both spans', () {
    final e = buildEnvelope(twoSpan, dead: dead, live: live, stations: 40);
    final atSupport = e.xs.indexWhere((x) => (x - 6).abs() < 1e-9);
    expect(atSupport, greaterThanOrEqualTo(0));
    expect(e.minMCase[atSupport], 'دائم + حيّ كامل');
    expect(e.minM[atSupport], closeTo(-45, 1e-6));
  });

  test('one span lists two cases, not a repeated alternating one', () {
    final one = BeamModel(
      spans: const [6],
      supports: const [SupportKind.pin, SupportKind.roller],
    );
    final e = buildEnvelope(
      one,
      dead: const [BeamLoad.uniform(0, 6, 4)],
      live: const [BeamLoad.uniform(0, 6, 6)],
      stations: 20,
    );
    expect(e.stable, isTrue, reason: e.error);
    expect(e.caseCount, 2);
    expect(e.cases, ['دائم فقط', 'دائم + حيّ كامل']);
  });

  test('the worst sagging in a span comes from live on that span only', () {
    final e = buildEnvelope(twoSpan, dead: dead, live: live, stations: 60);
    final atMid = e.xs.indexWhere((x) => (x - 3).abs() < 1e-9);
    expect(e.maxMCase[atMid], 'دائم + حيّ على البحر 1');
  });
}
