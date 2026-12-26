// The beams screen had no verdict: a line that could not be designed looked
// like a line that was. These tests pin the four states and prove each one is
// reachable, so a default model where every line passes cannot be mistaken for
// a layer that never says anything else.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_loads.dart';
import 'package:astruct/beam_verdict.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

BuildingModel _model({double storeyHeight = 3.1}) => BuildingModel(
  xSpans: const [5, 5, 5],
  ySpans: const [6, 6],
  floors: 5,
  storeyHeightM: storeyHeight,
);

// The grades are the test's own, named here and passed in. The app has no
// fallback for them: the beam's depth, its steel and its lever arm all come off
// f_cu and f_y, and a 30/400 fallback designed a beam for another building.
const double _fcu = 30;
const double _fy = 420;

void main() {
  // The grades the project holds, set once. The app used to fall back to 30/400
  // when no project was open, and the fallback was removed on purpose: a beam
  // designed on grades nobody entered is a beam for another building. A test
  // that wants a designed beam has to give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'verdict',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);
  test('every line of the default model has a verdict', () {
    final model = _model();
    expect(model.beamLines, isNotEmpty);
    for (final line in model.beamLines) {
      final r = beamVerdictOf(
        designBeamLineWithLoads(
          model,
          line,
          columnWidthM: model.columnSideM,
          fcu: _fcu,
          fy: _fy,
        )!,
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
        firePeriodHours: null,
      )!,
    );
    expect(r.verdict, BeamVerdict.inputBlocked);
  });

  test('a fire period the table does not carry is REVIEW', () {
    final model = _model();
    final r = beamVerdictOf(
      designBeamLineWithLoads(
        model,
        model.beamLines.first,
        firePeriodHours: 3,
      )!,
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
        firePeriodHours: null,
      )!,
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
      designBeamLineWithLoads(tight, tight.beamLines.first)!,
    );
    // A line no singly reinforced section fits is not a pass any more: the
    // search falls back to a section that leans on compression steel
    // (cl ٤-٢-١-٢-٤-د), and the verdict says so. What it must never be is a
    // silent pass, and the reason must name which of the two it is.
    expect(r.verdict, isNot(BeamVerdict.pass));
    expect(
      r.reason.contains('no section fits the') ||
          r.reason.contains('compression steel'),
      isTrue,
      reason: 'the verdict has to say why: ${r.reason}',
    );
  });
}
