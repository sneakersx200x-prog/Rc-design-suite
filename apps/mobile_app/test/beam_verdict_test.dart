// The beams screen had no verdict: a line that could not be designed looked
// like a line that was. These tests pin the four states and prove each one is
// reachable, so a default model where every line passes cannot be mistaken for
// a layer that never says anything else.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/building_model.dart';

BuildingModel _model({double storeyHeight = 3.1}) => BuildingModel(
  xSpans: const [5, 5, 5],
  ySpans: const [6, 6],
  floors: 5,
  storeyHeightM: storeyHeight,
);

void main() {
  test('every line of the default model has a verdict', () {
    final model = _model();
    expect(model.beamLines, isNotEmpty);
    for (final line in model.beamLines) {
      final r = beamVerdictOf(
        designBeamLineWithLoads(
          model,
          line,
          mildSteel: false,
          columnWidthM: model.columnSideM,
        ),
      );
      expect(r.verdict, BeamVerdict.pass, reason: '${line.name}: ${r.reason}');
    }
  });

  test('a line with no fire period is INPUT BLOCKED, not a pass', () {
    final model = _model();
    final r = beamVerdictOf(
      designBeamLineWithLoads(
        model,
        model.beamLines.first,
        mildSteel: false,
        firePeriodHours: null,
      ),
    );
    expect(r.verdict, BeamVerdict.inputBlocked);
  });

  test('a fire period the table does not carry is REVIEW', () {
    final model = _model();
    final r = beamVerdictOf(
      designBeamLineWithLoads(
        model,
        model.beamLines.first,
        mildSteel: false,
        firePeriodHours: 3,
      ),
    );
    expect(r.verdict, BeamVerdict.review);
  });

  test('a broken check outranks a missing input', () {
    final tight = BuildingModel(
      xSpans: const [9, 9, 9],
      ySpans: const [9, 9],
      floors: 2,
      storeyHeightM: 2.4,
    );
    // No fire period and a section that cannot be designed: both are true, and
    // the broken check is what a person has to act on.
    final r = beamVerdictOf(
      designBeamLineWithLoads(
        tight,
        tight.beamLines.first,
        mildSteel: false,
        firePeriodHours: null,
      ),
    );
    expect(r.verdict, BeamVerdict.fail);
  });

  test('a line no section fits is FAIL, and says why', () {
    final tight = BuildingModel(
      xSpans: const [9, 9, 9],
      ySpans: const [9, 9],
      floors: 2,
      storeyHeightM: 2.4,
    );
    final r = beamVerdictOf(
      designBeamLineWithLoads(tight, tight.beamLines.first, mildSteel: false),
    );
    expect(r.verdict, BeamVerdict.fail);
    expect(r.reason, 'no section fits the headroom');
  });
}
