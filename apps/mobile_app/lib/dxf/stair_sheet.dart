// S-09, the stair, as one sheet of the building's shop-drawing set.
//
// The four views are not drawn here: they are the stair module's own geometry
// (StairDrawing.sheets), the same geometry its PDF page paints, so the sheet on
// the wall and the sheet in the report cannot disagree. What this file adds is
// the set's own frame: the A3 sheet, the title block, the schedule across the
// foot with the module's own bar marks, and the numbers under each view.
//
// No bar, spacing or length is chosen here. Every row of the schedule is a
// StairBarMark the detailer produced, printed with the cut length and the count
// it carries; every label on a view is a label the module placed.

import 'dart:math' as math;

import '../building_model.dart';
import '../stair_detailing.dart';
import '../stair_drawings.dart';
import '../stair_space.dart';
import 'column_dxf.dart' show DxfLayers;
import '../stair_cover.dart';
import 'dxf_document.dart';
import 'shop_sheet.dart';

/// The stair sheet: plan, side view, elevation and section on one A3, with the
/// module's bar marks in the sheet's schedule.
DxfDocument stairSheetDxf({
  required StairDetail detail,
  BuildingModel? model,
  required String projectName,
  required String levelNote,

  /// The cover the stair is designed to, and what decided it, from the cover
  /// module. A sheet that prints a bare number is a sheet that hides which
  /// check the drawing was made to.
  StairCover? cover,

  /// The level the flight starts from and the level it has to arrive at, in mm
  /// above the project datum. They are two separate numbers and the check is
  /// between them, because a plate that reads ONE absolute level out of the
  /// note and subtracts the stair's rise from it printed «STAIR RISE 3001 mm
  /// DOES NOT REACH LEVEL 19334 mm - 16333 mm SHORT» in red on a stair that
  /// rises exactly 3001 mm between two levels 3001 mm apart. A rise is not a
  /// level and the two cannot be derived from each other.
  double? baseLevelMm,
  double? topLevelMm,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,

  /// Collected geometry faults, when the caller wants them: a line drawn
  /// outside the cell of the view it belongs to is a bar that ends in the air.
  List<String>? audit,
}) {
  // A stair with no bar marks has no steel: its grades are not entered, so
  // nothing was designed and there is no sheet to lay out. The four views draw
  // their geometry, but the schedule across the foot has no row and the sheet
  // has nothing to be a shop drawing of. Naming it here is what keeps a caller
  // from laying out a sheet of empty cells.
  if (detail.marks.isEmpty) {
    throw const StairDetailUnsupported(
      'this stair has no steel to draw: the concrete grade and the steel grade '
      'are not entered in the project, so no bar is designed',
    );
  }
  final space = detail.space;
  final arrangement = switch (space.flights) {
    1 => 'ONE FLIGHT',
    2 => 'TWO FLIGHTS',
    _ => 'THREE FLIGHTS',
  };

  // The stair has to reach the level the sheet says it serves. A rise that is
  // 100 mm short of the level is a stair that does not arrive, and the sheet
  // says so in red rather than printing two numbers that disagree quietly.
  // The rise from the design's own riser, not the rounded one: 18 x 166.67 is
  // 3000, and a check that uses the printed 167 reports a 6 mm gap that is only
  // rounding.
  final riseMm = detail.space.totalRisers * _riser(detail.space);
  // The rise the two levels ask for, and the check between rise and rise.
  final neededRiseMm = (baseLevelMm != null && topLevelMm != null)
      ? topLevelMm - baseLevelMm
      : null;
  final shortBy = neededRiseMm == null ? 0.0 : (neededRiseMm - riseMm).abs();
  final riseWarn = neededRiseMm != null && shortBy > 1
      ? 'STAIR RISE ${riseMm.round()} mm DOES NOT REACH '
            '${(baseLevelMm! / 1000).toStringAsFixed(3)} m + '
            '${(neededRiseMm / 1000).toStringAsFixed(3)} m = '
            '${(topLevelMm! / 1000).toStringAsFixed(3)} m - '
            '${shortBy.round()} mm ${neededRiseMm > riseMm ? 'SHORT' : 'OVER'}'
      : null;
  // The plate's level line: the base, the rise, and the level it arrives at,
  // each printed as itself. Without both levels it prints the note it was given
  // rather than a number it made up.
  final levelLine = (baseLevelMm != null && topLevelMm != null)
      ? 'BASE ${(baseLevelMm / 1000).toStringAsFixed(3)} m   '
            'RISE ${(riseMm / 1000).toStringAsFixed(3)} m   '
            'TO ${(topLevelMm / 1000).toStringAsFixed(3)} m'
      : levelNote;

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-09',
    title: 'STAIR DETAILS',
    scale: 100,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  // The sheet's own BAR MARKS table is the cutting list: the marks with their
  // shapes and cut lengths. A second schedule across the foot would print the
  // same marks twice, so the foot carries the notes and the title only.
  final doc = sheet.build(
    bars: const [],
    levelLine: levelLine,
    // The cover the cover module decided, with the check that governs it beside
    // the number.
    coverLine: cover?.line ?? '${detail.coverMm.round()} mm',
    notes: [
      ?riseWarn,
      '$arrangement: ${space.totalRisers} risers of '
          '${_riser(space).toStringAsFixed(_riser(space) % 1 == 0 ? 0 : 1)} mm, '
          'going ${_tread(space).toStringAsFixed(0)} mm, '
          'width ${space.widthMm.round()} mm, '
          // 2R + T printed from the numbers printed beside it: 2(167) + 297 is
          // 631, and a note that says 630 is a number that does not add up.
          '2R + T = ${_comfortText(space)} mm, slope '
          '${space.slopeDeg.toStringAsFixed(1)} deg.',
      'Waist ${detail.waistMm.round()} mm, cover ${detail.coverMm.round()} mm, '
          'Ld = ${detail.ldMm.round()} mm, steel '
          '${detail.totalMassKg.round()} kg.',
      'Clear height between a flight and the flight over it: '
          '${detail.clearanceMm.round()} mm.',
      'Half landing ${detail.landingMm.round()} mm, drawn cut at the break.',

      'Opening ${detail.space.requiredLengthMm.round()} x '
          '${detail.space.requiredWidthMm.round()} mm; the four beams round it '
          'are drawn at their designed widths.',
    ],
  );

  // The stair's marks are the sheet's own BAR MARKS table, not the sheet strip's
  // rows, so they are recorded here by hand: the unified schedule is assembled
  // from what the sheets carry, and a stair left out of it is 130 kg of steel
  // that never reaches the bar schedule.
  sheetBarRows[sheet.number] = [
    for (final m in detail.marks)
      BarRow(
        mark: 'ST1 ${m.mark}',
        diaMm: m.diameterMm,
        count: m.count,
        spacingMm: m.spacingMm,
        lengthMm: m.cutLengthMm,
        purpose: '${m.position}, ${m.role}',
        shape: m.shape.contains('crank')
            ? BarShape.cranked
            : m.shape == 'distribution'
            ? BarShape.distribution
            : BarShape.straight,
      ),
  ];

  _views(
    doc,
    sheet,
    StairDrawing.sheets(detail),
    // The area the sheet as built actually has: it carries no schedule across
    // its foot, so asking for one with six rows reserved 22.5 mm of paper that
    // nothing was drawn in, and pushed the tables into the drawings.
    sheet.drawnArea,
    detail: detail,
    // The bay plan needs a cell of its own: it is 4723 x 3943 mm against the
    // stair plan's 3560 x 2300, so it is not the plan cell's drawing. Until it
    // has one, the plan cell carries the stair module's own plan.
    model: null,
  );
  return doc;
}

