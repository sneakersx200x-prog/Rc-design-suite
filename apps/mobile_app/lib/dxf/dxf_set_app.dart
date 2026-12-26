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
import '../combined_footing_engine.dart';
import '../combined_footing_project.dart';
import '../pile_cap_engine.dart';
import '../pile_cap_project.dart';
import '../stairs_project.dart';
import '../wall_engine.dart';
import '../walls_store.dart';
import '../bar_schedules.dart';
import 'beam_dxf.dart';
import 'combined_footing_dxf.dart';
import 'dxf_set_sources.dart';
import 'column_dxf.dart';
import 'dxf_set.dart';
import 'dxf_document.dart';
import 'shop_set.dart';
import 'stair_sheet.dart';
import 'shop_sheets.dart';
import 'footing_dxf.dart';
import 'pile_cap_dxf.dart';
import 'slab_dxf.dart';
import 'stair_dxf.dart';
import 'wall_dxf.dart';

/// The set for the open project, in millimetres, as one drawing.
DxfSet appDxfSet({DateTime? date}) {
  final model = AppState.instance.model;
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  final isDemo = AppState.instance.project == null;
  final stamp = date ?? DateTime.now();

  final set = DxfSet(projectName: name, columns: 0);

  final columns = convergeColumns(
    model,
    overrides: AppState.instance.columnOverrides,
    config: columnsConfigFromAppState(),
  );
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
    // No design load in the project: the line is not drawn, because a section
    // drawn on a number nobody gave is a drawing of another building.
    if (design == null) continue;
    // The call the drawing writes is the call the bar schedule prints. A
    // schedule with no counted row - no aggregate in the project, so the row
    // names the input - has no marks, and the line is not drawn rather than
    // drawn with a call nobody produced.
    final schedules = beamElementSchedules(
      model,
      line,
      design,
      nominalMaxAggMm: projectAggregateMm(),
    );
    if (schedules.isEmpty || schedules.first.countedRows == 0) continue;
    final calls = drawnBeamCalls(schedules.first);
    set.add(
      'Beam ${line.name}',
      BeamDxf(
        line: line,
        design: design.design,
        inputs: design.inputs,
        calls: calls,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  final footings = footingsForModel(
    covers: coverInputsFromAppState(),
    model,
    config: footingsConfigFromAppState(),
  );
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

  final walls = designWalls(
    projectWalls() ?? const <WallInput>[],
    wallConfigFromAppState(),
  );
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
    // No cover entered, no slab drawn. This read `slab.cover ?? 20`, and 20 mm
    // is the number no table asked for: the panel would be drawn to a cover
    // the cover card does not hold, on a sheet that looks finished. The cover
    // is the card's - module 'cover', key 'slab' - and a project that has not
    // set one gets no slab on the set, the same way a beam with no design load
    // is left out rather than drawn on a number nobody gave.
    // The demo building is the app's own and says so on every sheet, so its
    // slabs keep the app's cover; a project that has not entered one gets no
    // slab drawing, not a drawing at 20.
    final slabCover = slab.cover ?? (isDemo ? DemoMaterials.coverMm : null);
    if (slabCover == null) continue;
    set.add(
      'Slab ${p.id}',
      SlabDxf(
        design: d,
        coverMm: slabCover,
        panel: p.id,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  // The three the engineer designs on their own screens. Each is drawn only
  // when he has set it: the untouched starter is not his building.
  final capDesign = PileCapDesign.tryFrom(PileCapProject.shared.designInput);
  // A cap with no grades has no plan to draw, and drawing one anyway would put
  // a pad on a shop drawing for a cap nobody designed.
  if (pileCapIsSet() && capDesign != null) {
    set.add(
      'Pile cap',
      PileCapDxf(
        design: capDesign,
        name: 'PC1',
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  final combined = CombinedFootingProject.shared.input;
  final combinedDesign = CombinedFootingDesign.tryFrom(combined);
  if (combinedDesign != null) {
    set.add(
      'Combined footing',
      CombinedFootingDxf(
        design: combinedDesign,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  } else if (CombinedFootingProject.shared.edited) {
    // Set and not buildable: the member stays in the set and says what it is
    // waiting for. Dropping it silently is a man who thinks he sent it.
    set.add(
      'Combined footing',
      combinedFootingRefusalSheet(
        missing: combined.missing,
        projectName: name,
        date: stamp,
      ),
    );
  }

  if (stairIsSet()) {
    final project = StairsProject.shared;
    set.add(
      'Stair ST1',
      StairDxf(
        input: project.input,
        design: project.design,
        projectName: name,
        date: stamp,
        isDemo: isDemo,
      ).build(),
    );
  }

  return set;
}

/// The building's shop drawing set, from the open project: the sheets that
/// exist today, assembled in their order, with the cover built from that same
/// list. [stairSheet] is the stair module's own A3 sheet: when it is passed it
/// becomes S-09, and until then the set says nothing about a stair.
/// The sheets of the set, in the order the set reads them, from the open
/// project. The page lists these and exports one of them; [appShopSet] stacks
/// the same list into one file. One builder, so a sheet that is listed is a
/// sheet that is in the file.
List<({String number, String title, DxfDocument sheet})> appShopSheets({
  DxfDocument? stairSheet,
  DateTime? date,
}) {
  final model = AppState.instance.model;
  final name = AppState.instance.projectName ?? 'Default model (demo)';
  final isDemo = AppState.instance.project == null;
  final stamp = date ?? DateTime.now();
  final footings = footingsForModel(
    covers: coverInputsFromAppState(),
    model,
    config: footingsConfigFromAppState(),
  );
  final covers = coverInputsFromAppState();
  final coverNote = covers.durabilityCoverMm > 0
      ? '${covers.durabilityCoverMm.toStringAsFixed(0)} mm'
      : 'not set in the project';
  // The fallback line for a sheet whose level the survey has not given. It
  // used to print the founding depth as a level ("-1.800 m (founding depth)"),
  // which reads on paper as a level and is a depth: the one number this set
  // must not invent. A missing datum says so instead.
  final levelNote =
      'level not entered: no survey datum in the project'
      '${footings.config.foundingDepth == null ? '' : ' (founding depth '
                '${footings.config.foundingDepth!.toStringAsFixed(2)} m is a '
                'depth, not a level)'}';
  final concreteNote = footings.config.fcu == null
      ? 'fcu not entered in the project'
      : 'fcu ${footings.config.fcu!.toStringAsFixed(0)} N/mm2';

  // The stair is the project's own: when it has been designed, S-09 is the
  // stair module's four views on this set's own sheet; until then the set says
  // nothing about a stair rather than drawing a default one.
  final stair =
      stairSheet ??
      (stairIsSet()
          ? stairSheetDxf(
              detail: StairsProject.shared.detail,
              model: model,
              projectName: name,
              // The stair of storey N rises from the floor below it to the
              // floor of that storey, so its base is the top of storey N-1.
              // The plate used to say "typical floor" and carry no level at
              // all; now it carries the floor it starts from, with the mark.
              // "typical floor", not a level: the stair sheet holds its own
              // rise (totalRisers x riser) against this note and prints a
              // warning when the two do not meet, so the note is a storey
              // height, not a datum. Handing it an absolute level printed
              // "DOES NOT REACH LEVEL 19334 mm - 16333 mm SHORT" on a stair
              // that arrives. Carrying a level here needs the sheet's check and
              // its datum separated first; until then the plate says it does
              // not know the level rather than printing a false alarm.
              levelNote: 'typical floor',
              cover: StairsProject.shared.cover,
              date: stamp,
              isDemo: isDemo,
            )
          : null);

  return builtShopSheets(
    model: model,
    columns: convergeColumns(
      model,
      overrides: AppState.instance.columnOverrides,
      config: columnsConfigFromAppState(),
    ).design,
    footings: footings,
    projectName: name,
    levelNote: levelNote,
    coverNote: coverNote,
    concreteNote: concreteNote,
    covers: covers,
    levels: AppState.instance.levels,
    storey: AppState.instance.storey.value,
    stairSheet: stair,
    slabSettings: slabSettingsFromAppState(),
    walls: designWalls(
      projectWalls() ?? const <WallInput>[],
      wallConfigFromAppState(),
    ),
    date: stamp,
    isDemo: isDemo,
  );
}

/// The whole set as one drawing: the sheets stacked in their order, each in its
/// own frame. The cover is built from the list that was built, so the index and
/// the sheets cannot disagree.
DxfDocument appShopSet({DxfDocument? stairSheet, DateTime? date}) => shopSet(
  appShopSheets(stairSheet: stairSheet, date: date),
  projectName: AppState.instance.projectName ?? 'Default model (demo)',
);

/// The sheet a set carries for a combined footing that is set and cannot be
/// designed: the same rule the screen follows, on paper.
DxfDocument combinedFootingRefusalSheet({
  required List<String> missing,
  required String projectName,
  required DateTime date,
}) {
  final doc = DxfDocument(title: 'Combined footing');
  doc.text(projectName, x: 0, y: 40, heightMm: 5, layer: DxfLayers.text);
  doc.text(
    'COMBINED FOOTING - NOT DRAWN',
    x: 0,
    y: 24,
    heightMm: 7,
    layer: DxfLayers.text,
  );
  doc.text(
    'The design is waiting for:',
    x: 0,
    y: 12,
    heightMm: 4,
    layer: DxfLayers.text,
  );
  var y = 4.0;
  for (final m in missing) {
    doc.text('- $m', x: 5, y: y, heightMm: 4, layer: DxfLayers.text);
    y -= 7;
  }
  doc.text(
    'A footing sized on a value nobody entered is a footing for another '
    'building, so none is drawn.',
    x: 0,
    y: y - 8,
    heightMm: 3.5,
    layer: DxfLayers.text,
  );
  return doc;
}
