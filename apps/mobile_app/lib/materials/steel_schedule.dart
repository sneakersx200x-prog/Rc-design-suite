// Steel for a building, out of the engine and into any caller's hands.
//
// The element list used to be built inside the schedule page's own file, which
// meant the building's steel existed only where that page ran: a dashboard, a
// report or a test that asked the same question got nothing, and the empty
// answer looked like a building with no reinforcement. The walk is the page's
// own - the same slab, beam, column, footing, cap, wall and combined-footing
// engines, the same merge of repeated elements - but it takes every input it
// reads as a parameter, so the page, the results board and a test all get the
// same kilogram total from the same code.
import '../app_state.dart';
import '../design/project_model.dart';
import '../dxf/dxf_set_sources.dart';
import '../loads_engine.dart';
import '../bar_schedule.dart';
import '../bar_schedules.dart';
import '../beam_loads.dart';
import '../building_model.dart';
import '../column_convergence.dart';
import '../column_engine.dart';
import '../combined_footing_engine.dart';
import '../combined_footing_project.dart';
import '../footing_engine.dart';
import '../frame3_for_model.dart';
import '../l10n.dart';
import '../pile_cap_project.dart';
import '../slab_engine.dart';
import '../slab_panel_continuity.dart';
import '../slab_two_way.dart';
import '../torsion_input.dart';
import '../wall_engine.dart';
import '../walls_store.dart';

class ScheduleSet {
  const ScheduleSet({
    this.unset = const [],
    required this.slabs,
    required this.beams,
    required this.columns,
    required this.footings,
    required this.caps,
    required this.walls,
    required this.combined,
    required this.others,
  });

  final List<ElementSchedule> slabs;
  final List<ElementSchedule> beams;
  final List<ElementSchedule> columns;
  final List<ElementSchedule> footings;
  final List<ElementSchedule> caps;
  final List<ElementSchedule> walls;
  final List<ElementSchedule> combined;
  final List<ElementSchedule> others;

  /// The project's inputs this page needs and does not have. A schedule is a
  /// sheet that reaches the site, so a page built on the engine's own 30/400 or
  /// on a cover nobody entered is refused outright rather than printed with a
  /// warning under it: the man reading it cannot tell which number was his.
  final List<String> unset;

  /// True when the page has nothing to print.
  bool get refused => unset.isNotEmpty;

  List<ElementSchedule> get all => [
    ...slabs,
    ...beams,
    ...columns,
    ...footings,
    ...caps,
    ...walls,
    ...combined,
    ...others,
  ];

  /// The elements the app designs from a sample or a default input. They are
  /// not this building's, so they are not in its list and not in its steel
  /// figure: they print under it, in their own block, with their own total and
  /// a heading that says they are not counted. A sample cap in the same list as
  /// the building's own footings is a quantity error waiting to be priced.
  List<ElementSchedule> get sample =>
      all.where((s) => s.gap == GapKind.sampleInput).toList();

  /// Everything the page counts as this building's: the element list without
  /// the sample elements.
  List<ElementSchedule> get building =>
      all.where((s) => s.gap != GapKind.sampleInput).toList();

  double get totalKg => building.fold(0.0, (a, s) => a + s.totalKg);

  /// The steel in the sample block, kg. Never added to [totalKg].
  double get sampleKg => sample.fold(0.0, (a, s) => a + s.totalKg);

  /// Elements with at least one counted row: the ones the figure is made of.
  int get countedElements =>
      building.where((e) => e.rows.any((r) => r.counted)).length;

  /// Elements the app designs but whose engine chose no bar for their steel,
  /// and elements that are an allowance rather than a member. They are the
  /// remainder of the building's list once the counted and the gapped are taken
  /// out, so the strip's figures always add up to [building]'s length.
  int get noBarCallElements => building
      .where((e) => e.gap == null && !e.rows.any((r) => r.counted))
      .length;

  /// The marks of the elements that carry no count yet, for the line under the
  /// figure that says what it is not.
  String get uncountedMarks => building
      .where((e) => !e.rows.any((r) => r.counted))
      .map((e) => e.code)
      .join(', ');

  int get uncountedRows =>
      building.fold(0, (a, s) => a + s.rows.where((r) => !r.counted).length);
  int get countedRows => building.fold(0, (a, s) => a + s.countedRows);

  /// Elements of this building whose own design carries this gap. The sample
  /// elements are counted on their own, in [sample], so the strip's figures
  /// describe the building and nothing else.
  int elementsWithGap(GapKind g) => building.where((s) => s.gap == g).length;