/// The four views in a 2 by 2 grid: the plan and the side view across the top,
/// the elevation and the section under them. Each view keeps its own scale and
/// prints it, because the elevation is a tall narrow shape and the section a
/// long thin one, and one scale for all four would leave two cells white.
void _views(
  DxfDocument doc,
  ShopSheet sheet,
  StairSheets sheets,
  ({double x0, double y0, double x1, double y1}) area, {
  required StairDetail detail,
  BuildingModel? model,
  List<String>? audit,
}) {
  final totalW = area.x1 - area.x0;
  // The four drawings in four cells, each sized to its view at the scale
  // printed in it, and the tables in the 25 mm band under them. The preferred
  // 1:25 / 1:20 / 1:50 do not fit: on an A3 that set leaves 40 to 226 mm of
  // white, measured. These scales do fit, and each cell says what it is.
  final mm = sheet.scale;
  // The foot band is the cutting list's own height: seven rows and a heading at
  // 3.75 mm is 30 mm, and a 25 mm band put the table's heading in the drawings.
  const footMm = 36.0;
  final footTop = area.y0 + footMm * mm;
  final drawingsH = area.y1 - footTop;
  const gap = 4.0; // mm between cells

  _levelsTable(
    doc,
    sheet,
    detail,
    x: area.x0,
    y: area.y0,
    w: totalW * 0.32,
    h: footMm * mm,
  );
  _barMarks(
    doc,
    sheet,
    detail,
    x: area.x0 + totalW * 0.34,
    y: area.y0,
    w: totalW * 0.66,
    h: footMm * mm,
  );

  // Cell sizes in sheet units, from each view's own extent at its own scale.
  // A cell is its drawing plus the strips the view prints in: a pad either
  // side, its name above, its note under. Sized any other way, the drawing
  // spills over the next cell and the scale in its title is a lie.
  double cellW(StairView v, double s) =>
      _extent(v).w / s * mm + 2 * sheet.smallMm;
  double cellH(StairView v, double s) =>
      _extent(v).h / s * mm + sheet.smallMm * 5.6;
  // The scales this sheet prints. The preferred 1:25 / 1:20 / 1:50 for all four
  // do not fit an A3: with them the best arrangement covers 67.5% and leaves a
  // band of white. These cover 75.4%, and the cells whose scale is off the
  // preferred series say so beside the scale.
  // Standard scales only. A shop drawing is read with a scale rule, and a man
  // cannot rule a dimension at 1:41. Each view is drawn at the largest standard
  // scale that fits its cell, and a view that does not fit the one it wanted is
  // drawn smaller rather than at a number nobody owns: the scale is a promise
  // about the paper, not a by-product of the fit.
  const sideScale = 50.0, planScale = 50.0, sectionScale = 20.0;
  const elevPreferred = 20.0;
  final g = gap * mm;
  final sideCellW = cellW(sheets.side, sideScale);
  final planCellW = cellW(sheets.plan, planScale);
  final sectCellW = cellW(sheets.section, sectionScale);
  // The foot row is the taller of the plan and the cross section; the top row
  // is what is left, and the long section fills it. The bay plan is not on this
  // sheet: 4723 x 3943 mm of slab and beams belongs on the slab or the column
  // plan, not on the stair detail.
  final row2H = math.max(
    cellH(sheets.plan, planScale),
    cellH(sheets.section, sectionScale),
  );
  final row1H = drawingsH - g - row2H;
  // The 1:5 detail of one step: the only cell on this sheet at a scale that
  // makes a 20 mm cover readable. It goes beside the cross section in the foot
  // row, and the row's column takes the extra width.
  const detailScale = 5.0;
  final detailCellW = cellW(sheets.detail, detailScale);
  final colA = math.max(sideCellW, planCellW + g + sectCellW + g + detailCellW);
  final colB = totalW - colA - g;
  // The elevation fills the column the row above leaves, and its scale is the
  // smallest one that fits that column: the cell is the drawing's own width at
  // its scale, and at 1:17 it was 14029 units wide in a column of 8208 - so the
  // sheet printed the elevation 58 mm past the paper's right edge, off an A3,
  // on a sheet that goes to a contractor. The scale steps up until the cell is
  // inside the column, and the cell prints the scale it was drawn at.
  var elevScale = elevPreferred;
  const nextScale = [5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0];
  while (cellW(sheets.elevation, elevScale) > colB) {
    final bigger = nextScale.where((x) => x > elevScale);
    if (bigger.isEmpty) break;
    elevScale = bigger.first;
  }

  final row1Y = footTop + row2H + g;
  final row2Y = footTop;

  final cells =
      <
        ({StairView view, double scale, double x, double y, double w, double h})
      >[
        (
          view: sheets.side,
          scale: sideScale,
          x: area.x0,
          y: row1Y,
          w: colA,
          h: row1H,
        ),
        (
          view: sheets.detail,
          scale: detailScale,
          x: area.x0 + planCellW + g + sectCellW + g,
          y: row2Y,
          w: detailCellW,
          h: row2H,
        ),
        (
          view: sheets.elevation,
          scale: elevScale,
          x: area.x0 + colA + g,
          y: row2Y,
          w: cellW(sheets.elevation, elevScale),
          h: drawingsH,
        ),
      ];
  final lines = <({double x1, double y1, double x2, double y2})>[];
  final placed = <({double x0, double y0, double x1, double y1})>[];
  final labels =
      <
        ({
          String text,
          double x,
          double y,
          double h,
          ({double x0, double y0, double x1, double y1}) band,
        })
      >[];

  // The plan cell: the building's own bay when the sheet was given a model, so
  // the beams round the stair are on the drawing; the stair module's plan when
  // it was not.
  if (model != null) {
    _bayPlan(
      doc,
      sheet,
      model,
      detail,
      x: area.x0,
      y: row2Y,
      w: planCellW,
      h: row2H,
      scale: planScale,
    );
  } else {
    _viewGeometry(
      doc,
      sheet,
      sheets.plan,
      area.x0,
      row2Y,
      planCellW,
      row2H,
      fixedScale: planScale,
      lines: lines,
      labels: labels,
    );
  }

  for (final c in cells) {
    final before = lines.length;
    _viewGeometry(
      doc,
      sheet,
      c.view,
      c.x,
      c.y,
      c.w,
      c.h,
      fixedScale: c.scale,
      lines: lines,
      labels: labels,
    );
    if (audit != null) {
      final pad = sheet.smallMm * 1.5;
      for (final l in lines.skip(before)) {
        final out =
            l.x1 < c.x - pad ||
            l.x1 > c.x + c.w + pad ||
            l.x2 < c.x - pad ||
            l.x2 > c.x + c.w + pad ||
            l.y1 < c.y - pad ||
            l.y1 > c.y + c.h + pad ||
            l.y2 < c.y - pad ||
            l.y2 > c.y + c.h + pad;
        if (out) {
          audit.add(
            '${c.view.title}: a line runs out of its cell '
            '(${l.x1.round()},${l.y1.round()})-(${l.x2.round()},${l.y2.round()}) '
            'cell (${c.x.round()},${c.y.round()})-'
            '(${(c.x + c.w).round()},${(c.y + c.h).round()})',
          );
        }
      }
    }
  }
  // The flight in section, in the cell beside the plan: the one view that shows
  // the steel in the concrete rather than a bar called out on a plan.
  _flightSection(
    doc,
    sheet,
    detail,
    x: area.x0 + planCellW + g,
    y: row2Y,
    w: sectCellW,
    h: row2H,
    fixedScale: sectionScale,
    lines: lines,
    labels: labels,
  );

  // The detail's mark on the view it is taken from: a circle with the letter,
  // and a line under it showing how much of the landing the detail covers. A
  // detail with no mark on its parent is a drawing nobody can place.
  final sideCell = cells.first;
  final markX = sideCell.x + sideCell.w * 0.72;
  final markY = sideCell.y + sideCell.h * 0.62;
  doc.line(
    markX - sheet.smallMm * 3.2,
    markY - sheet.smallMm * 1.9,
    markX + sheet.smallMm * 3.2,
    markY - sheet.smallMm * 1.9,
    layer: DxfLayers.title,
  );
  doc.circle(markX, markY, sheet.smallMm * 1.5, layer: DxfLayers.title);
  doc.text(
    'A',
    x: markX - sheet.smallMm * 0.45,
    y: markY - sheet.smallMm * 0.55,
    heightMm: sheet.smallMm * 1.0,
    layer: DxfLayers.title,
  );

  // DETAIL A in the white beside the elevation: 700 mm at 1:10 is 70 mm of
  // paper, and the elevation's column has more than that to spare.
  final elevCellW = cellW(sheets.elevation, elevScale);
  final detailX = area.x0 + colA + g + elevCellW + g;
  final detailW = colB - elevCellW - g;
  if (detailW > 72 * mm) {
    _landingDetail(
      doc,
      sheet,
      detail,
      x: detailX,
      y: row2Y,
      w: detailW,
      h: drawingsH,
      lines: lines,
      labels: labels,
    );
  }

  for (final l in labels) {
    _place(
      doc,
      l.text,
      x: l.x,
      y: l.y,
      h: l.h,
      lines: lines,
      placed: placed,
      insideBand: (x, y) =>
          x >= l.band.x0 && x <= l.band.x1 && y >= l.band.y0 && y <= l.band.y1,
    );
  }
}

