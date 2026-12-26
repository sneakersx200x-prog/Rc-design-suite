// The base moments are an envelope, like the storey tops.
//
// They were not: `columnBaseMomentsKNm` took the last case solved, and the last
// case is every span loaded - the one case that puts almost nothing at an
// interior support, because the two spans meeting there carry equal hogging
// moments and cancel. A footing designed on it was designed on one case's base
// moment, and on the wrong side.
//
// The numbers below are the five cases of a three-span line: dead alone, live
// on one span at a time, and all spans loaded.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';

import 'loads_fixture.dart';

void main() {
  BuildingModel model() => BuildingModel(
    xSpans: const [5.0, 5.0, 5.0],
    ySpans: const [5.0, 5.0, 5.0],
    floors: 3,
    loads: loadsFor(2.0),
  );

  test('every support takes the largest base moment any case puts there', () {
    final m = model();
    final line = m.beamLines.firstWhere((l) => l.name == 'X2');
    final f = solveLineFrameEnveloped(m, line, fcu: 30, fy: 400)!;

    // Each case solved on its own, so the envelope is checked against the
    // numbers it is meant to envelope rather than against itself.
    final base = spanLoads(m, line, fcu: 30, fy: 400)!;
    final n = line.beams.length;
    final cases = <List<double>>[
      [for (var i = 0; i < n; i++) base.dead[i]],
      for (var i = 0; i < n; i++)
        [
          for (var k = 0; k < n; k++)
            base.dead[k] + (k == i ? base.live[k] : 0.0),
        ],
      [for (var k = 0; k < n; k++) base.dead[k] + base.live[k]],
    ];
    for (var i = 0; i < f.columnBaseMomentsKNm.length; i++) {
      var worst = 0.0;
      for (final w in cases) {
        final r = solveLineFrame(m, line, loadKNm: w);
        if (r == null) continue;
        final v = r.columnBaseMomentsKNm[i].abs();
        if (v > worst) worst = v;
      }
      expect(
        f.columnBaseMomentsKNm[i].abs(),
        closeTo(worst, 1e-9),
        reason: 'support $i',
      );
      // And the base list agrees with the single number the callers read.
      expect(f.baseByStoreyKNm.first[i].abs(), closeTo(worst, 1e-9));
    }
  });

  test('the all-spans-loaded case alone understates an interior support', () {
    final m = model();
    final line = m.beamLines.firstWhere((l) => l.name == 'X2');
    final base = spanLoads(m, line, fcu: 30, fy: 400)!;
    final n = line.beams.length;

    // The case the envelope used to take: every span loaded.
    final allLoaded = solveLineFrame(
      m,
      line,
      loadKNm: [for (var k = 0; k < n; k++) base.dead[k] + base.live[k]],
    )!;
    // And one pattern case, live on the second span only.
    final patterned = solveLineFrame(
      m,
      line,
      loadKNm: [
        for (var k = 0; k < n; k++)
          base.dead[k] + (k == 1 ? base.live[k] : 0.0),
      ],
    )!;

    final envelope = solveLineFrameEnveloped(m, line, fcu: 30, fy: 400)!;
    // The interior support: all-loaded puts almost nothing there, the pattern
    // puts the largest moment of any case, and the envelope must carry the
    // pattern's.
    expect(allLoaded.columnBaseMomentsKNm[1].abs(), lessThan(0.5));
    expect(patterned.columnBaseMomentsKNm[1].abs(), greaterThan(2.5));
    // The envelope carries the worst pattern at that support, which is not
    // necessarily the one this test loaded: the other span's pattern puts more
    // there. What matters is that it is a pattern's number and not the
    // all-loaded case's.
    expect(
      envelope.columnBaseMomentsKNm[1].abs(),
      greaterThanOrEqualTo(patterned.columnBaseMomentsKNm[1].abs()),
      reason: 'the envelope must carry a pattern, not the all-loaded case',
    );
    expect(
      envelope.columnBaseMomentsKNm[1].abs(),
      greaterThan(10 * allLoaded.columnBaseMomentsKNm[1].abs()),
      reason: 'the case it used to read was an order of magnitude under',
    );
  });
}
