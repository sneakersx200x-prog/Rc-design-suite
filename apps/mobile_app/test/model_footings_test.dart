// The model carries the pads the app designed, so the 3D screens can draw them.
//
// Nothing in lib used to construct a FootingNode: the model held the grid, the
// floors, the storey height and the design load, and building_3d draws a pad
// only from model.footings. The renderer was fine; the producer was missing.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/model_footings.dart';

import 'app_frame.dart';

void main() {
  // The pads are the project's design, so the test gives the app a project that
  // holds them: a project with no footings of its own draws none.
  setUp(() {
    FootingsProject.resetShared();
    AppState.instance.startProjectIfNone('model footings test');
    enterLoads();
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.reseedFootingsFromChain();
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
    FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
    AppState.instance.saveFootings();
  });
  tearDown(() {
    AppState.instance.project = null;
    FootingsProject.resetShared();
  });

  test('the model the app publishes carries one pad per designed footing', () {
    final model = AppState.instance.model;
    final design = FootingsProject.shared.design();

    expect(model.footings, isNotNull);
    expect(model.footings!.length, design.results.length);
    for (var i = 0; i < design.results.length; i++) {
      final node = model.footings![i];
      final r = design.results[i];
      expect(node.id, r.code);
      expect(node.widthM, closeTo(r.sizeBM, 1e-9));
      expect(node.lengthM, closeTo(r.sizeLM, 1e-9));
      expect(node.depthM, closeTo(r.thicknessMm / 1000, 1e-9));
    }
  });

  test('every pad stands on a grid intersection', () {
    final model = AppState.instance.model;
    final xs = gridLines(model.xSpans);
    final ys = gridLines(model.ySpans);
    for (final f in model.footings!) {
      expect(xs.any((x) => (x - f.xM).abs() < 1e-9), isTrue);
      expect(ys.any((y) => (y - f.yM).abs() < 1e-9), isTrue);
    }
  });

  test('producing the pads changes no design', () {
    final before = FootingsProject.shared
        .design()
        .results
        .map((r) => '${r.code} ${r.sizeBM} ${r.thicknessMm}')
        .toList();
    AppState.instance.model;
    final after = FootingsProject.shared
        .design()
        .results
        .map((r) => '${r.code} ${r.sizeBM} ${r.thicknessMm}')
        .toList();
    expect(after, before);
  });

  test('a model with no footings gets none, not an empty list', () {
    expect(
      modelFootings(
        BuildingModel(),
        FootingsProject(columns: const []).design(),
      ),
      isNull,
    );
  });
}