  /// Rows that say, in their own kind, why they carry no number.
  int rowsWithGap(GapKind g) =>
      building.fold(0, (a, s) => a + s.rows.where((r) => r.gap == g).length);
}


/// The concrete and steel grades the project holds, and nothing else.
///
/// This page cuts steel. A grade typed in the schedule's own code is a grade for
/// another building, so an element whose materials the project does not carry is
/// not printed at all: the row says which input is missing instead of a number
/// built on a default.
class ScheduleMaterials {
  const ScheduleMaterials({this.fcu, this.fy});

  final double? fcu, fy;

  bool get complete => fcu != null && fy != null;

  /// What is missing, in words, for the page that has to say why it is blank.
  String get missing => [
    if (fcu == null) 'the concrete grade (fcu)',
    if (fy == null) 'the steel grade (fy)',
  ].join(' and ');
}

ScheduleMaterials projectMaterialsForSchedule() {
  final project = AppState.instance.project;
  double? v(String module, String key) {
    final m = project?.modules[module]?[key];
    return m is num ? m.toDouble() : null;
  }

  // One key for one grade. The 'model' fallback used to sit first, which meant
  // a grade the aggregate screen had written there was what this page cut steel
  // on while every other screen read 'slab' and reported the grade as not
  // entered. Module 'slab' is the project's grade; nothing writes 'model' now.
  return ScheduleMaterials(fcu: v('slab', 'fcu'), fy: v('slab', 'fy'));
}

/// One element per family, none of them counted: the project has no materials,
/// so there is no steel to print. The page still names every family, so a reader
/// sees what is missing rather than a blank screen.
/// The schedule when the project has no design load: every element uncounted,
/// and the row names the load that is missing.


/// Everything the walk reads, handed in rather than reached for.
///
/// [fromAppState] is the one place that gathers them from the open project; a
/// caller that already holds a model and its grades can build this directly and
/// never touch the app's state at all.
class SteelScheduleInputs {
  const SteelScheduleInputs({
    required this.model,
    required this.materials,
    required this.loads,
    required this.loadsMissing,
    required this.covers,
    required this.projectMaterials,
    required this.beamTorsion,
    required this.footingsConfig,
    required this.lateralCases,
    required this.aggregateMm,
    required this.walls,
    required this.wallConfig,
  });

  /// The building. Every element below is designed from this, not from the
  /// app's default three-bay model.
  final BuildingModel model;

  /// The two grades the project holds. Without both there is no design, and
  /// [steelScheduleKgFor] answers null rather than zero.
  final ScheduleMaterials materials;

  /// The project's design load, or null when it has none.
  final LoadsResult? loads;

  /// What the loads screen still needs, in words, for the row that says why.
  final List<String> loadsMissing;

  final CoverReadiness covers;

  /// The same two grades, as the columns read them.
  final MaterialsReadiness projectMaterials;

  /// The torque a beam line carries, by line name.
  final BeamTorsionInput? Function(String lineName) beamTorsion;

  final FootingsConfig footingsConfig;
  final List<LateralCase> lateralCases;

  /// The nominal maximum aggregate the project carries, mm.
  final double? aggregateMm;

  /// The project's walls, or null when it has none.
  final List<WallInput>? walls;
  final WallConfig? wallConfig;

  /// The open project's inputs, gathered once. [model] overrides the model the
  /// caller is looking at, so a screen showing one building asks about that
  /// building and not about whatever the app last wrote.
  factory SteelScheduleInputs.fromAppState({BuildingModel? model}) {
    final a = AppState.instance;
    return SteelScheduleInputs(
      model: model ?? projectModelForScreen(),
      materials: projectMaterialsForSchedule(),
      loads: a.loadsResult,
      loadsMissing: a.loadsInputs.missing,
      covers: coverReadinessFromAppState(),
      projectMaterials: materialsFromAppState(),
      beamTorsion: (name) => readBeamTorsion(a.project, name),
      footingsConfig: footingsConfigFromAppState(),
      lateralCases: a.lateralCasesForFrame,
      aggregateMm: projectAggregateMm(),
      walls: projectWalls(),
      wallConfig: wallConfigFromAppState(),
    );
  }
}

/// The building's steel, kg, or null when the project cannot be designed.
///
/// Null is the answer when a grade or the design load is missing, and when the
/// page itself would refuse the set: a number here that the schedule page would
/// not print is the defect this file exists to end.
double? steelScheduleKgFor(SteelScheduleInputs i) {
  if (!i.materials.complete || i.loads == null) return null;
  final set = buildScheduleSet(i);
  return set.refused ? null : set.totalKg;
}

