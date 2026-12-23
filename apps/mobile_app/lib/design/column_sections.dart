// The section each column is drawn at, read from the design that was run.
//
// The engine numbers a storey group g and covers storeys (g-1)*floorsPerGroup+1
// to min(g*floorsPerGroup, floors), counted from the ground. The drawing reads
// the same arithmetic rather than guessing an order, so a column that steps down
// with height is drawn at the section it was designed to on each storey, and a
// section typed on a column card is drawn where it belongs.

import 'dart:math' as math;

import '../building_model.dart';
import '../column_engine.dart';

/// The designed section of every column, by '<column id>#<storey>' in mm.
///
/// A storey no group covers is left out, so the drawing falls back to the
/// section the engineer entered instead of inventing one for it.
Map<String, (double, double)> columnSectionsMm(
  BuildingModel model,
  ColumnsDesign design,
) {
  final out = <String, (double, double)>{};
  final perGroup = design.config.floorsPerGroup;
  for (final node in model.columns) {
    final rows = design.groups.where((g) => g.code.startsWith('${node.id}-'));
    for (final r in rows) {
      final from = (r.group - 1) * perGroup + 1;
      final to = math.min(r.group * perGroup, model.floors);
      for (var storey = from; storey <= to; storey++) {
        out['${node.id}#$storey'] = (r.bMm, r.hMm);
      }
    }
  }
  return out;
}

/// How many columns have a storey the design does not cover, so a screen can
/// say how many are drawn on the section the engineer entered.
int columnsWithoutDesignedSection(
  BuildingModel model,
  ColumnsDesign design,
) {
  final sections = columnSectionsMm(model, design);
  var n = 0;
  for (final node in model.columns) {
    for (var storey = 1; storey <= model.floors; storey++) {
      if (!sections.containsKey('${node.id}#$storey')) {
        n++;
        break;
      }
    }
  }
  return n;
}
