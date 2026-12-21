// Analysis and design until the two agree.
//
// The frame is solved on a set of column sections, the columns are designed on
// the moments that come back, and if the design changes any section the moments
// were computed from a column that does not exist. So the pass is repeated on
// the sections the design chose, and it stops when a pass changes nothing.
//
// This is the defect his workbook had: its frame was solved with every column at
// 400 by 400 while the design sized them variously, so every moment in it came
// from columns that were not there. The app must not repeat it, and it must not
// present a design from a pass that did not settle: the caller refuses to print
// one, rather than printing it with a warning.
import 'dart:math' as math;

import 'building_model.dart';
import 'column_engine.dart';
import 'line_frame.dart';

/// One analyse-design pass: the sections the frame was solved on, and the
/// sections the design then chose.
class ColumnPass {
  const ColumnPass({required this.number, required this.usedMm, required this.adoptedMm});
  final int number;
  final Map<String, int> usedMm;
  final Map<String, int> adoptedMm;

  /// Columns whose section the design moved in this pass.
  int get moved {
    var n = 0;
    for (final id in adoptedMm.keys) {
      if (usedMm[id] != adoptedMm[id]) n++;
    }
    return n;
  }

  List<String> get movedIds => [
        for (final id in adoptedMm.keys)
          if (usedMm[id] != adoptedMm[id]) id,
      ];
}

/// The result of the whole loop.
class ColumnConvergence {
  const ColumnConvergence({
    required this.passes,
    required this.design,
    required this.sectionsMm,
    required this.converged,
    required this.maxPasses,
  });

  final List<ColumnPass> passes;

  /// The design of the last pass. Its moments were computed on [sectionsMm].
  final ColumnsDesign design;

  /// The sections the design settled on, by column id.
  final Map<String, int> sectionsMm;

  final bool converged;
  final int maxPasses;

  int get passCount => passes.length;

  /// True when the moments the design was built on came from the sections it
  /// adopted. False means the design is one pass stale and must not be shown as
  /// a design.
  bool get momentsFresh => converged;

  /// The sections the last pass's frame was solved on.
  Map<String, int> get momentsFromMm => passes.isEmpty ? const {} : passes.last.usedMm;

  /// FRESH or STALE for one column: whether the moment that sized it came from
  /// the section it ended up with.
  bool isFresh(String columnId) =>
      passes.isEmpty || passes.last.usedMm[columnId] == sectionsMm[columnId];

  int get sectionCount => sectionsMm.length;

  /// How many columns ended on each side, largest first.
  Map<int, int> get sectionTally {
    final out = <int, int>{};
    for (final side in sectionsMm.values) {
      out[side] = (out[side] ?? 0) + 1;
    }
    final keys = out.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final k in keys) k: out[k]!};
  }

  /// The highest bending utilisation the column design reaches, which is the
  /// number to compare with his sheet's 0.853.
  double get maxBendingUtilisation => design.groups.isEmpty
      ? 0
      : design.groups.map((g) => g.bendingUtil).reduce((a, b) => math.max(a, b));
}

/// Run the loop: solve on the sections, design, compare, repeat until a pass
/// changes nothing or [maxPasses] is reached.
///
/// The first pass starts from the model's own uniform section, which is the
/// section the app used to design on, so the first pass reproduces the old
/// answer and the later ones show what changed.
/// The sizes the group list actually carries, counted over the groups it shows.
///
/// A strip that summarises a list must count the list's own population: this
/// screen lists storey groups, one row each, while the convergence map is keyed
/// by column. Counting columns above a list of groups prints two populations,
/// one above the other, and a man reads the summary as a description of the
/// list and finds it is not. So the tally is taken from the rows themselves.
Map<String, int> groupSizeTally(List<ColumnGroupResult> groups) {
  final out = <String, int>{};
  for (final g in groups) {
    final k = '${g.bMm.round()} × ${g.hMm.round()}';
    out[k] = (out[k] ?? 0) + 1;
  }
  return out;
}

ColumnConvergence convergeColumns(
  BuildingModel model, {
  ColumnsConfig config = const ColumnsConfig(),
  Map<String, double> overrides = const {},
  int maxPasses = 6,
}) {
  final columns = model.columns;
  // One entry per column AND storey band, not one per column: the catalogue is
  // the sections the building is actually built from, and a column that steps
  // down between bands has two of them.
  var used = <String, int>{
    for (final c in columns)
      for (var g = 1; g <= config.groupCount; g++)
        '${c.id}-G$g': (model.columnSideM * 1000).round(),
  };
  final frameCache = <String, LineFrameResult>{};
  final passes = <ColumnPass>[];
  ColumnsDesign? design;
  var converged = false;

  for (var p = 1; p <= maxPasses; p++) {
    design = modelColumnDesign(model, config, overrides, used, frameCache);
    final adopted = <String, int>{};
    for (var k = 0; k < columns.length; k++) {
      final rows = k < design.byLocation.length ? design.byLocation[k] : const [];
      final id = columns[k].id;
      for (var g = 1; g <= config.groupCount; g++) {
        final code = '$id-G$g';
        ColumnGroupResult? row;
        for (final r in rows) {
          if (r.code == code) row = r;
        }
        adopted[code] =
            row == null ? used[code]! : math.max(row.bMm, row.hMm).round();
      }
    }
    final pass = ColumnPass(number: p, usedMm: Map<String, int>.of(used), adoptedMm: adopted);
    passes.add(pass);
    if (pass.moved == 0) {
      converged = true;
      used = adopted;
      break;
    }
    used = adopted;
  }

  return ColumnConvergence(
    passes: passes,
    design: design!,
    sectionsMm: used,
    converged: converged,
    maxPasses: maxPasses,
  );
}
