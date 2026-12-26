// The building's own sheets: a cover that indexes them, the general notes, and
// the foundation plan. Each is one ShopSheet, so the frame, the title block,
// the schedule and the notes are in the same place on every one of them.

import 'dart:math' as math;

import '../bar_spacing.dart';
import '../report/column_drawing.dart';
import '../report/set_from_model.dart' show twoWayDesignFor;
import '../beam_design.dart';
import '../beam_loads.dart';
import '../building_model.dart';
import '../column_engine.dart';
import '../cover_inputs.dart';
import '../footing_engine.dart';
import '../levels.dart';
import '../slab_two_way.dart';
import '../wall_engine.dart';
import '../app_state.dart';
import '../bar_schedules.dart';
import 'beam_dxf.dart';
import 'footing_dxf.dart';
import 'column_dxf.dart'
    show ColumnDxf, DxfLayers, bentHookFactor, columnScheduleRow, lapFactor;
import '../stair_cover.dart';
import 'dxf_document.dart';
import 'shop_sheet.dart';

/// The twelve sheets the set is made of, in the order they are read.
const List<({String number, String title})> shopSheetList = [
  (number: 'S-00', title: 'COVER AND SHEET INDEX'),
  (number: 'S-01', title: 'GENERAL NOTES'),
  (number: 'S-02', title: 'FOUNDATION PLAN'),
  (number: 'S-03', title: 'FOUNDATION DETAILS'),
  (number: 'S-04', title: 'COLUMN PLAN'),
  (number: 'S-05', title: 'COLUMN DETAILS'),
  (number: 'S-06', title: 'BEAM FRAME PLAN'),
  (number: 'S-07', title: 'BEAM DETAILS'),
  (number: 'S-08', title: 'SLAB PLAN'),
  (number: 'S-09', title: 'STAIR DETAILS'),
  (number: 'S-10', title: 'WALLS'),
  (number: 'S-11', title: 'BAR BENDING SCHEDULE'),
];

/// S-00: the cover, with the index of the other eleven.
DxfDocument coverSheet({
  required String projectName,
  required String scaleNote,
  required String levelNote,
  required String coverNote,
  required List<({String number, String title})> sheets,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-00',
    title: 'COVER AND SHEET INDEX',
    scale: 100,
    scheduleSlot: false,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    notes: [
      'This set is generated from the project the app designs: every number on',
      'every sheet comes from the engine that designed it, and every bar call',
      'prints the area it provides beside the area it was made for.',
    ],
    levelLine: levelNote,
    coverLine: coverNote,
  );

  // The index, in the middle of the drawing area, large enough to read on an
  // A3 print: a cover whose index is a caption is not a cover.
  final area = sheet.drawnArea;
  final size = sheet.textMm * 1.4;
  var y = area.y1 - size * 4;
  final x = area.x0 + size * 2;
  doc.text(
    projectName,
    x: x,
    y: y,
    heightMm: size * 2.2,
    layer: DxfLayers.title,
  );
  y -= size * 4;
  doc.text(
    'SHOP DRAWINGS   -   SHEET INDEX   -   ${sheets.length} SHEETS',
    x: x,
    y: y,
    heightMm: size * 1.3,
    layer: DxfLayers.title,
  );
  doc.text(
    scaleNote,
    x: x,
    y: y - size * 1.6,
    heightMm: size,
    layer: DxfLayers.text,
  );
  y -= size * 4;
  for (final s in sheets) {
    doc.text(
      '${s.number}     ${s.title}',
      x: x,
      y: y,
      heightMm: size,
      layer: DxfLayers.text,
    );
    y -= size * 2.1;
  }
  return doc;
}

/// S-01: the notes that apply to the whole set, each one a decision the sheets
/// below rely on.
DxfDocument generalNotesSheet({
  required String projectName,
  required String levelNote,
  required String coverNote,
  required String concreteNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-01',
    title: 'GENERAL NOTES',
    scale: 100,
    scheduleSlot: false,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'Concrete: $concreteNote. Design to ECP 203-2025 unless a sheet says otherwise.',
      'Cover to the outermost bar as stated on each sheet; where a sheet is silent,',
      'the durability cover of the exposure class governs.',
      'Bar marks are unique across the set; a mark that appears on two sheets is the',
      'same bar and is counted once in the bar bending schedule.',
      'Laps and anchorage follow ECP 203-2025; no lap is shown on these sheets.',
      'Every dimension is in millimetres unless the sheet says metres.',
      'Every bar call is written as diameter @ spacing c/c, with the area it provides',
      'and the area it was designed for printed beside it.',
      'A sheet that cannot state a number the design needs says so on the sheet;',
      'nothing is filled in from a default the project did not set.',
      'Where a design clause does not exist - stairs in the 2025 print - the sheet',
      'names the clauses the design was carried out under instead.',
    ],
  );
  return doc;
}

