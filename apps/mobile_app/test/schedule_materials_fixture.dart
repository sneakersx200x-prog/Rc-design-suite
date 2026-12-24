// A project that carries the two grades the schedule designs from.
//
// The page prints no steel for a project that does not hold them, so a test that
// walks the element list has to hand it a project that does. One helper, so no
// test can quietly pass a different grade from another.
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void projectWithMaterials({double fcu = 30, double fy = 400}) {
  final p = Project(name: 'materials');
  p.setValue('model', 'fcu', fcu);
  p.setValue('model', 'fy', fy);
  // The loads too: the schedule prints no steel for a project with no design
  // load, which is a refusal the loads screen's own test holds. These are the
  // seven his workbook holds, so the figures the suite already has do not move.
  putHisLoads(p);
  AppState.instance.project = p;
}

/// The seven loads, on a project a test built by hand: the schedule prints no
/// steel for a project with no design load, so a test that walks its rows hands
/// it the loads his workbook holds.
void putHisLoads(Project p) {
  for (final e in <String, double>{
    'gConc': 25,
    'finishes': 1.995,
    'plaster': 0.4,
    'partitions': 1,
    'extra': 0,
    'roofFinishes': 2,
    'live': 2,
    'roofLive': 2,
  }.entries) {
    p.setValue('loads', e.key, e.value);
  }
}
