import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../beams_store.dart';
import '../columns_store.dart';
import '../l10n.dart';
import '../plan_editor/plan_canvas.dart';
import '../plan_editor/plan_doc.dart';
import '../plan_editor/plan_geometry.dart';
import '../project_store.dart';
import '../walls_store.dart';
import 'tokens.dart';

/// The project's saved geometry, drawn with the plan editor's actual painter.
/// An empty project gets an honest empty state, not the starter/demo grid.
class HomeProjectPlan extends StatelessWidget {
  const HomeProjectPlan({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final (doc, hasGrid) = _readGeometry();
    if (doc.isEmpty) {
      return Center(
        child: Text(
          tr('No saved plan'),
          style: TextStyle(fontSize: 11, color: context.palette.muted),
          textAlign: TextAlign.center,
        ),
      );
    }
    final points = [
      for (final run in doc.runs) ...[run.a, run.b],
      for (final col in doc.columns) col.at,
      for (final hole in doc.openings) ...[hole.a, hole.b],
    ];
    final minX = points.map((p) => p.dx).reduce(math.min);
    final minY = points.map((p) => p.dy).reduce(math.min);
    final maxX = points.map((p) => p.dx).reduce(math.max);
    final maxY = points.map((p) => p.dy).reduce(math.max);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth, h = constraints.maxHeight;
        final spanX = math.max(1.0, maxX - minX);
        final spanY = math.max(1.0, maxY - minY);
        final scale = math.min(w * 0.84 / spanX, h * 0.78 / spanY);
        return ClipRect(
          child: CustomPaint(
            key: const ValueKey('home-project-plan-drawing'),
            size: Size(w, h),
            painter: PlanPainter(
              doc: doc,
              viewport: PlanViewport(
                pxPerM: scale,
                origin: Offset(
                  w / 2 - (minX + maxX) / 2 * scale,
                  h / 2 + (minY + maxY) / 2 * scale,
                ),
              ),
              settings: const SnapSettings(),
              tool: PlanTool.select,
              palette: context.palette,
              wallThicknessM: 0.20,
              columnSizeM: 0.50,
              showGrid: !hasGrid,
              thumbnail: true,
            ),
          ),
        );
      },
    );
  }

  (PlanDoc, bool) _readGeometry() {
    var doc = PlanDoc.empty;
    final state = AppState.instance;
    final model = state.model;
    final hasGrid = ['xSpans', 'ySpans'].every((axis) {
      final spans = project.numbers('model', axis, const []);
      return spans.isNotEmpty && spans.every((s) => s.isFinite && s > 0);
    });
    if (hasGrid) {
      final xs = model.xLines, ys = model.yLines;
      for (final y in ys) {
        doc = doc.addBeam(
          Offset(xs.first, y),
          Offset(xs.last, y),
          widthM: model.beamWidthM,
        );
      }
      for (final x in xs) {
        doc = doc.addBeam(
          Offset(x, ys.first),
          Offset(x, ys.last),
          widthM: model.beamWidthM,
        );
      }
      for (final c in model.columns) {
        doc = doc.addColumn(Offset(c.xM, c.yM), sizeM: model.columnSideM);
      }
    } else {
      for (final c in projectColumns() ?? const <ColumnInput>[]) {
        doc = doc.addColumn(Offset(c.x, c.y), sizeM: model.columnSideM);
      }
    }
    for (final wall in projectWalls() ?? const []) {
      if (!wall.placed) continue;
      doc = doc.addWall(
        Offset(wall.x0!, wall.y0!),
        Offset(wall.x1!, wall.y1!),
        thicknessM: (wall.t ?? 200) / 1000,
      );
    }
    for (final beam in projectBeams() ?? const <BeamInput>[]) {
      doc = doc.addBeam(
        Offset(beam.x0, beam.y0),
        Offset(beam.x1, beam.y1),
        widthM: model.beamWidthM,
      );
    }
    for (final opening in state.openings) {
      doc = doc.addOpening(
        Offset(opening.x0, opening.y0),
        Offset(opening.x1, opening.y1),
      );
    }
    return (doc, hasGrid);
  }
}
