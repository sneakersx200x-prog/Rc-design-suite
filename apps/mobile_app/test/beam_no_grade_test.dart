// The beam's two grades are the project's, and there is no third number.
//
// `BeamDesignInputs` held 30/400 and `designBeamLineWithLoads` fell back to them
// twice over, so a project that never entered a grade got a section, a steel
// area and a lever arm for another building - and the page said "the loads are
// not entered" while its loads were right there.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no grades, no beam design, and the refusal names the grades', () {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('beam no grade');
    final model = hisProject().model;
    final line = model.beamLines.first;
    // The loads are in his model; the grades are not in the project.
    expect(model.designLoadKnm2, isNotNull);
    expect(designBeamLineWithLoads(model, line), isNull);
    final why = beamLineRefusal(model, line)!;
    expect(why, contains('grades are not entered'));
    expect(why, contains('f_cu'));
    expect(why, contains('f_y'));
    // And it does not blame the loads, which the project holds.
    expect(why.contains('loads are not entered'), isFalse);
  });

  test('a project with the grades designs, and the design carries them', () {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('beam grade');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    final model = hisProject().model;
    final line = model.beamLines.first;
    expect(beamLineRefusal(model, line), isNull);
    final d = designBeamLineWithLoads(model, line)!;
    // The design ran on the project's grades, not on a default.
    expect(d.inputs.fcu, 30);
    expect(d.inputs.fy, 400);
  });

  test('one grade is not a design either', () {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('beam half grade');
    p.setValue('slab', 'fcu', 35.0);
    final model = hisProject().model;
    final line = model.beamLines.first;
    expect(designBeamLineWithLoads(model, line), isNull);
    expect(beamLineRefusal(model, line), contains('f_y'));
  });
}
