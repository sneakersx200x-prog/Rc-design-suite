// جدول ٤-١٣، ص.٤-٧٢: the cover is not a typed number that happens to be 25.
//
// The beam measured its section to the steel using the typed cover alone, so a
// beam in a class 3 exposure at f_cu 20 was detailed 10 mm short of the table
// and nothing said so. The cover is now the largest of the typed cover, the
// table's value for the class and f_cu, and the largest bar in the section - and
// a beam with no exposure class refuses rather than taking a cover nobody
// entered.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/load_model.dart';
import 'package:astruct/project_store.dart';

import 'fixtures/beam_inputs.dart';

void main() {
  test('Table 4-13, general column: the class sets it and weaker concrete adds '
      'one step', () {
    // f_cu > 25 / f_cu <= 25 for each class, which is the table's own direction.
    expect(table413CoverMm(exposureClass: 1, fcu: 30), 20);
    expect(table413CoverMm(exposureClass: 1, fcu: 20), 25);
    expect(table413CoverMm(exposureClass: 2, fcu: 30), 25);
    expect(table413CoverMm(exposureClass: 2, fcu: 25), 30);
    expect(table413CoverMm(exposureClass: 3, fcu: 30), 30);
    expect(table413CoverMm(exposureClass: 3, fcu: 20), 35);
    expect(table413CoverMm(exposureClass: 4, fcu: 40), 40);
    expect(table413CoverMm(exposureClass: 4, fcu: 20), 45);
  });

  test('the section is measured to the table cover when the table is larger '
      'than what was typed', () {
    BeamResult withClass(int cls) => designBeam(
      mildSteel: false,
      exposureClass: cls,
      width: 250,
      depth: 500,
      fcu: 20,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
    );
    // Class 1 at f_cu 20 asks 25 mm, which is what was typed: no change.
    final one = withClass(1);
    // Class 3 at f_cu 20 asks 35 mm, so the section is measured 10 mm less
    // deep to the steel than the typed cover alone would have made it.
    final three = withClass(3);
    expect(one.dBottom, closeTo(459, 1e-9));
    expect(three.dBottom, closeTo(449, 1e-9));
    expect(one.dBottom - three.dBottom, closeTo(10, 1e-9));
  });

  test('a beam with no exposure class refuses, and names the table', () async {
    // A project that has set its geometry and its steel and not its exposure
    // class. The demo building states class 1 as one of the app's own values, so
    // the refusal is only visible on a real project - which is where it matters.
    final tmp = await Directory.systemTemp.createTemp('beamcover');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    final p = await AppState.instance.store.create('c');
    AppState.instance.project = p;
    p.setValue('model', 'xSpans', <double>[5, 5]);
    p.setValue('model', 'ySpans', <double>[6, 6]);
    p.setValue('model', 'floors', 2);
    p.setValue('model', 'storeyHeightM', 3.1);
    p.setValue('slab', 'fcu', 30);
    p.setValue('slab', 'fy', 400);
    p.setValue('slab', 'mildSteel', false);

    expect(beamExposureClassFromAppState(), isNull);
    final model = AppState.instance.model;
    final d = designBeamLineWithLoads(model, model.beamLines.first);
    expect(d.design.depthMm, 0);
    expect(d.design.governing, 'not resolved');
    expect(d.design.assumptions.first, contains('exposure class'));
    expect(d.design.assumptions.first, contains('٤-١٣'));

    // Stating it designs the line, so the refusal is the missing value and not
    // something else about this project.
    p.setValue('cover', 'exposure', 'carbonation');
    expect(beamExposureClassFromAppState(), 1);
    final again = designBeamLineWithLoads(
      AppState.instance.model,
      AppState.instance.model.beamLines.first,
    );
    expect(again.design.depthMm, greaterThan(0));

    AppState.instance.store.dispose();
    AppState.instance.project = null;
  });

  _deflectionDepthGroup();
  _serviceLoadGroup();
}

// The deflection depth is not a zero.
//
// hisDepthMm() returns 0 when the line has no span, and 0 in the section search
// means "no constraint" - the two are indistinguishable once the search runs, so
// a line with no span was sized on the moment depth alone with nothing on the
// card to say the L/d rule had been skipped. Zero is a passing answer, and
// nothing about it says "unknown".
void _deflectionDepthGroup() {
  test('a line with no span refuses rather than skipping the L/d rule', () {
    final empty = ContinuousBeam(const []).solve();
    final d = designBeamLine(
      empty,
      beamInputs(mildSteel: false, exposureClass: 1),
    );
    expect(d.depthMm, 0);
    expect(d.governing, 'not resolved');
    expect(d.assumptions.first, contains('span'));
    expect(d.assumptions.first, contains('C60'));
  });
}

// The service set: the deflection's first missing input, closed with the
// model's own factors rather than a guessed one.
void _serviceLoadGroup() {
  test('the service load is the same parts without the factors, not the '
      'factored load divided by one', () {
    const lm = LoadModel();
    // His Loads C32 is 1.4 x 6.895 + 1.6 x 2.000 = 12.853, and the service load
    // is 6.895 + 2.000 = 8.895. Dividing 12.853 by either factor gives neither.
    expect(lm.totalDeadKnm2, closeTo(6.895, 1e-9));
    expect(lm.liveKnm2, closeTo(2.0, 1e-9));
    expect(lm.serviceKnm2, closeTo(8.895, 1e-9));
    expect(lm.factoredKnm2, closeTo(12.853, 1e-9));
  });

  test('the line carries a service envelope beside the ultimate one', () {
    final model = BuildingModel();
    final d = designBeamLineWithLoads(
      model,
      model.beamLines.first,
      mildSteel: false,
      exposureClass: 1,
    );
    final service = d.serviceEnvelope;
    expect(service, isNotNull);
    // The service moment is smaller, and it is not the ultimate one scaled by a
    // single factor: the dead and live parts carry 1.4 and 1.6, so the ratio
    // differs from either.
    expect(service!.maxAbsMomentKNm, greaterThan(0));
    expect(service.maxAbsMomentKNm, lessThan(d.result.designMoment));
  });
}
