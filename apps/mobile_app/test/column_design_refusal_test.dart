// A column design that cannot be made must say what it is missing and refuse.
//
// Two ways the app published a design it never computed:
//   the loop started every column at the model's 500 mm and, when the design
//   produced no row at all, handed that starting section back as the answer: one
//   pass, every column 500, no cycles;
//   a column whose beam line had no design was given an axial of zero and sized
//   on that, which is a column for a building nobody described.
// The verdict is the frame branch's (a refusal is not a pass). These tests hold
// the two things the verdict alone did not fix: the number that was published,
// and the input named in the sentence.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/load_model.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

/// The project's loads with the live load missing: a complete dead load and no
/// live load, which is a project halfway through its inputs.
LoadModel incompleteLoads() => LoadModel.of(
  LoadsInputs(
    gConc: 25,
    tSlab: 140,
    finishes: 1.5,
    plaster: 0.5,
    partitions: 1.2,
    extra: 0.3,
    roofFinishes: 2,
    live: null,
    roofLive: 2,
  ),
  slabThicknessM: 0.14,
  wallKnm2: 11.024 / 2.96,
  wallHeightM: 2.96,
);

void main() {
  tearDown(() => AppState.instance.project = null);

  test(
    'a project with no live load publishes no section, and the load is named',
    () {
      final c = convergeColumns(
        BuildingModel(loads: incompleteLoads()),
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      );
      expect(c.converged, isFalse);
      expect(
        c.sectionsMm,
        isEmpty,
        reason: 'the section the loop started on is not a section it designed',
      );
      expect(c.refusal, isNotNull);
      expect(c.refusal!.toLowerCase(), contains('live'));
    },
  );

  test('the sentence names the cover and the material when they are absent', () {
    // A project that holds nothing: no cover card, no f_cu or f_y. The app's
    // cover card carries placeholders and the other screens design on them, so
    // the loop does not refuse here; what it owes is the naming, in the
    // sentence a refusal prints, so a man is told which input is missing.
    AppState.instance.project = Project(name: 'no cover card');
    final why = columnDesignMissing(BuildingModel()).join('; ').toLowerCase();
    expect(why, contains('cover'), reason: 'the cover is what is absent');
    expect(why, contains('f_cu'), reason: 'the material is what is absent');
    expect(why, contains('f_y'));
  });

  test('a column that only fits at the largest section allowed is named, with the cap', () {
    // Twelve storeys at 23 kN/m2 ask for sections up to 650 mm; a design that
    // allows 400 cannot build them. The verdict is the frame branch's; this
    // holds the sentence that names the columns and the cap it hit.
    // One pass, not six: the cap refuses on the first one, and the other five
    // re-solve the same twelve-storey frame to reach the same refusal. This
    // test holds the sentence, not the cycle count - `maxPasses` is what the
    // convergence tests are for - and six passes took 64 s of a suite that has
    // to run on every commit.
    final c = convergeColumns(
      BuildingModel(loads: loadsFor(23), floors: 12),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400, maxDimMm: 400),
      maxPasses: 1,
    );
    expect(c.converged, isFalse);
    expect(c.refusal, isNotNull);
    expect(c.refusal!, contains('400'), reason: 'the cap is named');
    expect(c.refusal!, contains('C5-G1'), reason: 'the column is named');
  });

  test('a column whose line has no beam design is not published with a zero axial', () {
    // A design load the loads do not produce: the beam design refuses on it, so
    // there is no reaction to hand the column. Pu = 0.0 is not an answer.
    final c = convergeColumns(
      BuildingModel(designLoadKnm2: 20),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(c.converged, isFalse);
    expect(c.refusal, isNotNull);
    for (final g in c.design.groups) {
      expect(
        g.reactionKN,
        greaterThan(0),
        reason: '${g.code} was sized on zero',
      );
    }
    expect(
      c.sectionsMm,
      isEmpty,
      reason: 'a refused design publishes no section',
    );
  });

  test(
    'a design that settles publishes a section for every column, and an axial',
    () {
      final c = convergeColumns(
        BuildingModel(),
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      );
      expect(c.converged, isTrue, reason: 'the demo building settles');
      expect(c.refusal, isNull);
      expect(c.sectionsMm.length, c.design.groups.length);
      for (final g in c.design.groups) {
        expect(
          g.reactionKN,
          greaterThan(0),
          reason: '${g.code} was sized with no axial at all',
        );
      }
    },
  );
}
