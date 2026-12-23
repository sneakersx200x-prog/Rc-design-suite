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
  AppState.instance.project = p;
}
