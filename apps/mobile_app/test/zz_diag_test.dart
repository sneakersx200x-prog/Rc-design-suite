import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';
import 'schedule_materials_fixture.dart';

void main() {
  test('two storeys, lateral cases', () {
    projectWithMaterials();
    AppState.instance.project!.setValue('model', 'floors', 2);
    final m = BuildingModel(
      xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5]),
      ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
      floors: 2,
      storeyHeightM: 3.1,
      loads: AppState.instance.loads,
    );
    final cases = [
      LateralCase(name: 'seismic X', axis: 'x', storeyForcesKN: const [200, 160]),
      LateralCase(name: 'seismic Y', axis: 'y', storeyForcesKN: const [200, 160]),
    ];
    final e = frame3Envelope(m, fcuMpa: 30, lateralCases: cases);
    print('ENV moments ${e.moments.length} solved ${e.casesSolved.length} '
        'missing ${e.casesMissing}');
    print('ENV columns ${e.moments.map((x) => "${x.columnId}/${x.storey}").toSet()}');
    final config = columnsConfigFromAppState();
    print('CONFIG nFloors ${config.nFloors} floorsPerGroup ${config.floorsPerGroup} '
        'missing ${config.missing} fcu ${config.fcu}');
    final d = modelColumnDesign(m, config, const {}, null, null, const {},
        null, cases);
    print('DESIGN loc ${d.locations.length} groups ${d.groups.length} '
        'unanalysed ${d.unanalysed}');
  });
}
