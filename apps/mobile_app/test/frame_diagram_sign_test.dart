// The diagram signs are load-bearing: a flipped end moment draws sagging at
// every support, which reads as a right picture while being wrong.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame_diagrams.dart';
import 'package:astruct/line_frame.dart';

import 'engine_fixtures.dart';

void main() {
  // The grades are the project's, and the app has no fallback for them: without
  // them the line has no design, the frame has no span loads, and every
  // assertion below would be about nothing.
  installFixtureProject();
  // Every test, not only the first: tearDown clears the project, so a one-time
  // install at the top of main leaves the second test designing on nothing.
  setUp(installFixtureProject);
  tearDown(clearFixtureProject);

  final model = fixtureModel();
  final line = model.beamLines.firstWhere((l) => l.name == 'X1');
  final env = envelopeLineFrame(model, line)!;
  final mesh = buildLineFrame(model, line, spanLoads(model, line)!.dead);

  bool horizontal(int member) =>
      (mesh.nodes[mesh.members[member].i].y -
              mesh.nodes[mesh.members[member].j].y)
          .abs() <
      1e-9;

  // A flipped j end puts the largest value at the support instead of midspan and
  // turns the end positive, so both are checked on every beam of the frame.
  test(
    'every beam carries its largest sagging between its ends, not at one',
    () {
      var beams = 0;
      for (var i = 0; i < mesh.members.length; i++) {
        if (!horizontal(i)) continue;
        beams++;
        final d = env.momentOf(i)!;
        final peak = d.values.indexOf(d.values.reduce((a, b) => a > b ? a : b));
        expect(
          peak,
          greaterThan(0),
          reason: 'member $i: sagging starts at a support',
        );
        expect(
          peak,
          lessThan(d.values.length - 1),
          reason: 'member $i: sagging ends at a support',
        );
        if (d.values[peak] > 5) {
          expect(
            d.values.first,
            lessThan(d.values[peak]),
            reason: 'member $i: i end is not hogging against the sagging',
          );
          expect(
            d.values.last,
            lessThan(d.values[peak]),
            reason: 'member $i: j end is not hogging against the sagging',
          );
        }
      }
      expect(beams, mesh.storeys * mesh.spanCount);
    },
  );

  test(
    'column axial is constant along the member and compression is positive',
    () {
      for (var storey = 0; storey < mesh.storeys; storey++) {
        for (var st = 0; st < mesh.supports; st++) {
          final a = env.axial[mesh.columnMember(storey, st)]!;
          expect(a.values.first, a.values.last);
          expect(
            a.values.first,
            greaterThan(0),
            reason: 'column carries compression',
          );
        }
      }
    },
  );

  test('the envelope maximum is the largest value on any member', () {
    var worst = 0.0;
    for (final d in env.moment.values) {
      for (final v in d.values) {
        if (v.abs() > worst) worst = v.abs();
      }
    }
    expect(env.maxMomentKNm, closeTo(worst, 1e-6));
  });
}
