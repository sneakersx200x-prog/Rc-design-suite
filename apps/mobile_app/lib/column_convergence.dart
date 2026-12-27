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

import 'app_state.dart';
import 'building_model.dart';
import 'column_engine.dart';
import 'line_frame.dart';

/// One analyse-design pass: the sections the frame was solved on, and the
/// sections the design then chose.
class ColumnPass {
  const ColumnPass({
    required this.number,
    required this.usedMm,
    required this.adoptedMm,
  });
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
    this.cycles = const {},
    this.heldMm = const {},
    this.refused = const [],
    this.atCeiling = const [],
    this.refusal,
  });

  final List<ColumnPass> passes;

  /// Columns the design refused: no frame for their line, so no joint moment,
  /// so nothing to design on. Named, because a refusal nobody can read is a
  /// null with a comment on it.
  final List<String> refused;

  /// Columns that only fit at the largest section the engine will build. A
  /// section at the cap is a section that failed, not one that settled.
  final List<String> atCeiling;

  /// The whole refusal in one sentence, or null when the loop settled on a
  /// design.
  ///
  /// [refused] and [atCeiling] name the columns; this says what is missing, in
  /// the words the engineer can act on: the live load, the cover card, the
  /// f_cu and f_y. A column screen needs the input named, not the line it sits
  /// on: a man with no cover card is owed "there is no cover card", and a
  /// frame's own refusal is owed its line.
  final String? refusal;

  /// The design of the last pass. Its moments were computed on [sectionsMm].
  final ColumnsDesign design;

  /// The sections the design settled on, by column id.
  final Map<String, int> sectionsMm;

  final bool converged;
  final int maxPasses;

  /// Columns the design alternates between two sizes, and the two sizes.
  ///
  /// The loop is a fixed point of "solve the frame on the sections, size the
  /// columns on the moments that come back", and that fixed point does not
  /// always exist on a 50 mm grid: at 350 mm the frame gives this column a
  /// moment that asks for 400, and at 400 mm the moment is small enough that it
  /// asks for 350. Neither size is wrong and neither is a pass that did not
  /// settle; the pair is the answer, and the section held is the larger of the
  /// two, which carries its own demand. The key is the column code, the value
  /// the two sizes it alternates between.
  final Map<String, (int, int)> cycles;

  /// The section held for a column that cycles: the larger of its two sizes.
  /// Empty for every column that settled normally.
  final Map<String, int> heldMm;

  /// True when the section held for [code] is the larger of a two size cycle
  /// rather than the size the design asked for.
  bool isHeldByCycle(String code) => heldMm.containsKey(code);

  int get passCount => passes.length;

  /// True when the moments the design was built on came from the sections it
  /// adopted. False means the design is one pass stale and must not be shown as
  /// a design.
  bool get momentsFresh => converged;

  /// The sections the last pass's frame was solved on.
  Map<String, int> get momentsFromMm =>
      passes.isEmpty ? const {} : passes.last.usedMm;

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
      : design.groups
            .map((g) => g.bendingUtil)
            .reduce((a, b) => math.max(a, b));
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

/// What a column design reads and the project has not got, named in the order
/// the design meets it: the loads, the cover card, the materials.
///
/// A column sized on a placeholder cover or on the engine's 30/400 is a column
/// for another building, and one sized with no analysis at all is worse: it
/// comes back at the section the loop started on. Empty only when every input
/// the design reads is there.
List<String> columnDesignMissing(BuildingModel model) {
  final out = <String>[];
  final conflict = model.designLoadConflict;
  if (conflict != null) {
    out.add('the design load and the loads disagree: $conflict');
  } else if (!model.loads.complete) {
    final missing = model.loads.missing;
    out.add(
      'the loads are incomplete: ${missing.join(' and ')} '
      '${missing.length == 1 ? 'is' : 'are'} not entered',
    );
  }
  final covers = coverReadinessFromAppState().unset;
  if (covers.isNotEmpty) {
    out.add('the cover card has no ${covers.join(', ')}');
  }
  final materials = materialsFromAppState().unset;
  if (materials.isNotEmpty) {
    out.add('the project has no ${materials.join(', ')}');
  }
  return out;
}