ScheduleSet _noLoadsSet(List<String> missing) {
  ElementSchedule none(String code, String kind) => ElementSchedule(
    code: code,
    kind: kind,
    gap: GapKind.noLoads,
    basis: tr('per element'),
    rows: [
      BarScheduleRow.uncounted(
        mark: '$code-1',
        role: 'all bars',
        gap: GapKind.noLoads,
        cannotCount: trf(
          'this project has no design load: {0} is not entered. The loads screen takes it, and this row fills itself from the load that results',
          [missing.isEmpty ? tr('a load') : missing.join(', ')],
        ),
      ),
    ],
  );
  return ScheduleSet(
    slabs: [none('S', 'Slab')],
    beams: [none('B', 'Beam')],
    columns: [none('C', 'Column')],
    footings: [none('F', 'Footing')],
    caps: [none('PC', 'Pile cap')],
    walls: [none('W', 'Wall')],
    combined: [none('CF', 'Combined footing')],
    others: const [],
  );
}

ScheduleSet _noMaterialsSet(ScheduleMaterials m) {
  ElementSchedule none(String code, String kind) => ElementSchedule(
    code: code,
    kind: kind,
    gap: GapKind.noMaterials,
    basis: tr('per element'),
    rows: [
      BarScheduleRow.uncounted(
        mark: '$code-1',
        role: 'all bars',
        gap: GapKind.noMaterials,
        cannotCount: trf(
          'the project is missing {0}, so no bar of this element can be designed from it and none is printed. Set the grade in the project, and this schedule fills itself from that one value',
          [sym(m.missing)],
        ),
      ),
    ],
  );

  return ScheduleSet(
    slabs: [none('S', 'Slab')],
    beams: [none('X', 'Beam')],
    columns: [none('C', 'Column')],
    footings: [none('F', 'Footing')],
    caps: [none('PC', 'Pile cap')],
    walls: [none('W', 'Wall')],
    combined: [none('CF', 'Combined footing')],
    others: const [],
  );
}


