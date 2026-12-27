// A bay is solved on its own load, or not at all.
//
// The lookup carried `orElse: () => frameLoads.lines.first`, so a bay whose row
// was not found was solved on the first bay's load in the project. Nothing said
// so: the moments came out consistent with the rest of the design, and a bay
// that carries less than its neighbour was designed for the neighbour's number.
// A silent substitution is worse than a refusal, because a refusal is visible.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame_loads.dart';
import 'package:astruct/line_frame.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    loads: AppState.instance.loads,
  );

  test('a bay that has a row takes its own load', () {
    final m = model();
    final inputs = FrameLoadInputs.ofLoads(m.loads)!;
    final frameLoads = computeFrameLoads(m, inputs);
    // Row names carry the bay: the first row is 'X1-1'.
    final own = bayLoadFor(frameLoads, 'X1', 1);
    expect(own.name, 'X1-1');
    // And it is the row the model itself computed, not a copy of another.
    expect(
      frameLoads.lines.where((l) => l.name == 'X1-1').single.liveKnm,
      own.liveKnm,
    );
  });

  test('a bay with no row refuses by name, and never borrows another', () {
    final m = model();
    final inputs = FrameLoadInputs.ofLoads(m.loads)!;
    final frameLoads = computeFrameLoads(m, inputs);
    const name = 'X1';

    // Bay 99 does not exist. Before this test it would have returned the first
    // line's row without a word.
    expect(
      () => bayLoadFor(frameLoads, name, 99),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('bay 99'), contains(name)),
        ),
      ),
    );
  });
}