ColumnConvergence convergeColumns(
  BuildingModel model, {
  ColumnsConfig config = const ColumnsConfig(),
  Map<String, double> overrides = const {},
  int maxPasses = 6,
}) {
  // The storey count and the two storey heights are the building's. They are
  // read from the model here, not from the config, because a config default of
  // five storeys at 3.5 and 3.0 designed a seven-storey model as five and no
  // card said so. The config's own values for these three are ignored on
  // purpose: a caller cannot state a building the model does not have.
  final heights = model.storeyHeights;
  final cfg = config.withBuilding(
    nFloors: model.floors,
    hGroundM: heights != null && heights.isNotEmpty
        ? heights.first
        : model.storeyHeightM,
    hTypicalM: heights != null && heights.isNotEmpty
        ? heights.last
        : model.storeyHeightM,
  );
  final columns = model.columns;

  /// A refusal: the loop has no design to report, and it says why in one
  /// sentence. Nothing is published beside it - no section, no tally - because
  /// a size printed beside a refusal is read as a design.
  ColumnConvergence refused(
    String why,
    List<String> codes, {
    List<ColumnPass> passes = const [],
    ColumnsDesign? designed,
  }) {
    // No design is run here. A refusal that solved the model to build its
    // answer would throw on the very inputs it is refusing over, and a screen
    // needs a sentence, not a stack trace.
    return ColumnConvergence(
      refused: codes,
      passes: passes,
      design: designed ?? ColumnsDesign(cfg, const [], overrides: overrides),
      sectionsMm: const {},
      converged: false,
      maxPasses: maxPasses,
      refusal: why,
    );
  }

  // No grade, no design. As ∝ 1/fy and the section's capacity with sqrt(fcu),
  // so a column designed on a grade the project has not entered is a column for
  // another building. This is refused here rather than in the engines because
  // every one of them would otherwise carry the same check, and the screen used
  // to pass the app's own 30/400 when the project had none.
  if (cfg.missing.isNotEmpty) {
    return refused(
      'no column design: the project has not entered '
      '${cfg.missing.join(' and ')}. The grades are the project\'s, so the '
      'design waits for them rather than using a number of its own.',
      [for (final c in columns) c.id],
    );
  }

  // A storey count that is not the model's is one sentence, not nine columns
  // refusing one at a time. The engine refuses before designing anything and
  // says which two counts disagree; the loop passes that sentence through so
  // the screen can print it.
  if (cfg.nFloors != model.floors) {
    return refused(
      'no column design: the design asks for ${cfg.nFloors} storeys and the '
      'model has ${model.floors}. The groups would be cut over storeys the '
      'analysis never solved.',
      [for (final c in columns) c.id],
    );
  }

  // No load, no design. This is the one input the loop cannot work around:
  // everything it sizes comes from the load, and a column designed on a load
  // nobody entered is a column for another building. The cover card and the
  // materials are named in the refusal below when they are what the design
  // refused on; they are not refused here, because the app's cover card
  // carries the project's own placeholders and every other screen designs on
  // them, and this loop must not be the one place that disagrees.
  final noLoad = model.designLoadMissing;
  if (noLoad != null) {
    return refused(
      'no column design: $noLoad. A column sized on a number nobody entered is '
      'a column for another building, so the design is refused.',
      [for (final c in columns) c.id],
    );
  }

  // One entry per column AND storey band, not one per column: the catalogue is
  // the sections the building is actually built from, and a column that steps
  // down between bands has two of them.
  var used = <String, int>{
    for (final c in columns)
      for (var g = 1; g <= cfg.groupCount; g++)
        '${c.id}-G$g': (model.columnSideM * 1000).round(),
  };
  final frameCache = <String, LineFrameResult>{};
  final passes = <ColumnPass>[];
  ColumnsDesign? design;
  var converged = false;

  // The state the loop has already visited, so a repeat is recognised as a
  // cycle rather than mistaken for slow progress.
  final visited = <String, int>{};
  String signature(Map<String, int> m) {
    final keys = m.keys.toList()..sort();
    return [for (final k in keys) '$k=${m[k]}'].join(',');
  }

  /// The sections the design chose, and the columns it chose none for.
  ///
  /// A column with no row must not inherit the size it was created with. That
  /// size is the loop's own starting guess - the model's uniform section, which
  /// every column starts on - and handing it back as the design's answer is how
  /// a pass that designed nothing reported every column at 500 mm. The column
  /// is named in [undesigned] instead and the loop refuses. Do not "simplify"
  /// this back into `from[code]`: it is the whole fix.
  Map<String, int> adopt(Map<String, int> from, List<String> undesigned) {
    final adopted = <String, int>{};
    final d = design!;
    for (var k = 0; k < columns.length; k++) {
      final rows = k < d.byLocation.length ? d.byLocation[k] : const [];
      final id = columns[k].id;
      for (var g = 1; g <= cfg.groupCount; g++) {
        final code = '$id-G$g';
        ColumnGroupResult? row;
        for (final r in rows) {
          if (r.code == code) row = r;
        }
        if (row == null) {
          undesigned.add(code);
          continue;
        }
        adopted[code] = math.max(row.bMm, row.hMm).round();
      }
    }
    return adopted;
  }

  String whyUndesigned(List<String> codes) {
    final named = codes.toSet().toList()..sort();
    final shown = named.take(6).join(', ');
    final more = named.length > 6 ? ' and ${named.length - 6} more' : '';
    final absent = columnDesignMissing(model);
    return 'no column design: nothing was computed for $shown$more'
        '${absent.isEmpty ? '' : ' (${absent.join('; ')})'}. A column the '
        'design has no row for does not inherit the section it was '
        'created with: that is the loop\'s own starting guess, not a '
        'design, so the design is refused.';
  }

  final cycles = <String, (int, int)>{};
  final held = <String, int>{};

  // Columns the design produced no row for, over the whole run.
  final undesigned = <String>[];

  for (var p = 1; p <= maxPasses; p++) {
    design = modelColumnDesign(
      model,
      cfg,
      overrides,
      used,
      frameCache,
      const {},
      null,
      AppState.instance.lateralCasesForFrame,
    );
    final adopted = adopt(used, undesigned);
    // A column the frame did not reach, or one the design has no row for, means
    // this pass is not a pass over the whole building: refuse now, naming it,
    // rather than report a section for a column nothing was computed for.
    if (design.unanalysed.isNotEmpty || undesigned.isNotEmpty) {
      return refused(
        whyUndesigned([...design.unanalysed, ...undesigned]),
        [...design.unanalysed, ...undesigned],
        passes: passes,
        designed: design,
      );
    }
    final pass = ColumnPass(
      number: p,
      usedMm: Map<String, int>.of(used),
      adoptedMm: adopted,
    );
    passes.add(pass);
    if (pass.moved == 0) {
      converged = true;
      used = adopted;
      break;
    }
    final sig = signature(adopted);
    if (visited.containsKey(sig)) {
      // A state the loop has been in before: it is going round, not getting
      // there. Each column that differs between the two states alternates
      // between two sizes; the section held is the larger, and one more pass on
      // those sections proves the moments it is designed on are its own.
      for (final code in adopted.keys) {
        final a = used[code]!, b = adopted[code]!;
        if (a != b) {
          cycles[code] = (math.min(a, b), math.max(a, b));
          held[code] = math.max(a, b);
        }
      }
      final holdAt = <String, int>{...adopted, ...held};
      design = modelColumnDesign(
        model,
        cfg,
        overrides,
        holdAt,
        frameCache,
        held,
        null,
        AppState.instance.lateralCasesForFrame,
      );
      passes.add(
        ColumnPass(
          number: p + 1,
          usedMm: Map<String, int>.of(holdAt),
          adoptedMm: holdAt,
        ),
      );
      used = holdAt;
      converged = true;
      break;
    }
    visited[sig] = p;
    used = adopted;
  }

  // A design that did not happen is not a design that settled. The loop stops
  // when a pass changes no section, and it read that as convergence. But a
  // column the design refused keeps the section it was started on, and a
  // column that only fits at the cap keeps the cap's: neither changes, so
  // neither moved the loop, and both were published as a settled design. That
  // is how a tree where nothing was designed reported every column at its
  // starting 500 mm in one pass.
  final refusedColumns = <String>[...design!.unanalysed, ...undesigned];
  // Largest first, so the sentence names the columns that missed the cap by the
  // most rather than the first six in alphabetical order.
  final ceilingPairs = <(String, int)>[
    for (final e in used.entries)
      if (e.value >= cfg.maxDimMm) (e.key, e.value),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final atCeiling = <String>[for (final p in ceilingPairs) p.$1];
  // A section that does not carry its own demand is a section that failed,
  // whatever the loop settled on.
  final notCarrying = <String>[
    for (final g in design.groups)
      if (!g.publishedCarriesDemand) g.code,
  ];
  String? refusal;
  if (refusedColumns.isNotEmpty) {
    refusal = whyUndesigned(refusedColumns);
  } else if (atCeiling.isNotEmpty) {
    final shown = ceilingPairs
        .take(6)
        .map((p) => '${p.$1} (${p.$2} mm)')
        .join(', ');
    final more = atCeiling.length > 6
        ? ' and ${atCeiling.length - 6} more'
        : '';
    refusal =
        'no column design: $shown$more '
        '${atCeiling.length == 1 ? 'sits' : 'sit'} at the largest section the '
        'design allows (${cfg.maxDimMm.round()} mm). A section that only '
        'fits at the cap is a section that failed, not one that settled, so the '
        'design is refused and no section is published for it.';
  } else if (notCarrying.isNotEmpty) {
    final shown = notCarrying.take(6).join(', ');
    final more = notCarrying.length > 6
        ? ' and ${notCarrying.length - 6} more'
        : '';
    refusal =
        'no column design: $shown$more '
        '${notCarrying.length == 1 ? 'does' : 'do'} not carry '
        '${notCarrying.length == 1 ? 'its' : 'their'} own demand at the size '
        'the loop rested on. The section is not published as a design.';
  }
  if (refusal != null) converged = false;

  // A refusal publishes nothing. A section printed beside a refusal is read as
  // a design, and a card that says refused while the drawing carries a column
  // size is the same lie as a convergence with no row behind it. The sizes the
  // loop reached stay on the passes, where they are history and not an answer.
  if (refusal != null) {
    return ColumnConvergence(
      refused: refusedColumns,
      atCeiling: atCeiling,
      refusal: refusal,
      passes: passes,
      design: design,
      sectionsMm: const {},
      converged: false,
      maxPasses: maxPasses,
      cycles: cycles,
      heldMm: held,
    );
  }

  return ColumnConvergence(
    refused: refusedColumns,
    atCeiling: atCeiling,
    refusal: refusal,
    passes: passes,
    design: design,
    sectionsMm: used,
    converged: converged,
    maxPasses: maxPasses,
    cycles: cycles,
    heldMm: held,
  );
}
