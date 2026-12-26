import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/loads_engine.dart';

import 'full_project_fixture.dart';

// The footings screen starts from the model's own columns.
//
// It used to start from four example rows with typed loads: C1 carried 1500 kN
// and was called interior, on a grid where C1 is a corner column that the load
// chain says carries 481.99. The test below is the number main asked for.
void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  test('every column gets a row, on the chain load, with no moment claimed', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
    );
    final chain = LoadChain.build(model);
    final project = FootingsProject.fromModel(model, chain);

    expect(project.seededFromModel, isTrue);
    expect(project.columns.length, model.columns.length); // 12
    // C1 is an end support of two continuous beam lines, so its load is the
    // reactions, not its 7.5 m2 tributary.
    //
    // The number changed on 23 December 2026, when the chain started carrying
    // the beams' own weight. Before that it was 74.30640625 kN a floor and
    // 371.53203125 at the base, which was the panels alone - a footing sized on
    // less than the building weighs. Now, by hand, per floor:
    //
    //   X1 line (Y line 1, the edge): the three 5 m segments carry one 45
    //   degree triangle each, 6.25 m2, so 18.75 m2 x 12.853 = 240.99375 kN over
    //   15 m, which is 16.06625 kN/m; plus its own weight,
    //   0.25 x (h - 0.140) x 25. On three equal spans the end reaction is
    //   0.4 w L.
    //
    //   Y1 line (X line 1): two 6 m segments, one 45 degree trapezoid each,
    //   8.75 m2, so 17.5 m2 x 12.853 = 224.9275 kN over 12 m, which is
    //   18.74395833 kN/m; plus 0.25 x (h - 0.140) x 25. On two equal spans the
    //   end reaction is 0.375 w L.
    //
    // The two panel terms are hand numbers and stay hand numbers. The two depths
    // are not, and pinning them is what made this row go red: the arithmetic was
    // written at X1 500 mm and gave 429.89140625, the design now gives X1 450,
    // its own weight is 0.3125 kN/m lighter, and 0.4 x 0.3125 x 5 is exactly the
    // 0.625 kN a floor the row came up short by. A hand number pinned to a depth
    // goes stale the next time a beam gets deeper, so the depths come from the
    // design and only the panel arithmetic is hand.
    double selfWeight(double depthMm) => 0.25 * (depthMm / 1000 - 0.14) * 25;
    expect(
      model.beamDepthIsProvisional,
      isFalse,
      reason: 'on the provisional 700 mm depth this arithmetic is a fallback',
    );
    final x1Reaction =
        0.4 * (16.06625 + selfWeight(model.beamDepthPerLine['X1']!)) * 5;
    final y1Reaction =
        0.375 *
        (17.5 * 12.853 / 12 + selfWeight(model.beamDepthPerLine['Y1']!)) *
        6;
    // No wall is in this number: the wall is a parameter the chain is given,
    // and this test builds the chain without one.
    final c1 = project.columns.firstWhere((c) => c.code == 'C1');
    expect(c1.puKN, closeTo((x1Reaction + y1Reaction) * model.floors, 1e-9));
    expect(c1.type.name, 'corner');
    // An interior column takes more than a corner does: C5 is an interior
    // support of two lines, and the chain's own edges give its load.
    final c5 = project.columns.firstWhere((c) => c.code == 'C5');
    final chainBase =
        chain.arrivingAt('C5').fold(0.0, (a, l) => a + l.loadKN) * model.floors;
    expect(c5.puKN, closeTo(chainBase, 1e-9));
    expect(c5.puKN, greaterThan(c1.puKN));
    // No row claims a moment it was not given.
    expect(project.columns.every((c) => !c.momentsEntered), isTrue);
  });

  test('the footings the model gives close the chain', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
    );
    final project = FootingsProject.fromModel(model, LoadChain.build(model));
    // The allowable bearing pressure from his soil report: without it the
    // design has no results, so there is no footing to close the chain with.
    project
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    // The grades and the ratio as well: the design refuses on a project with no
    // f_cu, no f_y or no dead/live split, and these are the numbers the sample
    // config carries.
    project.setMaterials(fcu: 30, fy: 400);
    project.setServiceRatio(
      const ServiceRatio(
        ratio: 1.44496908375492,
        raw: 1.44496908375492,
        capped: false,
      ),
    );
    final design = project.design();
    expect(design.results, isNotEmpty);
    final footings = [
      for (final r in design.results)
        ChainFooting(
          code: r.code,
          columnId: r.code,
          sizeBM: r.sizeBM,
          sizeLM: r.sizeLM,
          designedPuKN: r.puKN,
        ),
    ];
    final chain = LoadChain.build(model, footings: footings);
    expect(chain.noPathKN, closeTo(0, 1e-9));
    expect(chain.differenceKN, closeTo(0, 1e-6));
    // And the load each footing was designed on is the chain's own.
    for (final c in model.columns) {
      final base =
          chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN) *
          model.floors;
      expect(chain.designedPuFor(c.id), closeTo(base, 1e-9));
    }
  });

  test('the app seeds the footings from the open project, once', () {
    FootingsProject.shared = FootingsProject(columns: []);
    // A project of this test's own: startProjectIfNone returns the open one,
    // and the seeding this test is about happens when the project opens.
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('seed test');
    final seeded = FootingsProject.shared;
    expect(seeded.seededFromModel, isTrue);
    expect(seeded.columns.length, AppState.instance.model.columns.length);
    // A second call does not overwrite what he may have edited.
    seeded.columns.first.puKN = 1234;
    AppState.instance.seedFootingsFromModel();
    expect(FootingsProject.shared.columns.first.puKN, 1234);
  });
}