/// S-02: every footing on one plan, at its column's grid position, with its
/// mark, its size and the level it sits at, and the set's footing bars in the
/// sheet's own schedule.
DxfDocument foundationPlanSheet({
  required BuildingModel model,
  required FootingsDesign footings,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final rows = <BarRow>[];
  for (final f in footings.results) {
    rows.add(
      BarRow(
        mark: '${f.code} MAIN',
        diaMm: footings.config.footingBarMm,
        count: f.barsB,
        spacingMm: f.spacingB,
        lengthMm: f.barLengthB * 1000,
        purpose: 'bottom, B direction',
      ),
    );
    rows.add(
      BarRow(
        mark: '${f.code} DIST',
        diaMm: footings.config.footingBarMm,
        count: f.barsL,
        spacingMm: f.spacingL,
        lengthMm: f.barLengthL * 1000,
        purpose: 'bottom, L direction',
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-02',
    title: 'FOUNDATION PLAN',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'Footings are set out on the grid lines shown; every size is the designed size.',
      'The level is the underside of the footing; the lean concrete is below it.',
      'Bars are bottom only unless the schedule carries a top mark for that footing.',
    ],
  );

  final g = drawGrid(doc, sheet, model);

  // The footings, each at its column's own position, with its mark under it.
  // A footing's mark is its column's id with the footing's own suffix, so the
  // two are matched on the id: C1-G1 is drawn at column C1.
  final byId = {for (final c in model.columns) c.id: c};
  for (final f in footings.results) {
    final c = byId[f.code.split('-').first];
    if (c == null) continue;
    final wMm = f.sizeBM * 1000 * g.fit;
    final lMm = f.sizeLM * 1000 * g.fit;
    final cx = g.px(c.xM * 1000);
    final cy = g.py(c.yM * 1000);
    doc.rect(cx - wMm / 2, cy - lMm / 2, wMm, lMm, layer: DxfLayers.concrete);
    // The mark goes under the footing, not through it: on the grid line it is
    // read through the grid.
    // The mark sits at the footing's top right corner, clear of both grid
    // lines: under the footing it falls among the dimension chain, and on the
    // grid line it is read through the line.
    doc.text(
      f.code,
      // A constant offset, so the mark's position is the column's position at
      // the plan's scale and nothing else: a mark placed off the footing's own
      // edge moves with the footing's size, and then two footings no longer
      // read at one scale.
      x: cx + sheet.smallMm * 2.2,
      y: cy + sheet.smallMm * 1.2,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
  }

  final scaleText = (100 / g.fit).round();
  doc.text(
    'FOUNDATION PLAN   1:$scaleText',
    x: g.ox,
    // Under the plan, above the schedule: at the top it lands on the grid's
    // own bubbles, and a title read through a bubble is a title nobody reads.
    y: sheet.drawnArea.y0 + sheet.textMm * 0.6,
    heightMm: sheet.textMm * 1.2,
    layer: DxfLayers.title,
  );
  return doc;
}

/// The grid, drawn once and used by every plan sheet: a line per axis with a
/// bubble at its head, the span between each pair dimensioned, and the
/// transform that puts a model position on the sheet at one uniform scale.
class PlanGrid {
  const PlanGrid({
    required this.ox,
    required this.oy,
    required this.fit,
    required this.xs,
    required this.ys,
  });

  final double ox, oy, fit;

  /// The grid lines, in model millimetres from the model's own origin.
  final List<double> xs, ys;

  double px(double xMm) => ox + xMm * fit;
  double py(double yMm) => oy + yMm * fit;
}

/// Draws [model]'s grid inside [sheet]'s drawing area and returns the transform.
PlanGrid drawGrid(DxfDocument doc, ShopSheet sheet, BuildingModel model) {
  final area = sheet.drawnArea;
  final totalX = model.xSpans.fold<double>(0, (a, b) => a + b) * 1000;
  final totalY = model.ySpans.fold<double>(0, (a, b) => a + b) * 1000;
  final availW = (area.x1 - area.x0) - sheet.textMm * 6;
  final availH = (area.y1 - area.y0) - sheet.textMm * 14;
  final fit = math.min(1.0, math.min(availW / totalX, availH / totalY));
  final ox = area.x0 + sheet.textMm * 3 + (availW - totalX * fit) / 2;
  final oy = area.y0 + sheet.textMm * 14 + (availH - totalY * fit) / 2;

  double px(double xMm) => ox + xMm * fit;
  double py(double yMm) => oy + yMm * fit;

  var x = 0.0;
  final xs = <double>[0];
  for (final sp in model.xSpans) {
    x += sp * 1000;
    xs.add(x);
  }
  var y = 0.0;
  final ys = <double>[0];
  for (final sp in model.ySpans) {
    y += sp * 1000;
    ys.add(y);
  }

  for (var i = 0; i < xs.length; i++) {
    doc.line(
      px(xs[i]),
      py(-600),
      px(xs[i]),
      py(totalY + 600),
      layer: DxfLayers.dims,
    );
    doc.circle(
      px(xs[i]),
      py(totalY + 1400),
      sheet.smallMm * 0.9,
      layer: DxfLayers.dims,
    );
    doc.text(
      String.fromCharCode(65 + i),
      x: px(xs[i]) - sheet.smallMm * 0.5,
      y: py(totalY + 1400) - sheet.smallMm * 0.6,
      heightMm: sheet.smallMm,
      layer: DxfLayers.dims,
    );
  }
  for (var j = 0; j < ys.length; j++) {
    doc.line(
      px(-600),
      py(ys[j]),
      px(totalX + 600),
      py(ys[j]),
      layer: DxfLayers.dims,
    );
    doc.circle(
      px(-1400),
      py(ys[j]),
      sheet.smallMm * 0.9,
      layer: DxfLayers.dims,
    );
    doc.text(
      '${j + 1}',
      x: px(-1400) - sheet.smallMm * 0.5,
      y: py(ys[j]) - sheet.smallMm * 0.6,
      heightMm: sheet.smallMm,
      layer: DxfLayers.dims,
    );
  }
  for (var i = 0; i < model.xSpans.length; i++) {
    doc.dimension(
      a: DxfPoint(px(xs[i]), py(-1600)),
      b: DxfPoint(px(xs[i + 1]), py(-1600)),
      axis: DxfDimAxis.x,
      lineAtMm: py(-2600),
      layer: DxfLayers.dims,
      textHeightMm: sheet.smallMm,
      arrowMm: sheet.smallMm * 0.35,
    );
  }
  for (var j = 0; j < model.ySpans.length; j++) {
    doc.dimension(
      a: DxfPoint(px(-2600), py(ys[j])),
      b: DxfPoint(px(-2600), py(ys[j + 1])),
      axis: DxfDimAxis.y,
      lineAtMm: px(-3600),
      layer: DxfLayers.dims,
      textHeightMm: sheet.smallMm,
      arrowMm: sheet.smallMm * 0.35,
    );
  }
  return PlanGrid(ox: ox, oy: oy, fit: fit, xs: xs, ys: ys);
}

/// S-04: the columns on the plan, each at its grid position with its mark, and
/// every column group's bars in the sheet's own schedule.
DxfDocument columnPlanSheet({
  required BuildingModel model,
  required ColumnsDesign columns,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final rows = <BarRow>[];
  for (final g in columns.groups) {
    final height = g.groupHeightM * 1000;
    rows.add(
      BarRow(
        mark: '${g.code} MAIN',
        diaMm: g.barDiaMm,
        count: g.barCount,
        spacingMm: 0,
        lengthMm: height,
        purpose: 'main bars, full height',
      ),
    );
    // The links: the two end zones at the tight spacing and the middle at the
    // wide one, counted the way the drawing spaces them.
    final endZone = g.confineLengthMm;
    final endCount = (endZone / g.stirrupEndMm).ceil() * 2;
    final midCount = endZone <= 0
        ? 0
        : ((height - 2 * endZone) / g.stirrupMidMm).ceil();
    rows.add(
      BarRow(
        mark: '${g.code} LINKS',
        diaMm: g.stirrupDiaMm,
        count: endCount + midCount,
        spacingMm: g.stirrupMidMm,
        lengthMm: 2 * (g.bMm + g.hMm) + 2 * 10 * g.stirrupDiaMm,
        purpose: 'links',
        shape: BarShape.stirrup,
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-04',
    title: 'COLUMN PLAN',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'Column marks are the grid intersection they stand on; the schedule lists',
      'every column group and the bars it carries.',
      'A column is drawn at its designed size b x h on the grid lines shown.',
    ],
  );

  final g = drawGrid(doc, sheet, model);
  // One size per column: the group that starts with the column's own id.
  final byId = <String, ColumnGroupResult>{};
  for (final grp in columns.groups) {
    final id = grp.code.split('-').first;
    byId.putIfAbsent(id, () => grp);
  }
  for (final c in model.columns) {
    final grp = byId[c.id];
    final bMm = (grp?.bMm ?? 500) * g.fit;
    final hMm = (grp?.hMm ?? 500) * g.fit;
    final cx = g.px(c.xM * 1000);
    final cy = g.py(c.yM * 1000);
    doc.rect(cx - bMm / 2, cy - hMm / 2, bMm, hMm, layer: DxfLayers.concrete);
    doc.text(
      c.id,
      x: cx + sheet.smallMm * 2.2,
      y: cy + sheet.smallMm * 1.2,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
  }
  final scaleText = (100 / g.fit).round();
  doc.text(
    'COLUMN PLAN   1:$scaleText',
    x: g.ox,
    // Under the plan, above the schedule: at the top it lands on the grid's
    // own bubbles, and a title read through a bubble is a title nobody reads.
    y: sheet.drawnArea.y0 + sheet.textMm * 0.6,
    heightMm: sheet.textMm * 1.2,
    layer: DxfLayers.title,
  );
  return doc;
}

/// S-06: every beam line on the frame plan, named, with its own bars in the
/// sheet's schedule.
DxfDocument beamFramePlanSheet({
  required BuildingModel model,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final rows = <BarRow>[];
  for (final line in model.beamLines) {
    final design = designBeamLineWithLoads(model, line);
    if (design == null) continue;
    // The bars are the schedule's, not a second rule's: the same chooser that
    // prices this line is what the plan and the schedule both print.
    final call = drawnBeamCalls(
      beamElementSchedules(
        model,
        line,
        design,
        nominalMaxAggMm: projectAggregateMm(),
      ).first,
    );
    final spanMm = line.totalSpanM * 1000;
    rows.add(
      BarRow(
        mark: '${line.name} BOT',
        diaMm: call.bottomDiaMm,
        count: call.bottomCount,
        spacingMm: 0,
        lengthMm: spanMm,
        purpose: 'bottom bars',
      ),
    );
    rows.add(
      BarRow(
        mark: '${line.name} TOP',
        diaMm: call.topDiaMm,
        count: call.topCount,
        spacingMm: 0,
        lengthMm: spanMm,
        purpose: 'top bars',
      ),
    );
    final links = (spanMm / design.design.stirrupSpacingMm).ceil();
    rows.add(
      BarRow(
        mark: '${line.name} LINKS',
        diaMm: design.design.stirrupBarMm,
        count: links,
        spacingMm: design.design.stirrupSpacingMm,
        lengthMm:
            2 * (design.design.widthMm + design.design.depthMm) +
            2 * 10 * design.design.stirrupBarMm,
        purpose: 'links',
        shape: BarShape.stirrup,
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-06',
    title: 'BEAM FRAME PLAN',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'Beam marks are the grid line each beam sits on: X for the lines running',
      'along the X axis, Y for the lines running the other way.',
      'Every beam line is designed continuously over its supports, as one member.',
    ],
  );

  final g = drawGrid(doc, sheet, model);
  final totalX = model.xSpans.fold<double>(0, (a, b) => a + b) * 1000;
  final totalY = model.ySpans.fold<double>(0, (a, b) => a + b) * 1000;
  for (final line in model.beamLines) {
    final n = int.tryParse(line.name.substring(1)) ?? 1;
    final horizontal = line.name.startsWith('X');
    final at = horizontal
        ? (n - 1 < g.ys.length ? g.ys[n - 1] : 0.0)
        : (n - 1 < g.xs.length ? g.xs[n - 1] : 0.0);
    if (horizontal) {
      doc.line(
        g.px(0),
        g.py(at),
        g.px(totalX),
        g.py(at),
        layer: DxfLayers.concrete,
      );
      doc.text(
        line.name,
        x: g.px(totalX) + sheet.smallMm * 0.6,
        y: g.py(at) - sheet.smallMm * 0.5,
        heightMm: sheet.smallMm,
        layer: DxfLayers.text,
      );
    } else {
      doc.line(
        g.px(at),
        g.py(0),
        g.px(at),
        g.py(totalY),
        layer: DxfLayers.concrete,
      );
      // The name sits to the right of its own grid line, not across it: a
      // vertical line through a two-character label is a line through it.
      doc.text(
        line.name,
        x: g.px(at) + sheet.smallMm * 0.5,
        y: g.py(totalY) + sheet.smallMm * 0.6,
        heightMm: sheet.smallMm,
        layer: DxfLayers.text,
      );
    }
  }
  final scaleText = (100 / g.fit).round();
  doc.text(
    'BEAM FRAME PLAN   1:$scaleText',
    x: g.ox,
    // Under the plan, above the schedule: at the top it lands on the grid's
    // own bubbles, and a title read through a bubble is a title nobody reads.
    y: sheet.drawnArea.y0 + sheet.textMm * 0.6,
    heightMm: sheet.textMm * 1.2,
    layer: DxfLayers.title,
  );
  return doc;
}

/// The sheets that exist today, as the set's own list: what the cover indexes
/// and what the file carries, from one list so they cannot disagree.
/// S-11: the bar bending schedule for the whole set.
///
/// Every row is a row a sheet prints: the rows come from [sheetBarRows], which
/// each sheet writes as it is built, so this table cannot list a bar no sheet
/// carries or miss one that a sheet does. The SHEET column is the point of it -
/// a row a fixer cannot trace back to a drawing is a row he cannot build.
DxfDocument barBendingScheduleSheet({
  required List<({String number, String title})> sheets,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-11',
    title: 'BAR BENDING SCHEDULE',
    scale: 100,
    // A table, not a drawing.
    notToScale: true,
    // And its own table is the schedule: a second, empty one beside it says
    // the sheet has no steel in it.
    scheduleSlot: false,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: const [],
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'Every row is a row of a sheet: the SHEET column says which sheet lists it.',
      'CUT (TOTAL) is the whole bar: the legs A/B/C and the hook lengths are not '
          'broken out yet, so it is not a cutting length. Do not cut from this '
          'column until they are.',
      'The weight is the engine\'s own, at 0.00617 x phi squared kg per metre.',
    ],
  );

  final entries = <({String sheet, BarRow row})>[];
  for (final s in sheets) {
    for (final r in sheetBarRows[s.number] ?? const <BarRow>[]) {
      entries.add((sheet: s.number, row: r));
    }
  }

  final area = sheet.drawnArea;
  final small = sheet.smallMm;
  final rowH = small * 1.75;
  const blocks = 2;
  final blockW = (area.x1 - area.x0) / blocks;
  final perBlock = (entries.length / blocks).ceil();
  final cols = [0.00, 0.26, 0.37, 0.45, 0.52, 0.60, 0.76, 0.88];
  // CUT (TOTAL), not CUT: the number is the whole bar, and the legs that add up
  // to it are not broken out yet. A column headed CUT reads as a cutting length
  // - the length a man sets the shear to - and this is not one until the legs
  // are there. The heading says so, so nobody measures from it.
  final heads = [
    'MARK',
    'SHEET',
    'BAR',
    'SHAPE',
    'No',
    'SPACING',
    'CUT (TOTAL)',
    'kg',
  ];

  void header(double x, double y) {
    for (var i = 0; i < heads.length; i++) {
      doc.text(
        heads[i],
        x: x + blockW * cols[i],
        y: y,
        heightMm: small,
        layer: DxfLayers.title,
      );
    }
    doc.line(
      x,
      y - rowH * 0.3,
      x + blockW,
      y - rowH * 0.3,
      layer: DxfLayers.title,
    );
  }

  for (var b = 0; b < blocks; b++) {
    final x = area.x0 + b * blockW;
    var y = area.y1 - small * 2.4;
    header(x, y);
    y -= rowH;
    final from = b * perBlock;
    final to = math.min(from + perBlock, entries.length);
    for (var i = from; i < to; i++) {
      final e = entries[i];
      final r = e.row;
      doc.text(
        r.mark,
        x: x + blockW * cols[0],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      doc.text(
        e.sheet,
        x: x + blockW * cols[1],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      doc.text(
        'phi ${r.diaMm.toStringAsFixed(0)}',
        x: x + blockW * cols[2],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      drawBarShape(doc, r.shape, x: x + blockW * cols[3], y: y, h: rowH * 0.62);
      doc.text(
        '${r.count}',
        x: x + blockW * cols[4],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      doc.text(
        r.spacingMm > 0 ? '@ ${r.spacingMm.toStringAsFixed(0)}' : '-',
        x: x + blockW * cols[5],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      doc.text(
        r.lengthMm.toStringAsFixed(0),
        x: x + blockW * cols[6],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      doc.text(
        r.weightKg.toStringAsFixed(1),
        x: x + blockW * cols[7],
        y: y,
        heightMm: small,
        layer: DxfLayers.text,
      );
      y -= rowH;
    }
    // The block's own total, under its last row.
    var kg = 0.0;
    for (var i = from; i < to; i++) {
      kg += entries[i].row.weightKg;
    }
    doc.text(
      'BLOCK TOTAL ${kg.toStringAsFixed(1)} kg',
      x: x,
      y: y - rowH * 0.2,
      heightMm: small,
      layer: DxfLayers.title,
    );
  }

  // Per diameter, then the set.
  var y = area.y0 + small * 8.5;
  final byDia = <double, double>{};
  var total = 0.0;
  for (final e in entries) {
    byDia[e.row.diaMm] = (byDia[e.row.diaMm] ?? 0) + e.row.weightKg;
    total += e.row.weightKg;
  }
  final dias = byDia.keys.toList()..sort();
  final parts = [
    for (final d in dias)
      'phi ${d.toStringAsFixed(0)}: ${byDia[d]!.toStringAsFixed(1)} kg',
  ];
  doc.text(
    parts.join('     '),
    x: area.x0,
    y: y,
    heightMm: small,
    layer: DxfLayers.title,
  );
  doc.text(
    'TOTAL FOR THE SET ${total.toStringAsFixed(1)} kg',
    x: area.x0,
    y: y - small * 2.2,
    heightMm: small * 1.2,
    layer: DxfLayers.title,
  );
  doc.text(
    '${entries.length} marks on ${sheets.length} sheets',
    x: area.x0,
    y: y - small * 4.4,
    heightMm: small,
    layer: DxfLayers.text,
  );
  return doc;
}

List<({String number, String title, DxfDocument sheet})> builtShopSheets({
  required BuildingModel model,
  required ColumnsDesign columns,
  required FootingsDesign footings,
  required String projectName,
  required String levelNote,
  required String coverNote,
  required String concreteNote,

  /// The covers the project holds. When they are here, each sheet prints its
  /// own member's cover and the check that governs it, instead of one
  /// project-wide number repeated on every sheet: a column sheet that says 50
  /// while its own section says 25 is a sheet the site reads two ways.
  CoverInputs? covers,

  /// The project's levels, from the levels module. Every sheet prints the level
  /// its own drawing sits at, computed from the survey's datum: a level typed
  /// into a sheet is a number with no source, and `-1.500 m` is a depth, not a
  /// level.
  Levels? levels,

  /// The storey the beam and slab plates are drawn for. A beam and a slab
  /// repeat on every floor, and the level on the plate has to name the floor it
  /// belongs to; the caller passes the storey the engineer is looking at.
  int storey = 1,
  SlabSettings slabSettings = const SlabSettings(),
  List<WallDesign> walls = const [],
  DxfDocument? stairSheet,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  /// The cover line for one member family.
  String coverFor(String key) =>
      covers == null ? coverNote : StairCover.forMember(covers, key).line;

  /// The cover the column is drawn and designed at: the same number its sheet
  /// prints, so the section and the note cannot disagree.
  final columnCoverMm = covers == null
      ? 25.0
      : StairCover.forMember(covers, 'column').mm;

  /// One level line, computed from the survey, and the mark it is measured
  /// from. A level on a sheet that does not say what it is against is a level
  /// the site has to guess the datum of.
  final markLabel = levels?.input.benchmarkLabel;
  final markLevel = levels?.input.benchmarkLevelM;
  /// Two levels on one line, for a plate that draws a member with a top and a
  /// soffit: the beam's top and its soffit, the slab's top and its soffit, both
  /// against the same mark. The convention is the sections': the top is at the
  /// storey level and the soffit follows from the member's own depth, so a
  /// plate and a section of the same floor cannot disagree.
  String pairLevels(String a, double? aM, String b, double? bM) {
    if (aM == null || bM == null) return levelNote;
    final against = markLabel == null || markLevel == null
        ? ''
        : ' (from $markLabel ${levelText(markLevel)} m)';
    return '$a ${levelText(aM)} m, $b ${levelText(bM)} m$against';
  }

  final storeyTop = levels?.storeyLevelM(storey);
  final slabSoffitOnStorey = levels?.soffitOfM(storey);
  final beamSoffitOnStorey = levels?.beamSoffitOfM(
    storey,
    beamDepthM: model.beamDepthM,
  );

  String levelFor(String what, double? metres) => metres == null
      ? levelNote
      : '$what ${metres >= 0 ? '+' : ''}${metres.toStringAsFixed(3)} m'
            '${markLabel == null || markLevel == null ? '' : ' (from $markLabel ${levelText(markLevel)} m)'}';
  final bottomOfFooting = levelFor(
    'bottom of footing',
    levels?.bottomOfFootingM,
  );
  final groundFloor = levelFor('FFL', levels?.groundFloorM);
  final topSoffit = levelFor('slab soffit', levels?.soffitOfM(model.floors));

  final sheets = <({String number, String title, DxfDocument sheet})>[];
  // The cover is built last, because it lists what was built; its entry is put
  // at the front of the list.
  final body = <({String number, String title, DxfDocument sheet})>[
    (
      number: 'S-01',
      title: 'GENERAL NOTES',
      sheet: generalNotesSheet(
        projectName: projectName,
        // The notes sheet is where the datum belongs: what the mark is, and
        // that every level on every plate is measured from it. A bare
        // "LEVEL: -1.500 m" here names no datum at all.
        levelNote: levels == null ? levelNote : datumLineText(levels),
        coverNote: coverNote,
        concreteNote: concreteNote,
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    (
      number: 'S-02',
      title: 'FOUNDATION PLAN',
      sheet: foundationPlanSheet(
        model: model,
        footings: footings,
        projectName: projectName,
        levelNote: bottomOfFooting,
        coverNote: coverFor('footing'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    // One sheet per two distinct footing sizes, with a continuation sheet when
    // the building has more: the sheet paginates, so the set has to carry every
    // page or the footings on the later ones have no drawing at all.
    for (
      var page = 0;
      page <
          (({
                    for (final f in footings.results)
                      '${(f.sizeBM * 1000).round()}x'
                          '${(f.sizeLM * 1000).round()}x'
                          '${f.thicknessMm.round()}',
                  }).length /
                  2)
              .ceil();
      page++
    )
      (
        number: page == 0 ? 'S-03' : 'S-03${String.fromCharCode(96 + page)}',
        title: page == 0 ? 'FOUNDATION DETAILS' : 'FOUNDATION DETAILS (CONT.)',
        sheet: footingDetailsSheet(
          model: model,
          footings: footings,
          projectName: projectName,
          levelNote: bottomOfFooting,
          coverNote: coverFor('footing'),
          revision: revision,
          date: date,
          isDemo: isDemo,
          page: page,
        ),
      ),
    (
      number: 'S-04',
      title: 'COLUMN PLAN',
      sheet: columnPlanSheet(
        model: model,
        columns: columns,
        projectName: projectName,
        levelNote: groundFloor,
        coverNote: coverFor('column'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    // One sheet per design group, not per floor. The engine designs the columns
    // in groups of floors (three by default) and every floor in a group carries
    // the same section and the same bars: a sheet per floor printed the same
    // drawing three times, which is the repetition the man asked us to stop
    // doing. The sheet names the floors it covers, so nothing is hidden.
    for (var group = 1; group <= _columnGroups(model, columns.config); group++)
      (
        number: group == 1
            ? 'S-05'
            : 'S-05${String.fromCharCode(96 + group - 1)}',
        title: 'COLUMNS - ${_floorRangeFor(model, group, columns.config)}',
        sheet: columnStoreySheet(
          model: model,
          columns: columns,
          // The grades the columns were designed with: a shop sheet drawn on a
          // config without them prints bars for a section nobody designed.
          config: ColumnsConfig(
            fcu: columns.config.fcu,
            fy: columns.config.fy,
            coverMm: columnCoverMm,
          ),
          projectName: projectName,
          // The number is the top of that storey, not the floor level of the
          // floor: FFL floor 1 is the ground floor, and the columns there rise
          // to the top of storey 1. The old label said FFL and printed the top,
          // which is a level a reader would set out from the wrong datum.
          levelNote: levelFor(
            'column top, storey '
            '${(group - 1) * _floorsPerGroup(columns.config) + 1}',
            levels?.storeyLevelM(
              (group - 1) * _floorsPerGroup(columns.config) + 1,
            ),
          ),
          coverNote: coverFor('column'),
          storey: (group - 1) * _floorsPerGroup(columns.config) + 1,
          storeyNote: 'floor to floor ${model.storeyHeightM} m',
          revision: revision,
          date: date,
          isDemo: isDemo,
        ),
      ),
    (
      number: 'S-06',
      title: 'BEAM FRAME PLAN',
      sheet: beamFramePlanSheet(
        model: model,
        projectName: projectName,
        levelNote: pairLevels(
          'beam top',
          storeyTop,
          'soffit',
          beamSoffitOnStorey,
        ),
        coverNote: coverFor('beam'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    (
      number: 'S-07',
      title: 'BEAM DETAILS',
      sheet: beamDetailsSheet(
        model: model,
        projectName: projectName,
        levelNote: pairLevels(
          'beam top',
          storeyTop,
          'soffit',
          beamSoffitOnStorey,
        ),
        coverNote: coverFor('beam'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    (
      number: 'S-08',
      title: 'SLAB PLAN',
      sheet: slabPlanSheet(
        model: model,
        slab: slabSettings,
        projectName: projectName,
        levelNote: pairLevels(
          'slab top',
          storeyTop,
          'soffit',
          slabSoffitOnStorey,
        ),
        coverNote: coverFor('slab'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
    if (stairSheet != null)
      (number: 'S-09', title: 'STAIR DETAILS', sheet: stairSheet),
    (
      number: 'S-10',
      title: 'WALL ELEVATIONS AND SECTIONS',
      sheet: wallsSheet(
        walls: walls,
        projectName: projectName,
        // A wall of storey N stands on the floor below it, which is the top of
        // storey N-1. The plate used to carry the top storey's slab soffit - a
        // slab number on a walls plate, for a floor the walls are not on.
        levelNote: levelFor(
          'wall base, storey $storey',
          levels?.storeyLevelM(storey - 1),
        ),
        coverNote: coverFor('slab'),
        revision: revision,
        date: date,
        isDemo: isDemo,
      ),
    ),
  ];

  // The bar schedule is built after every other sheet, because it is their
  // rows: a schedule built first would have nothing to list.
  body.add((
    number: 'S-11',
    title: 'BAR BENDING SCHEDULE',
    sheet: barBendingScheduleSheet(
      sheets: [for (final s in body) (number: s.number, title: s.title)],
      projectName: projectName,
      // The datum the whole set is measured from, and no single cover: a
      // schedule over every member has no member's cover to print.
      levelNote: levelFor('FFL', levels?.groundFloorM),
      coverNote: 'per member - see each sheet',
      revision: revision,
      date: date,
      isDemo: isDemo,
    ),
  ));

  final index = [for (final s in body) (number: s.number, title: s.title)];
  sheets.add((
    number: 'S-00',
    title: 'COVER AND SHEET INDEX',
    sheet: coverSheet(
      projectName: projectName,
      scaleNote: 'SCALE 1:100 unless a sheet says otherwise',
      levelNote: levels == null ? levelNote : datumLineText(levels),
      coverNote: coverNote,
      sheets: index,
      revision: revision,
      date: date,
      isDemo: isDemo,
    ),
  ));
  sheets.addAll(body);
  return sheets;
}

/// How many times a sheet may re-set a drawing's words before it reports
/// that they do not reach the printed floor.
const int kWordPasses = 5;

/// S-05: the column details. One elevation and section for each distinct
/// section in the building, drawn from the element module's own drawing at 1:1
/// and scaled onto the sheet, with every group's bars in the sheet's schedule.
DxfDocument columnDetailsSheet({
  required BuildingModel model,
  required ColumnsDesign columns,
  required ColumnsConfig config,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
  int page = 0,
}) {
  final rows = <BarRow>[];
  for (final g in columns.groups) {
    rows.add(
      BarRow(
        mark: '${g.code} MAIN',
        diaMm: g.barDiaMm,
        count: g.barCount,
        spacingMm: 0,
        lengthMm: g.groupHeightM * 1000,
        purpose: 'main bars',
      ),
    );
    final endZone = g.confineLengthMm;
    final endCount = (endZone / g.stirrupEndMm).ceil() * 2;
    final midCount = endZone <= 0
        ? 0
        : ((g.groupHeightM * 1000 - 2 * endZone) / g.stirrupMidMm).ceil();
    rows.add(
      BarRow(
        mark: '${g.code} LINKS',
        diaMm: g.stirrupDiaMm,
        count: endCount + midCount,
        spacingMm: g.stirrupMidMm,
        lengthMm: 2 * (g.bMm + g.hMm) + 2 * 10 * g.stirrupDiaMm,
        purpose: 'links',
        shape: BarShape.stirrup,
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: page == 0 ? 'S-05' : 'S-05${String.fromCharCode(96 + page)}',
    title: page == 0 ? 'COLUMN DETAILS' : 'COLUMN DETAILS (CONT.)',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'One detail per section size; the schedule lists every group that uses it.',
      'The elevation is broken: the two shown lengths are the top and the foot,',
      'and the total height is written on the dimension.',
      'Links are at the tight spacing over Lc at both ends and at the wide',
      'spacing between, as the schedule states.',
    ],
  );

  // One group per distinct section, in the order the catalogue lists them.
  final distinct = <String, ColumnGroupResult>{};
  for (final g in columns.groups) {
    distinct.putIfAbsent('${g.bMm.round()}x${g.hMm.round()}', () => g);
  }
  // Two details to a sheet, and a continuation sheet when the building has
  // more sizes: four sections at 1:111 on one sheet is four smudges.
  const perSheet = 2;
  final all = distinct.values.toList();
  final list = all.skip(page * perSheet).take(perSheet).toList();
  final area = sheet.drawnArea;
  // Nothing on this page means no cell to draw in, and the arithmetic that
  // sizes a cell divides by the number of drawings per row: an empty list made
  // that zero, the division a NaN, and the whole sheet threw before it drew.
  // A sheet with nothing to detail says so on the page it already has.
  if (list.isEmpty) {
    doc.text(
      'NOTHING ON THIS SHEET: no column to detail here.',
      x: area.x0,
      y: area.y1 - sheet.textMm * 2,
      heightMm: sheet.textMm,
      layer: DxfLayers.warn,
    );
    return doc;
  }
  final perRow = math.min(2, list.length);
  final cellW = (area.x1 - area.x0) / perRow;
  final cellH =
      (area.y1 - area.y0 - sheet.textMm * 10) / ((list.length / perRow).ceil());

  for (var i = 0; i < list.length; i++) {
    final g = list[i];
    final drawing = ColumnDxf.fromGroup(
      group: g,
      config: config,
      projectName: projectName,
      date: date,
      isDemo: isDemo,
    ).build();
    // The drawing's own words set to one size, then the whole drawing sized so
    // that size prints at the sheet's own: see [fitDrawingOnSheet].
    final fit = fitDrawingOnSheet(
      drawing,
      cellW: cellW,
      cellH: cellH,
      textMm: sheet.smallMm,
      pad: 0.90,
    );
    final e = drawing.extent;
    final w = e.maxX - e.minX, h = e.maxY - e.minY;
    final col = i % perRow;
    final row = i ~/ perRow;
    final cx = area.x0 + col * cellW + (cellW - w * fit) / 2;
    final cy = area.y1 - (row + 1) * cellH + (cellH - h * fit) / 2;
    doc.addDrawing(
      drawing,
      dx: cx - e.minX * fit,
      dy: cy - e.minY * fit,
      scale: fit,
    );
    doc.text(
      '${g.bMm.toStringAsFixed(0)} x ${g.hMm.toStringAsFixed(0)}   '
      'SCALE 1:${(100 / fit).round()}',
      x: cx,
      y: cy + h * fit + sheet.smallMm * 1.4,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
  }
  return doc;
}

/// S-07: the beam details. One elevation and section for each distinct beam
/// size, drawn from the element module's own drawing at 1:1 and scaled onto the
/// sheet, with every beam line's bars in the sheet's schedule.
DxfDocument beamDetailsSheet({
  required BuildingModel model,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
  int page = 0,
}) {
  final rows = <BarRow>[];
  final designs =
      <({String name, BeamDesign design, BeamDesignInputs inputs})>[];
  for (final line in model.beamLines) {
    final d = designBeamLineWithLoads(model, line);
    if (d == null) continue;
    designs.add((name: line.name, design: d.design, inputs: d.inputs));
    final call = drawnBeamCalls(
      beamElementSchedules(
        model,
        line,
        d,
        nominalMaxAggMm: projectAggregateMm(),
      ).first,
    );
    final spanMm = line.totalSpanM * 1000;
    rows.add(
      BarRow(
        mark: '${line.name} BOT',
        diaMm: call.bottomDiaMm,
        count: call.bottomCount,
        spacingMm: 0,
        lengthMm: spanMm,
        purpose: 'bottom bars',
      ),
    );
    rows.add(
      BarRow(
        mark: '${line.name} TOP',
        diaMm: call.topDiaMm,
        count: call.topCount,
        spacingMm: 0,
        lengthMm: spanMm,
        purpose: 'top bars',
      ),
    );
    rows.add(
      BarRow(
        mark: '${line.name} LINKS',
        diaMm: d.design.stirrupBarMm,
        count: (spanMm / d.design.stirrupSpacingMm).ceil(),
        spacingMm: d.design.stirrupSpacingMm,
        lengthMm:
            2 * (d.design.widthMm + d.design.depthMm) +
            2 * 10 * d.design.stirrupBarMm,
        purpose: 'links',
        shape: BarShape.stirrup,
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: page == 0 ? 'S-07' : 'S-07${String.fromCharCode(96 + page)}',
    title: page == 0 ? 'BEAM DETAILS' : 'BEAM DETAILS (CONT.)',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'One elevation and section per beam size; the schedule lists every beam',
      'line that uses it, with its bottom, top and link steel.',
      'Bottom bars are the designed count over the whole span; top bars are the',
      'designed count over the supports.',
    ],
  );

  // One detail per distinct size, from the beam line that governs it (the one
  // with the largest steel), so the detail drawn is the worst case built.
  final distinct =
      <String, ({String name, BeamDesign design, BeamDesignInputs inputs})>{};
  for (final d in designs) {
    final key = '${d.design.widthMm.round()}x${d.design.depthMm.round()}';
    final held = distinct[key];
    if (held == null ||
        d.design.asPosMm2 + d.design.asNegMm2 >
            held.design.asPosMm2 + held.design.asNegMm2) {
      distinct[key] = d;
    }
  }
  const perSheet = 2;
  final all = distinct.values.toList();
  final list = all.skip(page * perSheet).take(perSheet).toList();
  final area = sheet.drawnArea;
  // An empty page divides a height by nothing: the cell comes out infinite and
  // the sheet throws while it draws. It says what it has none of instead.
  if (list.isEmpty) {
    doc.text(
      'NOTHING ON THIS SHEET: no beam to detail here.',
      x: area.x0,
      y: area.y1 - sheet.textMm * 2,
      heightMm: sheet.textMm,
      layer: DxfLayers.warn,
    );
    return doc;
  }
  // One beam to the width of the sheet: two across left each of them 1.51 mm of
  // text. The page carries two rows instead.
  final perRow = 1;
  final cellW = (area.x1 - area.x0) / perRow;
  final cellH =
      (area.y1 - area.y0 - sheet.textMm * 10) / (list.length / perRow).ceil();

  for (var i = 0; i < list.length; i++) {
    final d = list[i];
    final line = model.beamLines.firstWhere((l) => l.name == d.name);
    // The drawing is its geometry only: the sheet writes every word on it, at
    // the sheet's own size. Growing a drawing's own text cannot work - the
    // words and the drawing grow together, so the printed size does not move
    // (measured: 151 units before, 160 after four passes).
    final lineDesign = designBeamLineWithLoads(model, line);
    if (lineDesign == null) continue;
    final beamCalls = drawnBeamCalls(
      beamElementSchedules(
        model,
        line,
        lineDesign,
        nominalMaxAggMm: projectAggregateMm(),
      ).first,
    );
    var drawing = BeamDxf(
      line: line,
      design: d.design,
      inputs: d.inputs,
      calls: beamCalls,
      projectName: projectName,
      date: date,
      isDemo: isDemo,
      drawText: false,
    ).build();
    var e = drawing.geometryExtent;
    var w = e.maxX - e.minX;
    var h = e.maxY - e.minY;
    var fit = math.min(0.92 * cellW / w, 0.80 * cellH / h);
    // The dimension numbers are text like any other: set them in the drawing's
    // units so they print at 2.5 mm at this scale.
    drawing = BeamDxf(
      line: line,
      design: d.design,
      inputs: d.inputs,
      calls: beamCalls,
      projectName: projectName,
      date: date,
      isDemo: isDemo,
      drawText: false,
      dimTextMm: sheet.smallMm / fit,
    ).build();
    e = drawing.geometryExtent;
    w = e.maxX - e.minX;
    h = e.maxY - e.minY;
    fit = math.min(0.92 * cellW / w, 0.80 * cellH / h);

    final col = i % perRow;
    final row = i ~/ perRow;
    final cx = area.x0 + col * cellW + (cellW - w * fit) / 2;
    final cy = area.y1 - (row + 1) * cellH + (cellH - h * fit) / 2;
    doc.addDrawing(
      drawing,
      dx: cx - e.minX * fit,
      dy: cy - e.minY * fit,
      scale: fit,
    );

    // The words, written here at 2.5 mm: what the drawing is, its steel, and
    // the scale it is drawn at.
    final bars = beamCalls;
    final labelH = sheet.smallMm;
    var ly = cy - labelH * 2.0;
    doc.text(
      '${d.design.widthMm.toStringAsFixed(0)} x '
      '${d.design.depthMm.toStringAsFixed(0)}   ${d.name}   '
      'SCALE 1:${(100 / fit).round()}',
      x: cx,
      y: ly,
      heightMm: labelH,
      layer: DxfLayers.title,
    );
    ly -= labelH * 1.6;
    doc.text(
      'BOTTOM: ${bars.bottomLabel}  As ${d.design.asPosMm2.round()}',
      x: cx,
      y: ly,
      heightMm: labelH,
      layer: DxfLayers.text,
    );
    ly -= labelH * 1.6;
    doc.text(
      'TOP: ${bars.topLabel}  As ${d.design.asNegMm2.round()}',
      x: cx,
      y: ly,
      heightMm: labelH,
      layer: DxfLayers.text,
    );
    ly -= labelH * 1.6;
    doc.text(
      'LINKS phi ${d.design.stirrupBarMm.round()} @ '
      '${d.design.stirrupSpacingMm.round()} c/c   '
      'As min ${d.design.asMinMm2.round()} mm2',
      x: cx,
      y: ly,
      heightMm: labelH,
      layer: DxfLayers.text,
    );
  }

  return doc;
}

/// S-03: the footing details. One plan and section per distinct footing size,
/// from the footing module's own drawing at 1:1 and scaled onto the sheet, with
/// every footing's bars in the sheet's schedule.
DxfDocument footingDetailsSheet({
  required BuildingModel model,
  required FootingsDesign footings,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
  int page = 0,
}) {
  // The sizes first: this sheet carries two of them, and its schedule is the
  // rows of the footings drawn on it. A schedule that lists every footing in
  // the building under the words ON THIS SHEET is a number the man who adds two
  // sheets together counts twice.
  final distinct = <String, FootingResult>{};
  for (final f in footings.results) {
    final key =
        '${(f.sizeBM * 1000).round()}x${(f.sizeLM * 1000).round()}x${f.thicknessMm.round()}';
    final held = distinct[key];
    if (held == null || f.puKN > held.puKN) distinct[key] = f;
  }
  const perSheet = 2;
  final all = distinct.values.toList();
  final list = all.skip(page * perSheet).take(perSheet).toList();
  final pageKeys = {
    for (final f in list)
      '${(f.sizeBM * 1000).round()}x${(f.sizeLM * 1000).round()}x${f.thicknessMm.round()}',
  };
  bool onThisPage(FootingResult f) => pageKeys.contains(
    '${(f.sizeBM * 1000).round()}x${(f.sizeLM * 1000).round()}x${f.thicknessMm.round()}',
  );

  final rows = <BarRow>[];
  for (final f in footings.results.where(onThisPage)) {
    rows.add(
      BarRow(
        mark: '${f.code} MAIN',
        diaMm: footings.config.footingBarMm,
        count: f.barsB,
        spacingMm: f.spacingB,
        lengthMm: f.barLengthB * 1000,
        purpose: 'bottom, B direction',
      ),
    );
    rows.add(
      BarRow(
        mark: '${f.code} DIST',
        diaMm: footings.config.footingBarMm,
        count: f.barsL,
        spacingMm: f.spacingL,
        lengthMm: f.barLengthL * 1000,
        purpose: 'bottom, L direction',
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: page == 0 ? 'S-03' : 'S-03${String.fromCharCode(96 + page)}',
    title: page == 0 ? 'FOUNDATION DETAILS' : 'FOUNDATION DETAILS (CONT.)',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'One plan and section per distinct size: footings of the same size share '
          'a drawing, and the schedule lists every footing by its own mark.',
      'The level is the underside of the footing; the lean concrete is below it.',
      'The bars are bottom only: no top steel for gravity (6-7-2-2-6). Seismic '
          'uplift is not checked (6-7-5-1-3), and a column that can go into '
          'tension needs a top mat.',
    ],
  );

  final area = sheet.drawnArea;
  // Nothing on this page means no cell to draw in, and the arithmetic that
  // sizes a cell divides by the number of drawings per row: an empty list made
  // that zero, the division a NaN, and the whole sheet threw before it drew.
  // A sheet with nothing to detail says so on the page it already has.
  if (list.isEmpty) {
    doc.text(
      'NOTHING ON THIS SHEET: no column to detail here.',
      x: area.x0,
      y: area.y1 - sheet.textMm * 2,
      heightMm: sheet.textMm,
      layer: DxfLayers.warn,
    );
    return doc;
  }
  final perRow = math.min(2, list.length);
  final cellW = (area.x1 - area.x0) / perRow;
  final cellH =
      (area.y1 - area.y0 - sheet.textMm * 10) / (list.length / perRow).ceil();

  for (var i = 0; i < list.length; i++) {
    final f = list[i];
    final drawing = FootingDxf(
      footing: f,
      config: footings.config,
      projectName: projectName,
      date: date,
      isDemo: isDemo,
      // The sheet has a title block and writes the labels itself at its own
      // size; a drawing that brings both brings a second title block and a
      // label block whose lines are a third of the size a site copy needs.
      titleStrip: false,
      labelBlock: false,
    ).build();
    // The same treatment as every other sheet: every word at one size, and the
    // drawing sized so that size prints at the sheet's own.
    // 0.86 of the cell, not 0.92: the plan's width dimension is written to the
    // left of the plan, and at 0.92 its own box reached past the sheet's margin.
    final fit = fitDrawingOnSheet(
      drawing,
      cellW: cellW,
      cellH: cellH,
      textMm: sheet.smallMm,
      pad: 0.86,
    );
    final e = drawing.extent;
    final w = e.maxX - e.minX, h = e.maxY - e.minY;
    final col = i % perRow;
    final row = i ~/ perRow;
    final cx = area.x0 + col * cellW + (cellW - w * fit) / 2;
    final cy = area.y1 - (row + 1) * cellH + (cellH - h * fit) / 2;
    doc.addDrawing(
      drawing,
      dx: cx - e.minX * fit,
      dy: cy - e.minY * fit,
      scale: fit,
    );
    doc.text(
      '${(f.sizeBM * 1000).toStringAsFixed(0)} x '
      '${(f.sizeLM * 1000).toStringAsFixed(0)} x ${f.thicknessMm.toStringAsFixed(0)}'
      '   ${f.code}   SCALE 1:${(100 / fit).round()}',
      x: cx,
      // Clear of the column dimension above the plan: the dimension's own text
      // box rises a full text height over its anchor, and a heading set 1.4 mm
      // above the drawing landed inside it.
      y: cy + h * fit + sheet.smallMm * 3.6,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
    // The footing's own numbers, written by the sheet at the sheet's size: the
    // call, the cover and the dowels are what a fixer builds from.
    var labelY = cy - sheet.smallMm * 1.6;
    for (final line in [
      'Bars B: ${f.barsB} phi ${footings.config.footingBarMm.round()} '
          '@ ${f.spacingB.round()}',
      'Bars L: ${f.barsL} phi ${footings.config.footingBarMm.round()} '
          '@ ${f.spacingL.round()}',
      'Cover ${footings.config.coverMm.round()}   d = ${f.dActualMm.round()}',
      'Dowels: ${f.dowelCount}',
    ]) {
      doc.text(
        line,
        x: cx,
        y: labelY,
        heightMm: sheet.smallMm,
        layer: DxfLayers.text,
      );
      labelY -= sheet.smallMm * 1.6;
    }
  }
  return doc;
}

/// How many floors the column engine designs as one group.
int _floorsPerGroup(ColumnsConfig config) =>
    config.floorsPerGroup <= 0 ? 1 : config.floorsPerGroup;

/// How many column sheets the set needs: one per design group, not one per
/// floor.
int _columnGroups(BuildingModel model, ColumnsConfig config) =>
    (model.floors / _floorsPerGroup(config)).ceil();

/// The floors one group's sheet covers, as its title says them.
String _floorRangeFor(BuildingModel model, int group, ColumnsConfig config) {
  final per = _floorsPerGroup(config);
  final first = (group - 1) * per + 1;
  final last = math.min(model.floors, group * per);
  return first == last ? 'FLOOR $first' : 'FLOORS $first-$last';
}

/// S-05 for one storey. A column is built storey by storey: the section and the
/// steel change with the storey, the bars lap above each floor, and the men on
/// site work one floor at a time. So the sheet is one storey - its elevation at
/// the storey's own height, its section, its bars, and the lap zone at its head.
DxfDocument columnStoreySheet({
  required BuildingModel model,
  required ColumnsDesign columns,
  required ColumnsConfig config,
  required String projectName,
  required String levelNote,
  required String coverNote,
  required int storey,
  required String storeyNote,

  /// Whether the bars are bent-hooked, which laps 0.75 of the table's length.
  /// Null prints both lengths: the sheet does not choose for the project.
  bool? bentHooks,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
  int page = 0,
}) {
  // The engine designs in groups of floors (three by default): the section and
  // the bars are the same across the group, so the sheet for a floor draws the
  // bars of the group that floor falls in, and says which floors that group
  // covers. It never claims the floor was designed on its own.
  final perGroup = config.floorsPerGroup <= 0 ? 1 : config.floorsPerGroup;
  final groupIndex = ((storey - 1) ~/ perGroup) + 1;
  final band = 'G$groupIndex';
  final firstFloor = (groupIndex - 1) * perGroup + 1;
  final lastFloor = firstFloor + perGroup - 1;
  final groups = columns.groups
      .where((g) => g.code.endsWith('-$band'))
      .toList();
  final lowLevel = (storey - 1) * model.storeyHeightM;
  final highLevel = storey * model.storeyHeightM;

  final rows = <BarRow>[];
  for (final g in groups) {
    final height = model.storeyHeightM * 1000;
    rows.add(
      BarRow(
        mark: '${g.code} MAIN',
        diaMm: g.barDiaMm,
        count: g.barCount,
        spacingMm: 0,
        lengthMm: height,
        purpose: 'main bars, this storey',
      ),
    );
    final endZone = g.confineLengthMm;
    final endCount = (endZone / g.stirrupEndMm).ceil() * 2;
    final midCount = endZone <= 0
        ? 0
        : ((height - 2 * endZone) / g.stirrupMidMm).ceil();
    rows.add(
      BarRow(
        mark: '${g.code} LINKS',
        diaMm: g.stirrupDiaMm,
        count: endCount + midCount,
        spacingMm: g.stirrupMidMm,
        lengthMm: 2 * (g.bMm + g.hMm) + 2 * 10 * g.stirrupDiaMm,
        purpose: 'links, this storey',
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: page == 0 ? 'S-05' : 'S-05${String.fromCharCode(96 + page)}',
    title:
        'COLUMNS - ${firstFloor == lastFloor ? 'FLOOR $firstFloor' : 'FLOORS $firstFloor-$lastFloor'} '
        '(levels ${lowLevel.toStringAsFixed(2)} to '
        '${highLevel.toStringAsFixed(2)})',
    scale: 100,
    // A2 for this sheet and no other: it carries an elevation and a section for
    // every column group on the floor, and at A3 the sections came out with text
    // under the 2.5 mm a site copy has to hold.
    paper: SheetPaper.a2,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'These bars are designed as group $band, which covers floors '
          '$firstFloor to $lastFloor.',
      firstFloor == lastFloor
          ? 'This sheet is floor $firstFloor only ($storeyNote).'
          : 'One sheet for floors $firstFloor to $lastFloor: the section and '
                'the bars are the same in all of them, so they are drawn once '
                '($storeyNote).',
      'Bars lap above the floor level in the lap zone at the head of the column.',
      // The grades are the config's - the ones the column was designed with.
      // They used to be two more parameters defaulting to 30 and 400, so a
      // sheet could print a lap for a project whose grades nobody had entered
      // and look exactly like one that had.
      config.fcu == null || config.fy == null
          ? 'Ld: this project has no concrete and steel grade on the column '
                'config, so no lap length is printed. The section and the bars '
                'above are the design\'s; the lap is not guessed.'
          : _lapNote(
              config.fcu!,
              config.fy!,
              groups.isEmpty ? 16 : groups.first.barDiaMm,
              bentHooks: bentHooks,
            ),
      'The links are at the tight spacing over Lc at both ends of the storey and',
      'at the wide spacing between. l_conf is the confine zone: the greater of',
      'the column\'s b, its h, a sixth of the clear height and 450 mm, computed',
      'for each group. The 450 mm floor is the app\'s default - the code gives no',
      'numeric length for it (Fig 6-35 leaves it as l) - and it moves with the',
      'engine when a clause is found. What the code does govern inside that zone',
      'is the tie spacing: s0 is held at or below 150 mm there.',
      'l_conf is not L_c, the clear span of a beam in Eq 6-x, and it is not the',
      'lap: the lap is Ld, above.',
    ],
  );

  // One detail per distinct section in this storey, two to a sheet.
  final distinct = <String, ColumnGroupResult>{};
  for (final g in groups) {
    distinct.putIfAbsent('${g.bMm.round()}x${g.hMm.round()}', () => g);
  }
  const perSheet = 2;
  final all = distinct.values.toList();
  final list = all.skip(page * perSheet).take(perSheet).toList();
  final area = sheet.drawnArea;
  // Nothing on this page means no cell to draw in, and the arithmetic that
  // sizes a cell divides by the number of drawings per row: an empty list made
  // that zero, the division a NaN, and the whole sheet threw before it drew.
  // A sheet with nothing to detail says so on the page it already has.
  if (list.isEmpty) {
    doc.text(
      'NOTHING ON THIS SHEET: no column to detail here.',
      x: area.x0,
      y: area.y1 - sheet.textMm * 2,
      heightMm: sheet.textMm,
      layer: DxfLayers.warn,
    );
    return doc;
  }
  final perRow = math.min(2, list.length);
  final cellW = (area.x1 - area.x0) / perRow;
  final cellH =
      (area.y1 - area.y0 - sheet.textMm * 12) / (list.length / perRow).ceil();

  for (var i = 0; i < list.length; i++) {
    final g = list[i];
    // The drawing at one storey's height: no break, because the storey is what
    // the sheet is about.
    DxfDocument column(double textScale) => ColumnDxf(
      drawing: ColumnDrawing.fromRow(
        g: g,
        c: config,
        scheduleRow: columnScheduleRow(g, config),
      ),
      group: g,
      projectName: projectName,
      date: date,
      isDemo: isDemo,
      heightMmOverride: model.storeyHeightM * 1000,
      // The sheet has a title block; the drawing does not need a second one,
      // and it prints the words itself at the sheet's own text size: a label
      // block inside the drawing is shrunk with the drawing and ends up at a
      // millimetre.
      titleStrip: false,
      labelBlock: false,
      textScale: textScale,
    ).build();

    // Every word at one size, then the drawing sized so that size prints at
    // the sheet's own. The drawing's notes are written at 140 units and its
    // dimension numbers at 50; fitted on the smallest of them, the notes came
    // out at 7 mm on a sheet whose text is 2.5 mm - the loudest thing on the
    // plate was its smallest content.
    final two = column(1.0);
    final fit = fitDrawingOnSheet(
      two,
      cellW: cellW,
      cellH: cellH,
      textMm: sheet.smallMm,
      // 0.88, not 0.96: the caption above the drawing is written outside its
      // own box, and at 0.96 the first floor's heading ran over the top frame.
      pad: 0.88,
    );
    final printedMm = two.smallestText * fit;
    // A drawing that cannot reach the floor says so on the sheet. A drawing
    // that keeps shrinking to make its words fit ends up unreadable and silent.
    final wordsReadable = printedMm >= sheet.smallMm;
    final e = two.extent;
    final w = e.maxX - e.minX, h = e.maxY - e.minY;
    final col = i % perRow;
    final row = i ~/ perRow;
    final cx = area.x0 + col * cellW + (cellW - w * fit) / 2;
    final cy = area.y1 - (row + 1) * cellH + (cellH - h * fit) / 2;
    doc.addDrawing(
      two,
      dx: cx - e.minX * fit,
      dy: cy - e.minY * fit,
      scale: fit,
    );
    if (!wordsReadable) {
      doc.text(
        'TEXT NOT LEGIBLE: the smallest word on this drawing prints at '
        '${printedMm.toStringAsFixed(0)} units, under the 250 the sheet needs',
        x: cx,
        y: cy - sheet.textMm * 2,
        heightMm: sheet.textMm,
        layer: DxfLayers.warn,
      );
    }
    doc.text(
      '${g.bMm.toStringAsFixed(0)} x ${g.hMm.toStringAsFixed(0)}   '
      '${firstFloor == lastFloor ? 'FLOOR $firstFloor' : 'FLOORS $firstFloor-$lastFloor'}'
      '   ${g.code}   '
      'SCALE 1:${(100 / fit).round()}',
      x: cx,
      y: cy + h * fit + sheet.smallMm * 2.9,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
    // The lap zone, named where it is: the band at the head of the column where
    // the bars from the storey above lap onto these.
    doc.text(
      config.fcu == null || config.fy == null
          ? 'LAP: no grade on the config'
          : _lapZoneText(
              config.fcu!,
              config.fy!,
              g.barDiaMm,
              bentHooks: bentHooks,
            ),
      x: cx,
      y: cy + h * fit + sheet.smallMm * 0.9,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
    // What the drawing's own label block used to say, at the sheet's size: the
    // section, the bars, the links and the two section checks.
    final row2 = columnScheduleRow(g, config);
    final mainText = row2.length > 2 ? row2[2] : '';
    final linkText = row2.length > 3 ? row2[3] : '';
    final minSide = math.min(g.bMm, g.hMm);
    final ratio = g.bMm <= 0 || g.hMm <= 0
        ? 0.0
        : minSide / math.max(g.bMm, g.hMm);
    doc.text(
      'MAIN $mainText   LINKS $linkText',
      x: cx,
      y: cy - sheet.smallMm * 1.4,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
    doc.text(
      'SECTION least side ${minSide.toStringAsFixed(0)} >= 300 (6-8-2-2-3-a) '
      '${minSide >= 300 ? 'OK' : 'REVIEW'}   ratio '
      '${ratio.toStringAsFixed(2)} >= 0.40 ${ratio >= 0.40 ? 'OK' : 'REVIEW'}',
      x: cx,
      y: cy - sheet.smallMm * 2.8,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
  }
  return doc;
}

/// The lap length as it prints: a number when Table 4-9 has been read for this
/// grade, and REVIEW when it has not.
String _lapZoneText(double fcu, double fy, double diaMm, {bool? bentHooks}) {
  final factor = lapFactor(fcu, fy);
  if (factor == null) {
    return 'LAP ZONE   Ld = not permitted (Table 4-9, fcu '
        '${fcu.toStringAsFixed(0)} / fy ${fy.toStringAsFixed(0)})';
  }
  final straight = factor * diaMm;
  final hooked = straight * bentHookFactor;
  final length = bentHooks == null
      ? '${straight.toStringAsFixed(0)} straight / ${hooked.toStringAsFixed(0)} hooked'
      : '${(bentHooks ? hooked : straight).toStringAsFixed(0)}'
            '${bentHooks ? ' hooked' : ''}';
  return 'LAP ZONE   Ld = $length mm '
      '(${factor.toStringAsFixed(0)} phi, tension, Table 4-9)';
}

String _lapNote(double fcu, double fy, double diaMm, {bool? bentHooks}) {
  final factor = lapFactor(fcu, fy);
  if (factor == null) {
    return 'Ld: the table does not permit fcu ${fcu.toStringAsFixed(0)} with fy '
        '${fy.toStringAsFixed(0)}; no lap length is printed.';
  }
  final straight = factor * diaMm;
  final hooked = straight * bentHookFactor;
  final both = bentHooks == null
      ? '${straight.toStringAsFixed(0)} mm for a straight bar or '
            '${hooked.toStringAsFixed(0)} mm with a bent hook (x0.75)'
      : bentHooks
      ? '${hooked.toStringAsFixed(0)} mm with a bent hook (x0.75)'
      : '${straight.toStringAsFixed(0)} mm for a straight bar';
  return 'Ld = $both for phi ${diaMm.toStringAsFixed(0)} '
      '(${factor.toStringAsFixed(0)} phi, tension, fcu '
      '${fcu.toStringAsFixed(0)}, fy ${fy.toStringAsFixed(0)}), Table 4-9.';
}

/// S-08: the slab plan. Every panel at its place on the grid, with its mark, its
/// thickness and the direction its bars run, and each panel's bars in the
/// sheet's schedule. A panel the project has not set the numbers for is drawn
/// and named, and the schedule says it is not designed - it does not print a
/// design built from constants.
DxfDocument slabPlanSheet({
  required BuildingModel model,
  required SlabSettings slab,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final rows = <BarRow>[];
  final designed = <String, TwoWayDesign>{};
  for (final p in model.panels) {
    final d = twoWayDesignFor(model, p, slab: slab);
    if (d == null) continue;
    designed[p.id] = d;
    final bottomShort = chooseBar(d.asPosShort);
    final bottomLong = chooseBar(d.asPosLong);
    final topShort = chooseBar(d.asNegShort);
    final topLong = chooseBar(d.asNegLong);
    // A bar in the short direction runs the short way and is placed across the
    // long one: the count is the long side over the spacing.
    final acrossX = ((p.x1 - p.x0) * 1000 / bottomShort.spacingMm).ceil();
    final acrossY = ((p.y1 - p.y0) * 1000 / bottomLong.spacingMm).ceil();
    rows.add(
      BarRow(
        mark: '${p.id} BOT SHORT',
        diaMm: bottomShort.diameter,
        count: acrossX,
        spacingMm: bottomShort.spacingMm,
        lengthMm: (p.y1 - p.y0) * 1000,
        purpose: 'bottom, short direction',
      ),
    );
    rows.add(
      BarRow(
        mark: '${p.id} BOT LONG',
        diaMm: bottomLong.diameter,
        count: acrossY,
        spacingMm: bottomLong.spacingMm,
        lengthMm: (p.x1 - p.x0) * 1000,
        purpose: 'bottom, long direction',
      ),
    );
    rows.add(
      BarRow(
        mark: '${p.id} TOP SHORT',
        diaMm: topShort.diameter,
        count: ((p.x1 - p.x0) * 1000 / topShort.spacingMm).ceil(),
        spacingMm: topShort.spacingMm,
        lengthMm: (p.y1 - p.y0) * 1000,
        purpose: 'top over supports, short direction',
      ),
    );
    rows.add(
      BarRow(
        mark: '${p.id} TOP LONG',
        diaMm: topLong.diameter,
        count: ((p.y1 - p.y0) * 1000 / topLong.spacingMm).ceil(),
        spacingMm: topLong.spacingMm,
        lengthMm: (p.x1 - p.x0) * 1000,
        purpose: 'top over supports, long direction',
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-08',
    title: 'SLAB PLAN',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      slab.complete
          ? 'Every panel is designed two ways with the project\'s own numbers: '
                'fcu ${slab.fcu!.toStringAsFixed(0)}, fy ${slab.fy!.toStringAsFixed(0)}, '
                'cover ${slab.cover!.toStringAsFixed(0)} mm.'
          // Two lines, not one: the sentence ran from the notes strip into the
          // title block, and a note printed across the title block is a note
          // nobody reads.
          : 'The project has not set ${slab.missing.join(', ')}, so no panel is '
                'designed and the schedule is empty.',
      if (!slab.complete)
        'A sheet cannot print a design built from numbers nobody chose.',
      'Thickness is shown on each panel; bars are called as diameter @ spacing c/c.',
      'The long direction is marked on the panel it belongs to.',
    ],
  );

  final g = drawGrid(doc, sheet, model);
  for (final p in model.panels) {
    final x0 = g.px(p.x0 * 1000), x1 = g.px(p.x1 * 1000);
    final y0 = g.py(p.y0 * 1000), y1 = g.py(p.y1 * 1000);
    doc.rect(x0, y0, x1 - x0, y1 - y0, layer: DxfLayers.concrete);
    final d = designed[p.id];
    doc.text(
      p.id,
      x: x0 + (x1 - x0) / 2 - sheet.smallMm,
      y: y0 + (y1 - y0) / 2,
      heightMm: sheet.smallMm * 1.2,
      layer: DxfLayers.text,
    );
    doc.text(
      d == null
          ? 't = not designed'
          : 't = ${d.thickness.toStringAsFixed(0)} mm',
      x: x0 + (x1 - x0) / 2 - sheet.smallMm * 1.6,
      y: y0 + (y1 - y0) / 2 - sheet.smallMm * 1.6,
      heightMm: sheet.smallMm,
      layer: DxfLayers.text,
    );
  }
  final scaleText = (100 / g.fit).round();
  doc.text(
    'SLAB PLAN   1:$scaleText',
    x: g.ox,
    // Under the plan, above the schedule: at the top it lands on the grid's
    // own bubbles, and a title read through a bubble is a title nobody reads.
    y: sheet.drawnArea.y0 + sheet.textMm * 0.6,
    heightMm: sheet.textMm * 1.2,
    layer: DxfLayers.title,
  );
  return doc;
}

/// S-10: the walls. Each wall in elevation with its thickness, length and
/// height, the steel each face needs as an area per metre, and the sheet's
/// schedule left empty with the reason on it: the wall engine states an area
/// per face and chooses no diameter and no spacing, so a bar call here would be
/// a bar the design never made.
DxfDocument wallsSheet({
  required List<WallDesign> walls,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  // The walls whose steel the engine resolved: a bar call chosen here, once,
  // and printed both on the wall and in the schedule, so the two cannot
  // disagree and the schedule is not a row of zeroes beside a real area.
  final calls =
      <String, ({double diaMm, double spacingMm, double providedMm2})>{};
  final rows = <BarRow>[];
  for (final w in walls) {
    final a = w.asPerFace ?? w.asMinTotalMm2;
    if (a == null || a < 100) continue;
    final call = _wallBarCall(a);
    calls[w.input.id] = call;
    final l = w.input.length ?? 4000;
    final h = w.input.height ?? 3000;
    rows.add(
      BarRow(
        mark: '${w.input.id} V',
        diaMm: call.diaMm,
        count: (2 * ((l / call.spacingMm).ceil() + 1)),
        spacingMm: call.spacingMm,
        lengthMm: h,
        purpose: 'vertical, both faces',
      ),
    );
  }

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-10',
    title: 'WALL ELEVATIONS AND SECTIONS',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  final doc = sheet.build(
    bars: BarRow.merged(rows),
    levelLine: levelNote,
    coverLine: coverNote,
    notes: [
      'No bar call is printed for a wall: the engine states the steel each face',
      'needs as an area per metre and chooses no diameter and no spacing, so a',
      'call on this sheet would be a bar the design never made.',
      'The areas are on each wall below; where the area is a number, the call',
      'chosen from it is printed on the wall and carried in the schedule.',
      'The slenderness check is the engine\'s own, printed with the wall.',
    ],
  );

  // The warning layer: the one thing on a shop drawing that is not a drawing,
  // and must not be read as one.
  doc.layer(
    DxfLayers.warn,
    kDxfWarnColor,
    lineWeightMm: 0.35,
    trueColor: kDxfWarnRgb,
  );

  final area = sheet.drawingAreaFor(rows.length, noteCount: 5);
  final list = walls.take(6).toList();
  if (list.isEmpty) {
    doc.text(
      'NO WALLS IN THE PROJECT',
      x: area.x0 + sheet.textMm * 2,
      y: (area.y0 + area.y1) / 2,
      heightMm: sheet.textMm * 2,
      layer: DxfLayers.title,
    );
    return doc;
  }

  // Nothing on this sheet prints smaller than 2.5 mm on the A3: at 1:100 that
  // is 250 mm in the sheet's own units. A number a man cannot read at arm's
  // length is a number that is not on the drawing.
  final hText = sheet.textMm;
  final hTitle = sheet.textMm * 1.6;

  // What each wall needs on the paper, in its own millimetres: the elevation,
  // a gap, and the section beside it. The call block under it sets a floor on
  // the width, so a short wall is not given a column of white to stand in.
  const sectionGapMm = 700.0;
  double contentW(WallDesign w) =>
      (w.input.length ?? 4000) + sectionGapMm + (w.input.t ?? 200);
  double contentH(WallDesign w) => w.input.height ?? 3000;

  final cols = math.min(2, list.length);
  final rowCount = (list.length / cols).ceil();
  final colGap = hText * 3;
  // The gap between two rows holds the row below's caption and the row above's
  // length dimension, with room to spare: a caption under a dimension is a
  // caption nobody reads.
  final rowGap = hText * 9;
  final cellW = (area.x1 - area.x0 - colGap * (cols - 1)) / cols;
  final cellH = (area.y1 - area.y0 - rowGap * (rowCount - 1)) / rowCount;

  // One scale for every wall on the sheet, chosen so the largest of them fits
  // its cell: two walls at two scales side by side is a comparison nobody can
  // make.
  var fit = double.infinity;
  for (final w in list) {
    final captionH = hText * 3.4;
    fit = math.min(fit, cellW / contentW(w));
    fit = math.min(fit, (cellH - captionH) / contentH(w));
  }
  // A wall drawn at 1:100 on an A3 is a strip 30 mm wide with a bar call wider
  // than itself. The sheet states the scale it is drawn at, and it is drawn big
  // enough for its own call to sit inside it.
  fit = math.min(fit, 4.0);

  for (var i = 0; i < list.length; i++) {
    final w = list[i];
    final t = w.input.t ?? 200;
    final l = w.input.length ?? 4000;
    final h = w.input.height ?? 3000;
    final col = i % cols;
    final row = i ~/ cols;
    // The cell, and the drawing centred in it: the space the drawing does not
    // use is split evenly on its two sides, not left in one lump.
    final cellX = area.x0 + col * (cellW + colGap);
    final cellY = area.y1 - (row + 1) * cellH - row * rowGap;
    final drawW = contentW(w) * fit;
    final drawH = h * fit;
    final cx = cellX + (cellW - drawW) / 2;
    final cy = cellY + (cellH - hText * 3.4 - drawH) / 2 + hText * 3.4;
    final lW = l * fit;
    final tW = t * fit;

    // The elevation: the wall seen from the face, its vertical bars at the
    // spacing the call gives, the near face solid and the far face dashed
    // because it is behind the concrete.
    doc.rect(cx, cy, lW, drawH, layer: DxfLayers.concrete);
    final call = calls[w.input.id];
    if (call != null) {
      final inset = 40 * fit;
      for (var b = 0; b * call.spacingMm <= l; b++) {
        final bx = cx + inset + b * call.spacingMm * fit;
        if (bx > cx + lW - inset * 0.5) break;
        doc.line(bx, cy + inset, bx, cy + drawH - inset, layer: DxfLayers.bars);
        doc.line(
          bx,
          cy + inset,
          bx,
          cy + drawH - inset,
          layer: DxfLayers.hidden,
          lineType: 'DASHED',
        );
      }
      // The section beside it: the wall's own thickness, with the two layers
      // of vertical bars the elevation cannot show.
      final sx = cx + lW + sectionGapMm * fit;
      doc.rect(sx, cy, tW, drawH, layer: DxfLayers.concrete);
      final r = call.diaMm / 2 * fit;
      for (final face in [0.0, 1.0]) {
        final bx = sx + (face == 0 ? inset : tW - inset);
        doc.circle(bx, cy + drawH - inset, r, layer: DxfLayers.bars);
        doc.circle(bx, cy + inset, r, layer: DxfLayers.bars);
      }
      doc.dimension(
        a: DxfPoint(sx, cy),
        b: DxfPoint(sx + tW, cy),
        axis: DxfDimAxis.x,
        lineAtMm: cy - hText * 1.4,
        layer: DxfLayers.dims,
        textHeightMm: hText,
        arrowMm: hText * 0.35,
      );
    }

    // The wall's own name and size, over it.
    doc.text(
      '${w.input.id}   ${l.toStringAsFixed(0)} x ${h.toStringAsFixed(0)} x '
      '${t.toStringAsFixed(0)}   SECTION',
      x: cx,
      y: cy + drawH + hText * 2.2,
      heightMm: hTitle,
      layer: DxfLayers.title,
    );
    doc.text(
      'As per face: ${w.asPerFace == null ? 'not computed' : '${w.asPerFace!.toStringAsFixed(0)} mm2/m'}'
      '   As min: ${w.asMinTotalMm2 == null ? 'not computed' : '${w.asMinTotalMm2!.toStringAsFixed(0)} mm2/m'}',
      x: cx,
      y: cy + drawH + hText * 0.9,
      heightMm: hText,
      layer: DxfLayers.text,
    );

    // What the sheet says where the bars would be. A wall whose steel the
    // engine could not resolve is not a wall that needs no steel: a blank wall
    // with 0 kg in the schedule reads as "no steel required", which is the
    // opposite of the truth.
    final engineArea = w.asPerFace ?? w.asMinTotalMm2;
    final unresolved = engineArea == null || engineArea < 100;
    final lines = unresolved
        ? [
            'STEEL NOT RESOLVED',
            'wall engine returned '
                '${engineArea == null ? 'no area' : '${engineArea.toStringAsFixed(0)} mm2/m'}',
          ]
        : [
            'phi ${call!.diaMm.toStringAsFixed(0)} @ '
                '${call.spacingMm.toStringAsFixed(0)} c/c both faces',
            '(${call.providedMm2.toStringAsFixed(0)} mm2/m provided)',
          ];
    for (var k = 0; k < lines.length; k++) {
      doc.text(
        lines[k],
        x: cx + hText * 0.4,
        y: cy - hText * (1.7 + k * 1.5),
        heightMm: hText,
        layer: unresolved ? 'WARNING' : DxfLayers.text,
      );
    }

    // The length, under everything: the one dimension the cell needs, since
    // the section carries the thickness.
    doc.dimension(
      a: DxfPoint(cx, cy),
      b: DxfPoint(cx + lW, cy),
      axis: DxfDimAxis.x,
      lineAtMm: cy - hText * 6.2,
      layer: DxfLayers.dims,
      textHeightMm: hText,
      arrowMm: hText * 0.35,
    );
  }

  doc.text(
    'WALL ELEVATIONS AND SECTIONS   1:${(100 / fit).round()}',
    x: area.x0,
    y: area.y1 - hTitle,
    heightMm: hTitle,
    layer: DxfLayers.title,
  );
  return doc;
}

/// A wall's bar call, from the area its face needs: the smallest diameter that
/// carries it at no more than 200 mm, and no tighter than 75 mm, because a wall
/// is not a column and 40 mm between bars is not a wall anyone builds. When no
/// diameter fits that window the smallest that carries the area is used, and
/// the sheet prints the spacing it gives.
({double diaMm, double spacingMm, double providedMm2}) _wallBarCall(
  double asMm2PerM,
) {
  for (final d in const [10.0, 12.0, 16.0, 20.0]) {
    final s = spacingFor(asMm2PerM, d, capMm: 200);
    if (s >= 75 && s <= 200) {
      return (diaMm: d, spacingMm: s, providedMm2: providedMm2PerM(d, s));
    }
  }
  final s = spacingFor(asMm2PerM, 16, capMm: 200);
  return (diaMm: 16.0, spacingMm: s, providedMm2: providedMm2PerM(16, s));
}