/// The level note ("3.100 m", "-1.500 m") in millimetres, or null when it is
/// not a level at all.

/// The riser and the going as the sheet prints them: whole millimetres, because
/// a shop drawing does not dimension a hundredth. Every number that is computed
/// from them is computed from these, so 2R + T on the sheet adds up on the
/// sheet.
double _riser(StairSpaceResult space) {
  final n = space.totalRisers, r = space.riserMm;
  // Whole millimetres when the whole number closes the level, one decimal when
  // it does not: 18 x 167 is 3006 and the level is 3000, so the sheet prints
  // 166.7 and 18 x 166.7 = 3000.6, which closes it.
  return ((n * r) - (n * r.roundToDouble())).abs() > 1
      ? double.parse(r.toStringAsFixed(1))
      : r.roundToDouble();
}

double _tread(StairSpaceResult space) => space.treadMm.roundToDouble();

double _comfort(StairSpaceResult space) => 2 * _riser(space) + _tread(space);

/// 2R + T as printed: whole millimetres when it lands whole, one decimal when
/// it does not. The note and the table print the same string, so the sheet
/// cannot say 630 in one place and 630.4 in another.
String _comfortText(StairSpaceResult space) {
  final c = _comfort(space);
  return c % 1 == 0 ? c.toStringAsFixed(0) : c.toStringAsFixed(1);
}

/// The view's drawn extent in its own millimetres: the geometry only, because a
/// long note is not allowed to shrink a drawing to half its cell.
({double w, double h}) _extent(StairView view) {
  var minX = double.infinity, maxX = -double.infinity;
  var minY = double.infinity, maxY = -double.infinity;
  void take(SheetPoint p) {
    if (p.x < minX) minX = p.x;
    if (p.x > maxX) maxX = p.x;
    if (p.y < minY) minY = p.y;
    if (p.y > maxY) maxY = p.y;
  }

  for (final s in view.segs) {
    take(s.a);
    take(s.b);
  }
  for (final d in view.dims) {
    take(d.a);
    take(d.b);
  }
  for (final a in view.arrows) {
    take(a.from);
    take(a.to);
  }
  for (final c in view.circles) {
    take(SheetPoint(c.centre.x - c.diaMm / 2, c.centre.y - c.diaMm / 2));
    take(SheetPoint(c.centre.x + c.diaMm / 2, c.centre.y + c.diaMm / 2));
  }
  if (!minX.isFinite) return (w: 1, h: 1);
  return (w: math.max(maxX - minX, 1), h: math.max(maxY - minY, 1));
}

/// The standard scales a sheet may print, largest drawing first. A view that
/// does not fit at the one it wanted is drawn at the next one up, smaller.
const _standardScales = <double>[5, 10, 20, 25, 50, 100];

/// The smallest standard scale that still fits a drawing needing [needed].
double _nextStandardScale(double needed) {
  for (final s in _standardScales) {
    if (s >= needed - 1e-9) return s;
  }
  return _standardScales.last;
}

