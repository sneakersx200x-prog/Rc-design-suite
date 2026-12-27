// A storey-count mismatch is one sentence, not nine refused columns.
//
// The groups are cut from the config's storey count and the moments come from
// the model's. A config asking for five storeys over a two-storey model cuts a
// group with no storeys in it; groupMoment returned null for it and
// _designLocation returned an empty list for the whole column, so every column
// of a two-storey building came back unanalysed and nothing said why.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(() {
    projectWithMaterials();
    // The config reads the project's own model, so the project is where the
    // storey count has to be set for the two to agree.
    AppState.instance.project!.setValue('model', 'floors', 2);
  });
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: 2,
    storeyHeightM: 3.1,
    loads: AppState.instance.loads,
  );

  test('a two-storey model designs, when the config agrees', () {
    final d = modelColumnDesign(model(), columnsConfigFromAppState());
    expect(d.refusal, isNull);
    expect(d.unanalysed, isEmpty);
    expect(d.groups, isNotEmpty);
  });

  test('a config with more storeys refuses in one sentence', () {
    final d = modelColumnDesign(
      model(),
      const ColumnsConfig(beamMaxDepthMm: 700, fcu: 30, fy: 400, nFloors: 5),
    );
    expect(d.groups, isEmpty);
    expect(d.unanalysed, isEmpty, reason: 'no column is blamed for it');
    expect(d.refusal, isNotNull);
    expect(d.refusal, contains('5 storeys'));
    expect(d.refusal, contains('2'));
  });
}
