import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('braced case');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('measured: the same frame, braced and not', () {
    final model = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6, 6],
      floors: 2,
      loads: loadsFor(12.853),
    );
    const seismic = LateralCase(
      name: 'seismic, along X',
      axis: 'x',
      storeyForcesKN: [200, 160],
      storeyTorsionKNm: [20, 16],
    );

    ColumnsConfig cfg({required bool braced}) => ColumnsConfig(beamMaxDepthMm: 700, 
      fcu: 30,
      fy: 400,
      coverMm: 25,
      nFloors: model.floors,
      floorsPerGroup: 1,
      hGroundM: model.storeyHeightM,
      hTypicalM: model.storeyHeightM,
      brace: braced ? BraceState.braced : BraceState.unbraced,
      braceWallsConcrete: braced,
      braceSymmetric: braced,
      braceNoLargeOpenings: braced,
      braceNoSuddenStiffness: braced,
      braceUniformLoads: braced,
    );

    final unbraced = modelColumnDesign(
      model,
      cfg(braced: false),
      const {},
      null,
      null,
      const {},
      null,
      const [seismic],
    );
    final braced = modelColumnDesign(
      model,
      cfg(braced: true),
      const {},
      null,
      null,
      const {},
      null,
      const [seismic],
    );

    // ignore: avoid_print
    print(
      '  unbraced groups ${unbraced.groups.length} '
      'braced groups ${braced.groups.length}',
    );
    for (
      var i = 0;
      i < unbraced.groups.length && i < braced.groups.length;
      i++
    ) {
      final u = unbraced.groups[i];
      final b = braced.groups[i];
      // ignore: avoid_print
      print(
        '  ${u.code}  lambda ${u.lambda.toStringAsFixed(1)} -> '
        '${b.lambda.toStringAsFixed(1)}   '
        '${u.bMm.toStringAsFixed(0)}x${u.hMm.toStringAsFixed(0)} -> '
        '${b.bMm.toStringAsFixed(0)}x${b.hMm.toStringAsFixed(0)}   '
        'As ${u.asProvidedMm2.toStringAsFixed(0)} -> '
        '${b.asProvidedMm2.toStringAsFixed(0)}',
      );
    }

    // What this test holds today: the brace classification does not reach the
    // frame. Every lambda here is between 5.8 and 7.2, far below both limits
    // (10 unbraced, 15 braced), so the limit never binds and the design is the
    // same column either way. The day the braced state starts changing the
    // frame - by keeping the lateral case off a braced building's columns, or
    // by anything else - this expectation fails and the change is a decision
    // somebody made, not a number that drifted.
    //
    // The decision itself, made and written here rather than left to be
    // inferred: a braced building's columns are still designed on the full
    // lateral case. The frame is analysed on its own and the walls are not in
    // the model, so taking the moment down because the building is braced would
    // remove a resistance the analysis never put in - a force taken away with
    // nothing standing in its place. The conservatism is the only substitute
    // there is for walls the model does not carry.
    //
    // It is a temporary stand-in, not a design position. The moment the walls
    // enter the model, the share the frame takes becomes a computed
    // distribution by compatibility instead of an assumption, and this
    // expectation is replaced by that calculation - not relaxed.
    expect(braced.groups.length, unbraced.groups.length);
    for (var i = 0; i < unbraced.groups.length; i++) {
      final u = unbraced.groups[i];
      final b = braced.groups[i];
      expect(b.bMm, u.bMm, reason: '${u.code} section moved');
      expect(b.hMm, u.hMm, reason: '${u.code} section moved');
      expect(b.asProvidedMm2, u.asProvidedMm2, reason: '${u.code} steel moved');
      expect(b.lambda, u.lambda, reason: '${u.code} lambda moved');
    }
  });
}
