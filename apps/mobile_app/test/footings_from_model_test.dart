import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';

// The footings screen starts from the model's own columns.
//
// It used to start from four example rows with typed loads: C1 carried 1500 kN
// and was called interior, on a grid where C1 is a corner column that the load
// chain says carries 481.99. The test below is the number main asked for.
void main() {
  test('every column gets a row, on the chain load, with no moment claimed', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      designLoadKnm2: 12.853,
      floors: 5,
    );
    final chain = LoadChain.build(model);
    final project = FootingsProject.fromModel(model, chain);

    expect(project.seededFromModel, isTrue);
    expect(project.columns.length, model.columns.length); // 12
    // C1 is a corner on this grid: 7.5 m2 x 12.853 x 5 floors = 481.9875 kN.
    final c1 = project.columns.firstWhere((c) => c.code == 'C1');
    expect(c1.puKN, closeTo(481.9875, 1e-9));
    expect(c1.type.name, 'corner');
    // An interior column: 30 m2 x 12.853 x 5 = 1927.95 kN.
    final c5 = project.columns.firstWhere((c) => c.code == 'C5');
    expect(c5.puKN, closeTo(1927.95, 1e-9));
    // No row claims a moment it was not given.
    expect(project.columns.every((c) => !c.momentsEntered), isTrue);
  });

  test('the footings the model gives close the chain', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      designLoadKnm2: 12.853,
      floors: 5,
    );
    final project = FootingsProject.fromModel(model, LoadChain.build(model));
    final design = project.design();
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
      final base = chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN) *
          model.floors;
      expect(chain.designedPuFor(c.id), closeTo(base, 1e-9));
    }
  });

  test('the app seeds the footings from the open project, once', () {
    FootingsProject.shared = FootingsProject(columns: []);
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