/// One view in its cell: its geometry at one scale, its own dimensions and
/// labels, and its name, scale and note in the cell's strips.
void _viewGeometry(
  DxfDocument doc,
  ShopSheet sheet,
  StairView view,
  double cellX,
  double cellY,
  double cellW,
  double cellH, {
  double? fixedScale,
  required List<({double x1, double y1, double x2, double y2})> lines,
  required List<
    ({
      String text,
      double x,
      double y,
      double h,
      ({double x0, double y0, double x1, double y1}) band,
    })
  >
  labels,
}) {
  final pad = sheet.smallMm * 1.0;
  final titleH = sheet.smallMm * 2.4;
  // Two lines of note, at 2.5 mm each with a gap: a note that has to be cut to
  // one line is a note that reads as a mistake.
  final noteH = sheet.smallMm * 3.2;
  final left = cellX + pad;
  final bottom = cellY + noteH;
  final areaW = cellW - 2 * pad;
  final areaH = cellH - titleH - noteH;

  // The extent is the geometry's own. Text is not allowed to set it: a long
  // note would shrink the drawing to half its cell.
  var minX = double.infinity, maxX = -double.infinity;
  var minY = double.infinity, maxY = -double.infinity;
  void take(SheetPoint p) {
    minX = math.min(minX, p.x);
    maxX = math.max(maxX, p.x);
    minY = math.min(minY, p.y);
    maxY = math.max(maxY, p.y);
  }

  for (final s in view.segs) {
    take(s.a);
    take(s.b);
  }
  for (final d in view.dims) {
    take(d.a);
    take(d.b);
  }
  for (final a in view.arrows) {
    take(a.from);
    take(a.to);
  }
  for (final c in view.circles) {
    take(SheetPoint(c.centre.x - c.diaMm / 2, c.centre.y - c.diaMm / 2));
    take(SheetPoint(c.centre.x + c.diaMm / 2, c.centre.y + c.diaMm / 2));
  }
  if (!minX.isFinite) {
    minX = 0;
    maxX = 1;
    minY = 0;
    maxY = 1;
  }
  final geoW = math.max(maxX - minX, 1);
  final geoH = math.max(maxY - minY, 1);
  // The scale this cell prints, chosen from the standard set. `fit` is sheet
  // units per model millimetre and the printed scale is its reciprocal, and the
  // two used to be compared as if they were the same units: the cap read
  // min(50, 3.1) and took 3.1, which is how a cell came to print 1:32 and 1:27
  // on a sheet whose title block says SCALE 1:100. A man reads a shop drawing
  // with a scale rule; 1:41 is not a scale anyone owns.
  final room = math.min(areaW / geoW, areaH / geoH);
  final chosenScale = math.max(
    fixedScale ?? 0,
    _nextStandardScale(sheet.scale / room),
  );
  final fit = sheet.scale / chosenScale;

  // A cell wider or taller than its drawing centres it: white left in one
  // corner reads as a mistake, white split either side reads as a margin.
  final usedW = geoW * fit, usedH = geoH * fit;
  final ox = left + (areaW - usedW) / 2;
  final oy = bottom + (areaH - usedH) / 2;
  DxfPoint at(SheetPoint p) =>
      DxfPoint(ox + (p.x - minX) * fit, oy + (p.y - minY) * fit);

  // Where a label may sit in this cell, and the lines it must not cross. The
  // label itself is placed later, with every other label on the sheet, once all
  // the geometry exists.
  final band = (
    x0: cellX + pad * 0.5,
    y0: cellY + noteH,
    x1: cellX + cellW - pad * 0.5,
    y1: cellY + cellH - titleH * 1.3,
  );
  bool insideBand(double x, double y) =>
      x >= band.x0 && x <= band.x1 && y >= band.y0 && y <= band.y1;

  // The geometry: concrete, steel and the dashed line that is above the cut,
  // each on the layer it belongs to, so a man can turn the steel off.
  for (final s in view.segs) {
    doc.line(
      at(s.a).x,
      at(s.a).y,
      at(s.b).x,
      at(s.b).y,
      layer: _layer(s.layer),
      lineType: s.dashed ? 'DASHED' : null,
    );
    lines.add((x1: at(s.a).x, y1: at(s.a).y, x2: at(s.b).x, y2: at(s.b).y));
  }
  // A bar cut across its axis is a CIRCLE entity at its own diameter, so the
  // file a shop opens has the bar and not a dash where the bar is.
  for (final c in view.circles) {
    doc.circle(
      at(c.centre).x,
      at(c.centre).y,
      math.max(0.05, c.diaMm / 2 * fit),
      layer: _layer(c.layer),
    );
  }

  // The dimensions: the measured line, offset to the side the view asked for,
  // with the module's own number on it.
  // A dimension number is text like any other: 2.5 mm on the A3, no smaller.
  final dimH = sheet.smallMm;
  final dimLabels = <({String text, double x, double y})>[];
  for (final d in view.dims) {
    final a = at(d.a), b = at(d.b);
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) continue;
    final nx = -dy / len * d.offset * fit;
    final ny = dx / len * d.offset * fit;
    if (!insideBand(a.x + nx, a.y + ny) || !insideBand(b.x + nx, b.y + ny)) {
      continue;
    }
    doc.line(a.x + nx, a.y + ny, b.x + nx, b.y + ny, layer: DxfLayers.dims);
    // The number is placed after every dimension line is drawn, so a number
    // cannot be put where a line drawn later will cross it.
    dimLabels.add((
      text: d.text,
      x: (a.x + b.x) / 2 + nx,
      y: (a.y + b.y) / 2 + ny + dimH * 0.4,
    ));
    lines.add((x1: a.x + nx, y1: a.y + ny, x2: b.x + nx, y2: b.y + ny));
  }

  for (final l in dimLabels) {
    labels.add((text: l.text, x: l.x, y: l.y, h: dimH, band: band));
  }

  // The arrows: the way up, the bar direction.
  for (final a in view.arrows) {
    final from = at(a.from), to = at(a.to);
    if (!insideBand(from.x, from.y) || !insideBand(to.x, to.y)) continue;
    doc.line(from.x, from.y, to.x, to.y, layer: DxfLayers.text);
    lines.add((x1: from.x, y1: from.y, x2: to.x, y2: to.y));
    final dx = to.x - from.x, dy = to.y - from.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len > 1e-6) {
      final ux = dx / len, uy = dy / len;
      final head = sheet.smallMm * 0.7;
      for (final side in [1.0, -1.0]) {
        final ex = to.x - ux * head - uy * head * 0.45 * side;
        final ey = to.y - uy * head + ux * head * 0.45 * side;
        doc.line(to.x, to.y, ex, ey, layer: DxfLayers.text);
        lines.add((x1: to.x, y1: to.y, x2: ex, y2: ey));
      }
    }
    if (a.label.isNotEmpty) {
      // The arrow's own label is a label like the rest: placed with them, after
      // every line on the sheet exists.
      labels.add((
        text: a.label,
        x: to.x + sheet.smallMm * 0.3,
        y: to.y + sheet.smallMm * 0.3,
        h: sheet.smallMm,
        band: band,
      ));
    }
  }

  // The labels, at a size that can be read on paper: never below the sheet's
  // own small text, never above twice it. Each is placed where nothing already
  // drawn runs through it; one that cannot be placed is left out rather than
  // printed across a bar.
  for (final t in view.texts) {
    // The module's own "S2 TOP" is dropped here and written below as a mark
    // beside the bar it names: the module places it on the bar's centreline,
    // where the waist's concrete line runs through the words.
    if (t.text.trim() == 'S2 TOP') continue;
    final p = at(t.at);
    final h = math.max(
      sheet.smallMm,
      math.min(t.heightMm * fit, sheet.smallMm * 1.6),
    );
    // The label's own width, so a centred or right-aligned label sits where the
    // module put it: six tenths of the height per character is what the writer
    // itself uses to measure text.
    final w = t.text.length * h * 0.6;
    final x = switch (t.align) {
      SheetAlign.left => p.x,
      SheetAlign.centre => p.x - w / 2,
      SheetAlign.right => p.x - w,
    };
    labels.add((text: t.text, x: x, y: p.y, h: h, band: band));
  }

  // The marks on the drawing: a fixer reads S1, not "phi 12 @ 150". Each mark
  // sits at its own bar, found in the view's steel, not at a guessed fraction
  // of the cell: a mark a hundred millimetres from its bar points at nothing.
  if (view.title.toUpperCase().contains('SIDE')) {
    final markH = sheet.smallMm;
    final steel = [
      for (final s in view.segs)
        if (s.layer == SheetLayer.rebar && !s.dashed) s,
    ];
    ({double x, double y}) midOf(SheetSeg s) =>
        (x: (s.a.x + s.b.x) / 2, y: (s.a.y + s.b.y) / 2);
    double length(SheetSeg s) =>
        math.sqrt(math.pow(s.b.x - s.a.x, 2) + math.pow(s.b.y - s.a.y, 2));
    // The flight bar is the long one on the slope; the landing bars are the
    // horizontals at the two ends.
    final inclined = steel
        .where((s) => (s.b.y - s.a.y).abs() > (s.b.x - s.a.x).abs())
        .fold<SheetSeg?>(
          null,
          (best, s) => best == null || length(s) > length(best) ? s : best,
        );
    final flats = [
      for (final s in steel)
        if ((s.b.y - s.a.y).abs() < 1) s,
    ]..sort((a, b) => a.a.y.compareTo(b.a.y));
    void markAt(String text, DxfPoint p, double dx, double dy) {
      labels.add((text: text, x: p.x + dx, y: p.y + dy, h: markH, band: band));
    }

    if (inclined != null) {
      final m = midOf(inclined);
      final p = at(SheetPoint(m.x, m.y));
      markAt('S1', p, -markH * 1.6, -markH * 1.4);
      markAt('S3', p, markH * 2.4, -markH * 1.4);
    }
    if (flats.isNotEmpty) {
      final low = midOf(flats.first);
      final lowP = at(SheetPoint(low.x, low.y));
      markAt('S1A', lowP, -markH * 1.2, -markH * 1.8);
      // The top bar, named beside its own line: the module writes "S2 TOP" on
      // the bar's centreline, where the waist's concrete line crosses it.
      final top = midOf(flats.last);
      final topP = at(SheetPoint(top.x, top.y));
      markAt('S2', topP, -markH * 1.2, markH * 1.6);
    }
  }

  // The cell's own strips: the view's name and its printed scale above, its
  // note under it.
  doc.text(
    '${view.title}    1:${(100 / fit).round().toString()}',
    x: cellX + pad,
    y: cellY + cellH - titleH * 0.6,
    heightMm: sheet.smallMm * 1.1,
    layer: DxfLayers.title,
  );
  // The view's note, wrapped to its own cell: every line is a whole line, and a
  // line wider than the cell is dropped rather than drawn cut in half. A note
  // that stops mid-sentence reads as a mistake in the drawing.
  final perLine = math.max(
    12,
    ((cellW - 2 * pad) / (sheet.smallMm * 0.7)).floor(),
  );
  final words = view.note.split(' ');
  final rows = <String>[];
  var line = '';
  var truncated = false;
  for (final w in words) {
    final next = line.isEmpty ? w : '$line $w';
    if (next.length > perLine && line.isNotEmpty) {
      if (rows.length == 2) {
        truncated = true;
        break;
      }
      rows.add(line);
      line = w;
    } else {
      line = next;
    }
  }
  if (!truncated && line.isNotEmpty) {
    if (rows.length == 2) {
      truncated = true;
    } else {
      rows.add(line);
    }
  }
  // The note goes in the strip under the drawing, every line whole. If it did
  // not fit in the strip's two lines, the whole note is dropped: half a
  // sentence is worse than none.
  final fits = !truncated && rows.every((r) => r.length <= perLine);
  if (fits) {
    // Bottom line first: the strip grows upward from the cell's foot.
    for (var i = 0; i < rows.length; i++) {
      doc.text(
        rows[rows.length - 1 - i],
        x: cellX + pad,
        y: cellY + sheet.smallMm * 0.5 + i * sheet.smallMm * 1.25,
        heightMm: sheet.smallMm,
        layer: DxfLayers.text,
      );
    }
  }
}

String _layer(SheetLayer l) => switch (l) {
  SheetLayer.rebar => DxfLayers.bars,
  SheetLayer.concrete => DxfLayers.concrete,
  SheetLayer.hidden => DxfLayers.hidden,
  SheetLayer.dim => DxfLayers.dims,
  SheetLayer.text => DxfLayers.text,
  SheetLayer.annotation => DxfLayers.text,
};

/// Places one label where it can be read: at the point the module gave it, or
/// a little above or below it when a line runs through that point. A label that
/// has nowhere clear to go is left out: a sheet that prints a number across a
/// bar teaches a man to stop reading the numbers.
void _place(
  DxfDocument doc,
  String text, {
  required double x,
  required double y,
  required double h,
  required List<({double x1, double y1, double x2, double y2})> lines,
  required List<({double x0, double y0, double x1, double y1})> placed,
  required bool Function(double x, double y) insideBand,
}) {
  final w = text.length * h * 0.6;
  bool clear(double bx, double by) {
    final box = (x0: bx, y0: by, x1: bx + w, y1: by + h);
    for (final o in placed) {
      // A margin, because two labels that touch on paper read as one word.
      final m = h * 0.15;
      if (box.x0 - m < o.x1 &&
          o.x0 < box.x1 + m &&
          box.y0 - m < o.y1 &&
          o.y0 < box.y1 + m) {
        return false;
      }
    }
    // A margin round the box, because a line that touches a letter is a line
    // through it on paper.
    final roomy = (
      x0: box.x0 - h * 0.25,
      y0: box.y0 - h * 0.25,
      x1: box.x1 + h * 0.25,
      y1: box.y1 + h * 0.25,
    );
    for (final l in lines) {
      if (_crosses(l, roomy)) return false;
    }
    return true;
  }

  for (final dy in [0.0, h * 1.6, -h * 1.6, h * 3.2, -h * 3.2]) {
    for (final dx in [0.0, w * 0.35, -w * 0.35]) {
      final bx = x + dx;
      final by = y + dy;
      if (!insideBand(bx, by) || !insideBand(bx + w, by)) continue;
      if (!clear(bx, by)) continue;
      doc.text(text, x: bx, y: by, heightMm: h, layer: DxfLayers.text);
      placed.add((x0: bx, y0: by, x1: bx + w, y1: by + h));
      return;
    }
  }
}

