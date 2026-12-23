// The set for the project that is open: every element the app designs, on one
// DXF sheet, from the app's own engines.
//
// It mirrors set_for_app.dart, which builds the PDF set: the same models, the
// same designs, so the two sets describe the same building. A member the app
// cannot design is left out rather than drawn empty.

import '../app_state.dart';
import '../beam_loads.dart';
import '../building_model.dart';
import '../column_convergence.dart';
import '../footing_engine.dart';
import '../report/set_from_model.dart' show twoWayDesignFor;
import '../wall_engine.dart';
import '../walls_screen.dart';
import 'beam_dxf.dart';
import 'column_dxf.dart';
import 'dxf_set.dart';
import 'footing_dxf.dart';
import 'slab_dxf.dart';
import 'wall_dxf.dart';

/// The set for the open project, in millimetres, as one drawing.
DxfSet appDxfSet({DateTime? date}) {
  final model = AppState.instance.model;
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  final isDemo = AppState.instance.project == null;
  final stamp = date ?? DateTime.now();

  final set = DxfSet(projectName: name, columns: 0);

  final columns = convergeColumns(model);
  for (final g in columns.design.groups) {
    set.add(
      'Column ${g.code}',
      ColumnDxf.fromGroup(
        group: g,
        config: columns.design.config,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  for (final line in model.beamLines) {
    final design = designBeamLineWithLoads(model, line);
    set.add(
      'Beam ${line.name}',
      BeamDxf(
        line: line,
        design: design.design,
        inputs: design.inputs,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  final footings = footingsForModel(model);
  for (final f in footings.results) {
    set.add(
      'Footing ${f.code}',
      FootingDxf(
        footing: f,
        config: footings.config,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  final walls = designWalls(projectWalls() ?? demoWalls, demoWallConfig);
  for (final w in walls) {
    set.add(
      'Wall ${w.input.id}',
      WallDxf(wall: w, projectName: name, date: stamp, isDemo: isDemo).build(),
    );
  }

  final slab = slabSettingsFromAppState();
  for (final p in model.panels) {
    final d = twoWayDesignFor(model, p, slab: slab);
    if (d == null) continue;
    set.add(
      'Slab ${p.id}',
      SlabDxf(
        design: d,
        coverMm: slab.cover ?? 20,
        panel: p.id,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  return set;
}
