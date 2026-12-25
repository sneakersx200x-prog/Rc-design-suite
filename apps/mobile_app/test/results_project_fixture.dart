// The project «النتائج» is photographed on: a building with its inputs entered.
//
// The page prints no steel for a project that holds no grade and no load, and
// no cover for a schedule that has not been told its exposure: that refusal is
// the page's own rule, and a screenshot of a project with nothing entered would
// show it rather than the screen. So the fixture enters what a real project
// carries - the two grades, the seven loads, the covers and the aggregate - and
// the figures on the screen are then the figures the app gives that building.
import 'package:astruct/app_state.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';

import 'schedule_materials_fixture.dart';

void villaWithInputs({String name = 'Villa 04'}) {
  AppState.instance.project = null;
  AppState.instance.startProjectIfNone(name);
  final p = AppState.instance.project!;
  p.setValue('slab', 'fcu', 30);
  p.setValue('slab', 'fy', 400);
  p.setValue('cover', 'exposure', 'carbonation');
  p.setValue('cover', 'aggregate', 'carbonate');
  p.setValue('cover', 'aggregateSize', 20);
  p.setValue('cover', 'slab', 20);
  p.setValue('cover', 'beam', 25);
  p.setValue('cover', 'column', 25);
  p.setValue('cover', 'footing', 50);
  p.setValue('cover', 'fireHours', 2);
  p.setValue('cover', 'slabThickness', 140);
  putHisLoads(p);
  // The soil report's own number: the footings engine has no default bearing
  // pressure, and a schedule built without one refuses the pads rather than
  // designing them on a table's 250 kPa.
  FootingsProject.shared.config = const FootingsConfig(
    qAllow: 150,
    foundingDepth: 1.5,
  );
}