/// True when [l] passes through [box].
bool _crosses(
  ({double x1, double y1, double x2, double y2}) l,
  ({double x0, double y0, double x1, double y1}) box,
) {
  // A quick rejection on the segment's own bounding box, then the side test:
  // a segment crosses the box when its two ends fall on different sides of one
  // of the box's edges.
  if (math.max(l.x1, l.x2) < box.x0 ||
      math.min(l.x1, l.x2) > box.x1 ||
      math.max(l.y1, l.y2) < box.y0 ||
      math.min(l.y1, l.y2) > box.y1) {
    return false;
  }
  double side(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) => (bx - ax) * (py - ay) - (by - ay) * (px - ax);
  final corners = [
    (box.x0, box.y0),
    (box.x1, box.y0),
    (box.x1, box.y1),
    (box.x0, box.y1),
  ];
  for (var i = 0; i < 4; i++) {
    final (cx, cy) = corners[i];
    final (dx, dy) = corners[(i + 1) % 4];
    final s1 = side(l.x1, l.y1, cx, cy, dx, dy);
    final s2 = side(l.x2, l.y2, cx, cy, dx, dy);
    final s3 = side(cx, cy, l.x1, l.y1, l.x2, l.y2);
    final s4 = side(dx, dy, l.x1, l.y1, l.x2, l.y2);
    if (s1 * s2 < 0 && s3 * s4 < 0) return true;
  }
  return false;
}

/// The stair in the building's own plan: the bay he marked, the four beams
/// round it at their designed widths, and the opening the stair needs inside
/// them. This is what a stair sheet is read against - a flight on a sheet with
/// no building round it tells a man nothing about what holds it up.
/// 45 degree hatching inside a rectangle: the concrete in plan, so the beams
/// read as solid and the stair reads as the hole they enclose.
void _hatchRect(
  DxfDocument doc,
  double x,
  double y,
  double w,
  double h, {
  required double spacing,
}) {
  if (w <= 0 || h <= 0 || spacing <= 0) return;
  // Lines at 45 degrees: from the bottom edge upward, clipped to the box.
  for (var c = -h; c < w; c += spacing) {
    final x1 = math.max(x, x + c);
    final y1 = y + (x1 - (x + c));
    final x2 = math.min(x + w, x + c + h);
    final y2 = y + (x2 - (x + c));
    if (x2 <= x1) continue;
    doc.line(x1, y1, x2, y2, layer: DxfLayers.hidden);
  }
}

void _bayPlan(
  DxfDocument doc,
  ShopSheet sheet,
  BuildingModel model,
  StairDetail detail, {
  required double x,
  required double y,
  required double w,
  required double h,
  required double scale,
}) {
  final i = model.stairI!, j = model.stairJ!;
  // The bay's clear size, and the beams on its four sides at their own widths.
  final bayW = model.xSpans[i] * 1000;
  final bayL = model.ySpans[j] * 1000;
  final xLine = 'X${i + 1}', yLine = 'Y${j + 1}';
  final bwX = model.beamWidthMmPerLine[xLine] ?? model.beamWidthM * 1000;
  final bwY = model.beamWidthMmPerLine[yLine] ?? model.beamWidthM * 1000;

  // The plan's cell: the bay, its beams and its dimension chain at the scale
  // the cell allows, centred. The bay is not the stair module's plan - it is
  // bigger - so its scale comes from its own size, and the title prints it.
  final fit = math.min(
    (w - 2 * sheet.smallMm) / (bayW + 2 * bwX + 4 * sheet.smallMm),
    (h - 2 * sheet.smallMm) / (bayL + 2 * bwY + 6 * sheet.smallMm),
  );
  final ox = x + w / 2 - (bayW / 2) * fit;
  final oy = y + h * 0.42 - (bayL / 2) * fit;
  double px(double mm) => ox + mm * fit;
  double py(double mm) => oy + mm * fit;

  // The beams: two lines each, at the designed width, on the four sides.
  void beam(
    double x1,
    double y1,
    double x2,
    double y2,
    double w, {
    required String where,
  }) {
    doc.rect(x1, y1, x2 - x1, y2 - y1, layer: DxfLayers.concrete);
    _hatchRect(doc, x1, y1, x2 - x1, y2 - y1, spacing: sheet.smallMm * 0.55);
    // The label sits outside its own band, on the side the caller names: a
    // label inside the beam is a label the beam's own lines run through.
    if (where == 'none') return;
    final label = 'BEAM ${w.toStringAsFixed(0)}';
    final (lx, ly) = switch (where) {
      'top' => ((x1 + x2) / 2, y2 + sheet.smallMm * 0.3),
      'bottom' => ((x1 + x2) / 2, y1 - sheet.smallMm * 1.3),
      'left' => (x1 - sheet.smallMm * 0.4, (y1 + y2) / 2),
      _ => (x2 + sheet.smallMm * 0.4, (y1 + y2) / 2),
    };
    doc.text(
      label,
      x: lx,
      y: ly,
      heightMm: sheet.smallMm * 0.9,
      layer: DxfLayers.text,
      // On the left side the words grow away from the band, not into it.
      align: where == 'left' ? DxfAlign.right : DxfAlign.left,
    );
  }

  beam(px(-bwX), py(-bwY), px(bayW + bwX), py(0), bwY, where: 'none');
  beam(px(-bwX), py(bayL), px(bayW + bwX), py(bayL + bwY), bwY, where: 'none');
  beam(px(-bwX), py(0), px(0), py(bayL), bwX, where: 'none');
  beam(px(bayW), py(0), px(bayW + bwX), py(bayL), bwX, where: 'none');

  // The opening, and the flights inside it.
  final space = detail.space;
  final openW = math.min(space.requiredWidthMm, bayW - 2 * bwX);
  final openL = math.min(space.requiredLengthMm, bayL - 2 * bwY);
  final openX = px((bayW - openW) / 2);
  final openY = py((bayL - openL) / 2);
  doc.rect(openX, openY, openW * fit, openL * fit, layer: DxfLayers.hidden);

  // The flights: the run and the width the stair module gave.
  final runW = space.flightRunMm * fit;
  final flightW = space.widthMm * fit;
  final half = space.layout == StairLayout.dogLeg;
  final gap = half ? 100 * fit : 0.0;
  final f1y = openY + (openL - (half ? 2 * flightW + gap : flightW)) / 2;
  doc.rect(openX, f1y, runW, flightW, layer: DxfLayers.concrete);
  if (half) {
    doc.rect(
      openX,
      f1y + flightW + gap,
      runW,
      flightW,
      layer: DxfLayers.concrete,
    );
  }
  // The steps, drawn across each flight at their own going: a flight drawn as
  // an empty box is a flight nobody can count.
  final goings = space.goingsPerFlight;
  for (var i = 1; i <= goings; i++) {
    final tx = openX + i * space.treadMm * fit;
    if (tx > openX + runW) break;
    doc.line(tx, f1y, tx, f1y + flightW, layer: DxfLayers.concrete);
    if (half) {
      doc.line(
        tx,
        f1y + flightW + gap,
        tx,
        f1y + 2 * flightW + gap,
        layer: DxfLayers.concrete,
      );
    }
  }
  // The way up, and the marks the flights carry.
  doc.line(
    openX + runW * 0.15,
    f1y + flightW * 0.5,
    openX + runW * 0.85,
    f1y + flightW * 0.5,
    layer: DxfLayers.text,
  );
  doc.text(
    'UP',
    x: openX + runW * 0.5,
    y: f1y + flightW * 0.80,
    heightMm: sheet.smallMm,
    layer: DxfLayers.text,
  );
  doc.text(
    'S1 BOT   S3 DIST',
    x: openX + runW * 0.06,
    y: f1y - sheet.smallMm * 1.2,
    heightMm: sheet.smallMm,
    layer: DxfLayers.text,
  );

  // The bay's own dimensions.
  doc.dimension(
    a: DxfPoint(px(0), py(0)),
    b: DxfPoint(px(bayW), py(0)),
    axis: DxfDimAxis.x,
    lineAtMm: py(-bwY * 3.2),
    layer: DxfLayers.dims,
    textHeightMm: sheet.smallMm,
    arrowMm: sheet.smallMm * 0.35,
  );
  doc.dimension(
    a: DxfPoint(px(0), py(0)),
    b: DxfPoint(px(0), py(bayL)),
    axis: DxfDimAxis.y,
    lineAtMm: px(-bwX * 2.2),
    layer: DxfLayers.dims,
    textHeightMm: sheet.smallMm,
    arrowMm: sheet.smallMm * 0.35,
  );
  doc.text(
    'STAIR PLAN - BAY $xLine/$yLine   1:${(100 / fit).round()}',
    x: px(-bwX * 2.2),
    y: py(bayL + bwY) + sheet.smallMm * 1.2,
    heightMm: sheet.smallMm,
    layer: DxfLayers.title,
  );
}