ScheduleSet buildScheduleSet(
  SteelScheduleInputs i, {
  CombinedFootingInput? fromFile,
  String? fromCells,
}) {
  // The project's own materials, before anything is designed: with no grade
  // there is no design, and this page does not print a number it cannot stand
  // behind.
  final materials = i.materials;
  if (!materials.complete) return _noMaterialsSet(materials);
  final fcu = materials.fcu!;
  final fy = materials.fy!;

  // The project's loads, not his workbook's constants: a schedule designed on
  // the reference values is a schedule for the sheet's building, not this one.
  final loads = i.loads;
  if (loads == null) {
    return _noLoadsSet(i.loadsMissing);
  }
  // The project's building, not the default one: every other screen designs the
  // model the project holds, and a schedule that counted the default three-bay
  // building for a two-panel project was counting someone else's steel.
  final model = i.model;
  final thicknessMm = model.slabThicknessM * 1000;
  // What the project has set, and what it has not. The slabs below were
  // designed on a literal 30/400 and a 20 mm cover whatever the project held.
  final covers = i.covers;
  // The grades are checked above and the page is blank without them, so what is
  // left to report is the cover, which the slabs read too.
  final unset = <String>[...covers.unset];

  final slabs = <ElementSchedule>[];
  for (final p in model.panels) {
    final lx = p.x1 - p.x0;
    final ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    // The continuity the panels beside this one give it, from the same function
    // the slab screen designs on: the literals 1 and 1 counted a panel on the
    // edge of the building as a panel in the middle of the floor.
    final c = panelContinuity(p, model.panels);
    if (short <= 0) {
      slabs.add(
        notDesignedElementSchedule(
          'slab panel',
          p.id,
          note: trf(
            'the app has no slab panel design yet for this panel, so there is nothing to '
            'count; his workbook designs slab systems on {0}, so this is a gap in the app',
            ['البلاطات Slabs'],
          ),
        ),
      );
      continue;
    }
    if (long / short >= 2) {
      // A one-way panel: the one-way engine designs it, and its steel per metre
      // becomes a bar call through the app's own slab chooser.
      final oneWay = designOneWayPanel(
        spanM: short,
        otherSpanM: long,
        wu: loads.ultimate,
        fcu: fcu,
        fy: fy,
        thickness: thicknessMm,
        cover: covers.covers.slabMm,
        barDiameter: 10,
        continuity: c.shortSide,
      );
      slabs.add(
        oneWayPanelSchedule(
          oneWay,
          shortSpan: short,
          longSpan: long,
          code: p.id,
        ),
      );
      continue;
    }
    final design = designTwoWaySolid(
      shortSpan: short,
      longSpan: long,
      wuKnm2: loads.ultimate,
      wDeadKnm2: loads.deadFloor,
      wLiveKnm2: loads.liveFloor,
      fcu: fcu,
      fy: fy,
      coverMm: covers.covers.slabMm,
      barMm: 10,
      shortContinuity: c.shortSide,
      longContinuity: c.longSide,
      thicknessOverrideMm: thicknessMm,
    );
    // A panel the engine will not design has no schedule row: a row of numbers
    // for a panel with no thickness or no effective depth is worse than no row.
    if (design == null) continue;
    slabs.add(
      slabElementSchedule(
        design,
        code: p.id,
        coverMm: covers.covers.slabMm,
        nominalMaxAggMm: i.aggregateMm,
      ),
    );
  }

  final beams = <ElementSchedule>[];
  for (final line in model.beamLines) {
    // The torque the line carries, from the project: without it the schedule
    // prints a beam with no torsion steel and looks complete.
    final tIn = i.beamTorsion(line.name);
    final lineDesign = designBeamLineWithLoads(
      model,
      line,
      fcu: fcu,
      fy: fy,
      torsionKnm: tIn?.tKNm ?? 0,
      torsionType: tIn?.type,
    );
    // No design load: the line is left out, and the page's own guard has
    // already printed the reason in place of a schedule.
    if (lineDesign == null) continue;
    beams.addAll(
      beamElementSchedules(
        model,
        line,
        lineDesign,
        torsion: torsionForLine(lineDesign: lineDesign, line: line, input: tIn),
        nominalMaxAggMm: i.aggregateMm,
      ),
    );
  }

  final columns = <ElementSchedule>[];
  for (final g in convergeColumns(
    model,
    config: ColumnsConfig(fcu: fcu, fy: fy),
  ).design.groups) {
    columns.add(
      columnElementSchedule(
        g,
        fcu: i.projectMaterials.fcu,
        fy: i.projectMaterials.fy,
        coverMm: covers.covers.columnMm,
        nominalMaxAggMm: i.aggregateMm,
      ),
    );
  }

  // The footings are the model's own: one per active column location, from
  // that column's ground group. No file, no sample set.
  final footings = <ElementSchedule>[];
  // The project's own soil, not a literal. This line carried `qAllow: 250` and
  // built a config around it, which is how the schedule got past the engine's
  // own refusal: the engine has no default bearing pressure, but a caller that
  // constructs one hands it 250 kPa, and base area is service load / q, so on a
  // 150 kPa soil report this schedule's pads came out 40 % small in area, with
  // the depth and the steel of the smaller pad. The value is the one entered on
  // the footings screen from the soil report, or there is no pad at all.
  final footingDesign = footingsForModel(
    model,
    config: i.footingsConfig,
    lateralCases: i.lateralCases,
  );
  if (footingDesign.refusal != null) {
    footings.add(
      footingsRefusedSchedule(
        footingDesign.config,
        reason: footingDesign.refusal,
      ),
    );
  } else if (footingDesign.results.isEmpty) {
    footings.add(noFootingsInModelSchedule());
  } else {
    for (final f in footingDesign.results) {
      footings.add(
        footingElementSchedule(
          footingDesign.config,
          f,
          nominalMaxAggMm: i.aggregateMm,
        ),
      );
    }
  }

  // The cap only when the engineer has set one: the starter numbers are a
  // starting point, not a project's cap, and printing them beside his real
  // columns is a plausible number that belongs to nothing. The set asks the
  // same question (dxf_set_sources.dart).
  // A cap the project has set but not given the grades for is refused, not
  // counted: its bars come from a capacity that does not exist yet.
  final capDesign = PileCapProject.shared.design();
  final caps = <ElementSchedule>[
    if (pileCapIsSet() && capDesign != null)
      pileCapElementSchedule(PileCapProject.shared.input, capDesign)
    else if (pileCapIsSet())
      noPileCapGradesSchedule(PileCapProject.shared.input)
    else
      noPileCapInProjectSchedule(),
  ];

  // His walls, or a row that says he has none: the four demo walls are what the
  // walls screen opens on, and printing them as this project's walls is the
  // defect the page was fixed for.
  final wallInputs = i.walls;
  final walls = <ElementSchedule>[
    if (wallInputs == null)
      noWallsInProjectSchedule()
    else
      for (final w in designWalls(wallInputs, i.wallConfig))
        wallElementSchedule(w),
  ];

  // A combined footing the project has set but given no soil report or grades
  // for is refused, not counted: it is a drawn element, and its size comes from
  // a pressure nobody entered.
  final combinedDesign = CombinedFootingProject.shared.design();
  final combined = <ElementSchedule>[
    if (combinedFootingIsSet() && combinedDesign != null)
      combinedFootingElementSchedule(combinedDesign)
    else if (combinedFootingIsSet())
      noCombinedFootingValuesSchedule(CombinedFootingProject.shared.input)
    else
      noCombinedFootingInProjectSchedule(),
  ];

  final others = <ElementSchedule>[
    notDesignedElementSchedule(
      'hollow-block slab',
      'HB1',
      note:
          'the app has no hollow-block slab design yet, so there is nothing to count; his '
          'workbook designs it on tab 6 «البلاطات Slabs», one of the four slab systems it '
          'branches on, so this is a gap in the app, not a feature the product never had',
    ),
    notDesignedElementSchedule(
      'waffle slab',
      'WF1',
      note:
          'the app has no waffle slab design yet, so there is nothing to count; his workbook '
          'designs it on tab 6 «البلاطات Slabs», one of the four slab systems it branches '
          'on, so this is a gap in the app, not a feature the product never had',
    ),
    // The same two grades the beams and columns above were designed on: one
    // set, one concrete. It used to take the engine's 30/400 defaults here
    // while the beams took the project's, and its note said so.
    stairScheduleForBuilding(
      floorHeightMm: model.storeyHeightM * 1000,
      fcu: fcu,
      fy: fy,
    ),
    notDesignedElementSchedule(
      'bar cut-off check',
      'CUT1',
      note:
          'nothing in the app or in his sheet checks the section where a bar stops: clause '
          '4-2-5-3 item ب, Eq[4-68], printed 4-54, requires q_u <= (2/3)(q_cu cracked + q_su) at '
          'that section, stirrups there of at least A_st = 0.40 b s / f_y, and extra '
          'stirrups at d/(8 beta) over three-quarters of the depth beyond the stop. None of '
          'it is computed, so no cut-off in this set is verified against it',
    ),
    notDesignedElementSchedule(
      'lap in axial tension',
      'AXT1',
      note:
          '4-2-5-4-1, item ه, printed 4-58, forbids lap splices entirely in a member under axial '
          'tension: those bars must be welded or mechanically coupled, staggered at least '
          '750 mm apart. It is a prohibition, not a length, so no lap in this set can '
          'satisfy it by being longer',
    ),
    notDesignedElementSchedule(
      'tank',
      'TK1',
      gap: GapKind.notInEither,
      note:
          'neither product designs a tank: his workbook has no tank design sheet at all, '
          'only an isolated calculator inside tab 23 «Engineering Formula Library» whose '
          'own header says it reads from and feeds nothing (tab 26 «Chart» displays it and '
          'tab 16 «القطاعات Sections» draws it). There is nothing to schedule in either '
          'product, and no number is invented for it',
    ),
  ];

  // Elements that are the same element repeated get one schedule, not one each.
  List<ElementSchedule> mergeRepeats(List<ElementSchedule> list) {
    final out = <ElementSchedule>[];
    final used = <int>{};
    for (var i = 0; i < list.length; i++) {
      if (used.contains(i)) continue;
      final group = <ElementSchedule>[list[i]];
      for (var j = i + 1; j < list.length; j++) {
        if (used.contains(j)) continue;
        if (sameSchedule(list[i], list[j])) {
          group.add(list[j]);
          used.add(j);
        }
      }
      out.add(mergeIdentical(group));
    }
    return out;
  }

  // Every family, not just the slabs: the same rule, applied where it holds.
  final mergedSlabs = mergeRepeats(slabs);
  final mergedBeams = mergeRepeats(beams);
  final mergedColumns = mergeRepeats(columns);
  final mergedFootings = mergeRepeats(footings);
  final mergedWalls = mergeRepeats(walls);
  final mergedCaps = mergeRepeats(caps);
  final mergedCombined = mergeRepeats(combined);

  // His waste allowance, as its own element, from the steel these rows carry.
  final steelKg = [
    ...mergedSlabs,
    ...mergedBeams,
    ...mergedColumns,
    ...mergedFootings,
    ...mergedCaps,
    ...mergedWalls,
    ...mergedCombined,
  ].fold<double>(0, (a, e) => a + e.totalKg);
  final waste = <ElementSchedule>[wasteAllowanceSchedule(steelKg)];

  return ScheduleSet(
    unset: unset,
    slabs: mergedSlabs,
    beams: mergedBeams,
    columns: mergedColumns,
    footings: mergedFootings,
    caps: mergedCaps,
    walls: mergedWalls,
    combined: mergedCombined,
    others: [...others, ...waste],
  );
}

