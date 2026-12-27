import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

// A seismic project with no seismic case has no column design.
//
// This is the line that keeps the defect closed. The frame engine can now solve
// a lateral case and take the envelope over it, but nothing in the app builds
// that case yet - so a column designed today would be designed on gravity while
// the project says seismic. A screen that warns about it is a warning nobody
// reads; the design itself has to be empty.
void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('column seismic case');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  BuildingModel building() => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 3,
    loads: loadsFor(12.853),
  );

  ColumnsConfig config({bool? seismic, bool? caseComputed}) => ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
    fcu: 30,
    fy: 400,
    coverMm: 25,
    seismic: seismic,
    seismicCaseComputed: caseComputed,
  );

  test('a seismic project with no case names it missing and designs nothing', () {
    final c = config(seismic: true);
    expect(c.seismicCaseRefusal, isNotNull);
    final d = modelColumnDesign(building(), c);
    // The locations are the model's columns; the design behind them is what is
    // absent. A size read off this design is a size nobody computed.
    expect(d.groups, isEmpty, reason: 'no column result exists');
  });

  test('nobody said seismic: no seismic case is not a refusal', () {
    expect(config().seismicCaseRefusal, isNull);
    expect(config(seismic: false).seismicCaseRefusal, isNull);
    // The workbook sheet keeps its seismic flag for its tie spacing and has no
    // frame behind it: the refusal is not a sheet's business.
    expect(config(seismic: true).missing, isEmpty);
  });

  test('seismic with the case computed designs', () {
    final c = config(seismic: true, caseComputed: true);
    expect(c.seismicCaseRefusal, isNull);
    final d = modelColumnDesign(building(), c);
    expect(d.locations, isNotEmpty);
  });
}