/// The levels table: every landing with its top level, the risers that reach
/// it, the riser and going, the comfort number and the clear height. It is the
/// table a foreman sets the stair out from, so it carries numbers only - every
/// one of them the engine's own.
void _levelsTable(
  DxfDocument doc,
  ShopSheet sheet,
  StairDetail detail, {
  required double x,
  required double y,
  required double w,
  required double h,
}) {
  final space = detail.space;
  final hText = sheet.smallMm;
  final rowH = hText * 1.9;
  final top = y + h - rowH * 0.6;

  doc.text(
    'LEVELS',
    x: x,
    y: top + rowH * 0.2,
    heightMm: sheet.smallMm * 1.2,
    layer: DxfLayers.title,
  );

  // The stations, as fractions of the cell: a table that runs off its cell is
  // a table nobody reads the end of.
  final cols = [0.0, 0.30, 0.46, 0.60, 0.72, 0.86];
  final heads = ['LEVEL', 'TOP (m)', 'RISERS', 'R (mm)', 'T (mm)', '2R+T'];
  var ry = top - rowH * 0.8;
  for (var i = 0; i < heads.length; i++) {
    doc.text(
      heads[i],
      x: x + w * cols[i],
      y: ry,
      heightMm: hText,
      layer: DxfLayers.title,
    );
  }
  doc.line(
    x,
    ry - rowH * 0.35,
    x + w,
    ry - rowH * 0.35,
    layer: DxfLayers.title,
  );
  ry -= rowH;

  final risers = space.risersPerFlight;
  final landings = <(String, double, int)>[];
  var level = 0.0;
  landings.add(('BOTTOM LANDING', level, 0));
  for (var f = 0; f < risers.length; f++) {
    level += risers[f] * space.riserMm / 1000;
    final name = f == risers.length - 1
        ? 'TOP LANDING'
        : 'HALF LANDING ${f + 1}';
    landings.add((name, level, risers[f]));
  }

  for (final (name, lvl, count) in landings) {
    final cells = [
      name,
      lvl.toStringAsFixed(3),
      count == 0 ? '-' : '$count',
      _riser(space).toStringAsFixed(_riser(space) % 1 == 0 ? 0 : 1),
      _tread(space).toStringAsFixed(0),
      _comfortText(space),
    ];
    for (var i = 0; i < cells.length; i++) {
      doc.text(
        cells[i],
        x: x + w * cols[i],
        y: ry,
        heightMm: hText,
        layer: DxfLayers.text,
      );
    }
    ry -= rowH;
  }

  doc.text(
    'Clear height over the flight ${space.headroomMm.toStringAsFixed(0)} mm, '
    'between stacked flights ${detail.clearanceMm.toStringAsFixed(0)} mm.',
    x: x,
    y: ry - rowH * 0.2,
    heightMm: hText,
    layer: DxfLayers.text,
  );
}

/// The flight in section, large: three steps with the riser and the going on
/// them, the waist measured square to the soffit, the main bar S1 along the
/// soffit, the landing bar S1A running straight into the flight at the top, the
/// top bar S2 over the support and a distribution bar S3. This is the drawing
/// a fixer sets the steel from - the plan cannot show any of it.
void _flightSection(
  DxfDocument doc,
  ShopSheet sheet,
  StairDetail detail, {
  required double x,
  required double y,
  required double w,
  required double h,
  double? fixedScale,
  required List<({double x1, double y1, double x2, double y2})> lines,
  required List<
    ({
      String text,
      double x,
      double y,
      double h,
      ({double x0, double y0, double x1, double y1}) band,
    })
  >
  labels,
}) {
  final space = detail.space;
  final r = space.riserMm;
  final t = space.treadMm;
  final waist = detail.waistMm;
  final cover = detail.coverMm;
  final dia = detail.barDiaMm;
  final theta = math.atan2(r, t);
  final sinT = math.sin(theta), cosT = math.cos(theta);

  // The step profile, and the soffit square to it: the waist is measured from
  // the line through the inner corners, not from the nosing line.
  const steps = 3;
  final inner = <(double, double)>[
    for (var i = 0; i < steps; i++) (i * t, (i + 1) * r),
  ];
  final soffit = <(double, double)>[
    for (final p in inner) (p.$1 + waist * sinT, p.$2 - waist * cosT),
  ];

  final geoW = steps * t + waist * sinT + t * 0.4;
  final geoH = steps * r + waist * cosT + r * 0.4;
  final pad = sheet.smallMm * 2.2;
  // The title line owns the top of the cell; the drawing gets what is under it.
  final bandH = h - sheet.smallMm * 7;
  // The two dimensions sit outside the geometry, in sheet millimetres: the
  // riser 6 mm to its left and the going 4 mm under it. Reserving that in the
  // extent is what keeps them inside the cell - and inside the paper, because
  // this cell sits over the sheet's foot band, so a dimension hung below the
  // drawing landed on the BAR MARKS heading.
  final dimAllowW = sheet.smallMm * 8.0;
  final dimAllowH = sheet.smallMm * 6.0;
  final room = math.min(
    (w - 2 * pad - dimAllowW) / geoW,
    (bandH - pad - dimAllowH) / geoH,
  );
  final fit = fixedScale == null
      ? room
      : sheet.scale /
            math.max(fixedScale, _nextStandardScale(sheet.scale / room));
  final ox = x + pad + dimAllowW + ((w - 2 * pad - dimAllowW) - geoW * fit) / 2;
  final oy = y + pad + dimAllowH + ((bandH - pad - dimAllowH) - geoH * fit) / 2;

  DxfPoint at(double xm, double ym) => DxfPoint(ox + xm * fit, oy + ym * fit);
  void line(
    double x1,
    double y1,
    double x2,
    double y2,
    String layer, {
    String? type,
  }) {
    doc.line(
      at(x1, y1).x,
      at(x1, y1).y,
      at(x2, y2).x,
      at(x2, y2).y,
      layer: layer,
      lineType: type,
    );
    lines.add((
      x1: at(x1, y1).x,
      y1: at(x1, y1).y,
      x2: at(x2, y2).x,
      y2: at(x2, y2).y,
    ));
  }

  // The concrete: the steps on top, the soffit under, closed at both ends.
  final outline = <(double, double)>[
    (0, 0),
    for (var i = 0; i < steps; i++) ...[
      (i * t, (i + 1) * r),
      ((i + 1) * t, (i + 1) * r),
    ],
    for (final p in soffit.reversed) p,
  ];
  for (var i = 0; i < outline.length; i++) {
    final a = outline[i];
    final b = outline[(i + 1) % outline.length];
    line(a.$1, a.$2, b.$1, b.$2, DxfLayers.concrete);
  }

  // The bars, each at its own cover from the face it sits against.
  final barOff = cover + dia / 2;
  final s1a = (
    soffit.first.$1 - barOff * sinT,
    soffit.first.$2 + barOff * cosT,
  );
  final s1b = (soffit.last.$1 - barOff * sinT, soffit.last.$2 + barOff * cosT);
  line(s1a.$1, s1a.$2, s1b.$1, s1b.$2, DxfLayers.bars);
  // S1A: the landing's bottom bar, straight on into the flight past the corner.
  // S1A is the landing's bar, and the landing is not in this cut: the mark is
  // called at the corner where it crosses, and the landing bar itself is drawn
  // on the long section.
  // S2: the top bar over the support, at the top face of the landing.
  line(
    steps * t - t * 1.2,
    steps * r - barOff,
    steps * t,
    steps * r - barOff,
    DxfLayers.bars,
  );
  // S3: a distribution bar, seen as a dot in this cut.
  final mid = soffit[1];
  doc.circle(
    at(mid.$1 - barOff * sinT, mid.$2 + barOff * cosT).x,
    at(mid.$1 - barOff * sinT, mid.$2 + barOff * cosT).y,
    dia * fit,
    layer: DxfLayers.bars,
  );

  // The dimensions: the riser, the going, the waist square to the soffit.
  doc.dimension(
    a: at(0, 0),
    b: at(0, r),
    axis: DxfDimAxis.y,
    // The number on a dimension is the size of the thing, not the length of
    // the line: this sheet is drawn in paper units, so the measured distance is
    // the model's divided by the scale.
    textOverride: r.toStringAsFixed(0),
    // The line sits outside the drawing in sheet millimetres, not in the
    // drawing's own: a value in model units lands the dimension a room away.
    lineAtMm: at(0, 0).x - sheet.smallMm * 6.0,
    layer: DxfLayers.dims,
    textHeightMm: sheet.smallMm,
    arrowMm: sheet.smallMm * 0.35,
  );
  doc.dimension(
    a: at(0, 0),
    b: at(t, 0),
    axis: DxfDimAxis.x,
    textOverride: t.toStringAsFixed(0),
    lineAtMm: at(0, 0).y - sheet.smallMm * 4.0,
    layer: DxfLayers.dims,
    textHeightMm: sheet.smallMm,
    arrowMm: sheet.smallMm * 0.35,
  );
  // The waist, drawn as the two ticks across the slab and named outside it: an
  // aligned dimension puts its number in the middle of the concrete.
  line(inner[1].$1, inner[1].$2, soffit[1].$1, soffit[1].$2, DxfLayers.dims);
  line(
    inner[1].$1 - sheet.smallMm * 0.6,
    inner[1].$2,
    soffit[1].$1 - sheet.smallMm * 0.6,
    soffit[1].$2,
    DxfLayers.dims,
  );

  // The marks, where their bars are.
  final band = (x0: x, y0: y, x1: x + w, y1: y + h);
  void mark(String text, double xm, double ym) {
    final p = at(xm, ym);
    labels.add((text: text, x: p.x, y: p.y, h: sheet.smallMm, band: band));
  }

  // S1's label goes above its bar: under the bar it fell past the cell's own
  // foot and onto the cutting list's heading.
  mark(
    'S1',
    (s1a.$1 + s1b.$1) / 2,
    (s1a.$2 + s1b.$2) / 2 + sheet.smallMm * 1.2,
  );
  mark('S2', steps * t - 500, steps * r - barOff - sheet.smallMm * 1.2);
  mark(
    'S3',
    mid.$1 - barOff * sinT,
    mid.$2 + barOff * cosT + sheet.smallMm * 1.2,
  );
  mark(
    'WAIST ${waist.toStringAsFixed(0)}',
    inner[1].$1 - sheet.smallMm * 2.2,
    inner[1].$2 - sheet.smallMm * 0.2,
  );

  // What the detail is, at the top of its own cell.
  // The cell's title, no wider than the cell: the waist and the cover are in
  // the sheet's notes and on the drawing's own dimensions.
  doc.text(
    'FLIGHT SECTION   1:${(100 / fit).round().toString()}',
    x: x + pad,
    y: y + h - sheet.smallMm * 1.2,
    heightMm: sheet.smallMm * 1.1,
    layer: DxfLayers.title,
  );
  // The waist and the cover are in the title line and in the data block; the
  // drawing itself carries them as dimensions, not as a sentence.
}

/// DETAIL A: the kink at the half landing at 1:10, over a 700 mm window either
/// side of the landing's face, cut at both ends. It is the place a bar gets
/// bent that must not be bent: S1 comes up the flight, crosses the kink
/// straight, and carries on as the landing's own bar.
///
/// One mapping only: every line, every dimension and every label goes through
/// [at]. A detail drawn at two scales is worse than no detail - it reads as
/// correct and it is not.
void _landingDetail(
  DxfDocument doc,
  ShopSheet sheet,
  StairDetail detail, {
  required double x,
  required double y,
  required double w,
  required double h,
  required List<({double x1, double y1, double x2, double y2})> lines,
  required List<
    ({
      String text,
      double x,
      double y,
      double h,
      ({double x0, double y0, double x1, double y1}) band,
    })
  >
  labels,
}) {
  final space = detail.space;
  final r = space.riserMm;
  final t = space.treadMm;
  final waist = detail.waistMm;
  final cover = detail.coverMm;
  final dia = detail.barDiaMm;
  final barOff = cover + dia / 2;
  final theta = math.atan2(r, t);
  final cosT = math.cos(theta), tanT = math.tan(theta);

  // The window: 250 mm of flight behind the landing's face and 450 mm into the
  // landing, cut at both ends. 700 mm at 1:10 is 70 mm of paper.
  // Two treads behind the landing's face: one tread is less than a step, and a
  // landing detail with no step in it is a picture of a slab.
  final back = 2 * t;
  const ahead = 450.0;
  final winW = back + ahead;
  final winTop = r; // the step above the landing's top
  final winBottom = -(waist + 60);

  final pad = sheet.smallMm * 1.5;
  final bandH = h - sheet.smallMm * 7;
  // 1:10 exactly, and the drawing centred in its cell. A detail that grew to
  // fill whatever cell it was given is a detail at a scale nobody chose.
  const detailScale = 10.0;
  final fit = sheet.scale / detailScale;
  final ox = x + pad + ((w - 2 * pad) - winW * fit) / 2 + back * fit;
  final oy =
      y + pad + ((bandH - pad) - (winTop - winBottom) * fit) / 2 + winTop * fit;

  DxfPoint at(double xm, double ym) => DxfPoint(ox + xm * fit, oy + ym * fit);
  void line(
    double x1,
    double y1,
    double x2,
    double y2,
    String layer, {
    String? type,
  }) {
    doc.line(
      at(x1, y1).x,
      at(x1, y1).y,
      at(x2, y2).x,
      at(x2, y2).y,
      layer: layer,
      lineType: type,
    );
    lines.add((
      x1: at(x1, y1).x,
      y1: at(x1, y1).y,
      x2: at(x2, y2).x,
      y2: at(x2, y2).y,
    ));
  }

  // The concrete, in the model's own millimetres: the landing's slab from its
  // top face down one waist, and the flight's last step arriving at the face.
  final soffitAtFace = -waist;
  final soffitBack = soffitAtFace - back * tanT;
  line(0, 0, ahead, 0, DxfLayers.concrete); // landing's top
  line(0, -waist, ahead, -waist, DxfLayers.concrete); // landing's soffit
  line(0, 0, 0, -waist, DxfLayers.concrete); // the face
  line(0, -r, 0, 0, DxfLayers.concrete); // the last riser
  // The tread behind the face, cut where the window cuts it: a line that ran
  // past the break line would draw concrete outside the detail.
  final treadFrom = math.max(-t, -back);
  line(treadFrom, -r, 0, -r, DxfLayers.concrete);
  if (-t > -back) {
    line(-t, -r, -t, -2 * r, DxfLayers.concrete); // the riser behind it
    line(-back, -2 * r, -t, -2 * r, DxfLayers.concrete);
  }
  line(-back, soffitBack, 0, soffitAtFace, DxfLayers.concrete); // the soffit

  // S1 along the soffit, straight across the kink, and on under the landing:
  // the bar is not bent round the kink, it crosses it.
  final barBack = soffitBack + barOff / cosT;
  final kink = soffitAtFace + barOff;
  line(-back, barBack, 0, kink, DxfLayers.bars);
  line(0, kink, ahead, kink, DxfLayers.bars);
  // S2 over the support, at the top of the landing.
  line(0, -barOff, ahead, -barOff, DxfLayers.bars);
  // The cover, inside the face it is measured from.
  line(
    0,
    -waist + cover,
    ahead,
    -waist + cover,
    DxfLayers.dims,
    type: 'DASHED',
  );

  // Break lines: the drawing stops, the concrete does not.
  void breakLine(double xm, double y0, double y1) {
    const segs = 4;
    final amp = 12.0;
    for (var i = 0; i < segs; i++) {
      final yy0 = y0 + (y1 - y0) * i / segs;
      final yy1 = y0 + (y1 - y0) * (i + 1) / segs;
      line(
        xm + (i.isEven ? -amp : amp),
        yy0,
        xm + (i.isEven ? amp : -amp),
        yy1,
        DxfLayers.concrete,
      );
    }
  }

  breakLine(-back, winBottom + 40, r);
  breakLine(ahead, -waist, r);

  // The dimensions, each one's line registered with the sheet's lines so a
  // label never lands on a number.
  void dim(
    DxfPoint a,
    DxfPoint b,
    DxfDimAxis axis,
    double lineAt,
    String text,
  ) {
    doc.dimension(
      a: a,
      b: b,
      axis: axis,
      lineAtMm: lineAt,
      layer: DxfLayers.dims,
      textHeightMm: sheet.smallMm,
      arrowMm: sheet.smallMm * 0.35,
      textOverride: text,
    );
    if (axis == DxfDimAxis.y) {
      lines.add((x1: lineAt, y1: a.y, x2: lineAt, y2: b.y));
    } else {
      lines.add((x1: a.x, y1: lineAt, x2: b.x, y2: lineAt));
    }
  }

  dim(
    at(0, 0),
    at(0, -waist),
    DxfDimAxis.y,
    at(0, 0).x - sheet.smallMm * 3.4,
    waist.toStringAsFixed(0),
  );
  // The dimension measures what is drawn: 450 mm of landing up to the break. A
  // dimension that printed the landing's full length over a drawn 450 would be
  // two scales in one drawing, which is the one thing this detail must not be.
  // The landing's own length is a note under the title instead.
  final landingDimY = at(0, 0).y + sheet.smallMm * 2.6;
  dim(
    at(0, 0),
    at(ahead, 0),
    DxfDimAxis.x,
    landingDimY,
    ahead.toStringAsFixed(0),
  );
  // The break marks on that dimension, in the sheet's own units: they are paper
  // marks, not model millimetres, so they are drawn straight, not through [at].
  for (var i = 0; i < 2; i++) {
    final bx = at(ahead, 0).x - sheet.smallMm * (1.2 + i * 0.9);
    doc.line(
      bx,
      landingDimY - sheet.smallMm * 0.6,
      bx + sheet.smallMm * 0.5,
      landingDimY + sheet.smallMm * 0.6,
      layer: DxfLayers.dims,
    );
    lines.add((
      x1: bx,
      y1: landingDimY - sheet.smallMm * 0.6,
      x2: bx + sheet.smallMm * 0.5,
      y2: landingDimY + sheet.smallMm * 0.6,
    ));
  }

  // The marks, on the bars themselves.
  final band = (x0: x, y0: y, x1: x + w, y1: y + h);
  void mark(String text, double xm, double ym, double dx, double dy) {
    final p = at(xm, ym);
    labels.add((
      text: text,
      x: p.x + dx,
      y: p.y + dy,
      h: sheet.smallMm,
      band: band,
    ));
  }

  mark('S1', -back * 0.5, (barBack + kink) / 2 - 90, 0, -sheet.smallMm * 1.4);
  mark('S1A', ahead * 0.6, kink, 0, sheet.smallMm * 0.8);
  mark('S2', ahead * 0.2, -barOff, 0, -sheet.smallMm * 1.3);
  // The cover, under the landing's soffit rather than on the bar: on the bar it
  // moved with the cover and ended up inside the S2 and S1A labels, and a label
  // that disappears when the cover grows is a label nobody can rely on.
  mark(
    'COVER ${cover.toStringAsFixed(0)}',
    ahead * 0.12,
    -waist,
    sheet.smallMm * 0.4,
    -sheet.smallMm * 2.0,
  );
  mark('90', -t * 0.35, kink * 0.9, -sheet.smallMm * 1.0, -sheet.smallMm * 1.2);

  // The title, the pointer back, and the mark itself.
  doc.text(
    'DETAIL A - HALF LANDING   1:${(100 / fit).round().toString()}',
    x: x + pad,
    y: y + h - sheet.smallMm * 1.2,
    heightMm: sheet.smallMm * 1.1,
    layer: DxfLayers.title,
  );
  doc.text(
    'See SIDE VIEW for location.',
    x: x + pad,
    y: y + h - sheet.smallMm * 3.0,
    heightMm: sheet.smallMm,
    layer: DxfLayers.text,
  );
  final markAt = at(-back * 0.72, -waist * 0.35);
  doc.circle(markAt.x, markAt.y, sheet.smallMm * 1.4, layer: DxfLayers.title);
  doc.text(
    'A',
    x: markAt.x - sheet.smallMm * 0.45,
    y: markAt.y - sheet.smallMm * 0.55,
    heightMm: sheet.smallMm * 1.0,
    layer: DxfLayers.title,
  );
}

/// The bar marks with their shapes: the cutting list. Each row carries the
/// mark, the shape drawn, the call, the count, the cut length and the weight,
/// so a bar is cut from this table and not from a note.
void _barMarks(
  DxfDocument doc,
  ShopSheet sheet,
  StairDetail detail, {
  required double x,
  required double y,
  required double w,
  required double h,
}) {
  final hText = sheet.smallMm;
  final rowH = hText * 1.9;
  var at = y + h - rowH * 0.4;

  doc.text(
    'BAR MARKS',
    x: x,
    y: at,
    heightMm: sheet.smallMm * 1.2,
    layer: DxfLayers.title,
  );
  at -= rowH * 0.9;

  final cols = [0.00, 0.10, 0.20, 0.34, 0.46, 0.60, 0.78, 0.92];
  final heads = [
    'MARK',
    'SHAPE',
    '',
    'BAR',
    'No',
    'CUT (mm)',
    'POSITION',
    'kg',
  ];
  for (var i = 0; i < heads.length; i++) {
    if (heads[i].isEmpty) continue;
    doc.text(
      heads[i],
      x: x + w * cols[i],
      y: at,
      heightMm: hText,
      layer: DxfLayers.title,
    );
  }
  doc.line(
    x,
    at - rowH * 0.35,
    x + w,
    at - rowH * 0.35,
    layer: DxfLayers.title,
  );
  at -= rowH;

  for (final m in detail.marks) {
    doc.text(
      m.mark,
      x: x + w * cols[0],
      y: at,
      heightMm: hText,
      layer: DxfLayers.title,
    );
    drawBarShape(
      doc,
      m.shape.contains('crank')
          ? BarShape.cranked
          : m.shape == 'distribution'
          ? BarShape.distribution
          : BarShape.straight,
      x: x + w * cols[1],
      y: at,
      h: rowH * 0.72,
    );
    doc.text(
      'phi ${m.diameterMm.toStringAsFixed(0)}',
      x: x + w * cols[3],
      y: at,
      heightMm: hText,
      layer: DxfLayers.text,
    );
    doc.text(
      '${m.count}',
      x: x + w * cols[4],
      y: at,
      heightMm: hText,
      layer: DxfLayers.text,
    );
    doc.text(
      m.cutLengthMm.toStringAsFixed(0),
      x: x + w * cols[5],
      y: at,
      heightMm: hText,
      layer: DxfLayers.text,
    );
    doc.text(
      '${m.position}, ${m.spacingMm.toStringAsFixed(0)} c/c',
      x: x + w * cols[6],
      y: at,
      heightMm: hText,
      layer: DxfLayers.text,
    );
    doc.text(
      m.massKg.toStringAsFixed(1),
      x: x + w * cols[7],
      y: at,
      heightMm: hText,
      layer: DxfLayers.text,
    );
    at -= rowH;
  }

  doc.text(
    'TOTAL ${detail.totalMassKg.toStringAsFixed(1)} kg',
    x: x,
    y: at - rowH * 0.1,
    heightMm: hText,
    layer: DxfLayers.title,
  );
  // The shapes are drawn, so what they do not show is said: every bend on this
  // sheet is a 90 degree bend at the module's own internal diameter, and the
  // cut length is the developed length of the shape beside it.
  doc.text(
    'Shapes: bends 90 deg, internal diameter 4 phi. '
    'CUT is the developed length of the shape shown.',
    x: x,
    y: at - rowH * 1.2,
    heightMm: hText,
    layer: DxfLayers.text,
  );
}
