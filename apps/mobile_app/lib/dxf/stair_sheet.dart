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

import '../stair_detailing.dart';
import '../stair_drawings.dart';
import 'column_dxf.dart' show DxfLayers;
import 'dxf_document.dart';
import 'shop_sheet.dart';

/// The stair sheet: plan, side view, elevation and section on one A3, with the
/// module's bar marks in the sheet's schedule.
DxfDocument stairSheetDxf({
  required StairDetail detail,
  required String projectName,
  required String levelNote,
  required String coverNote,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final space = detail.space;
  final arrangement = switch (space.flights) {
    1 => 'ONE FLIGHT',
    2 => 'TWO FLIGHTS',
    _ => 'THREE FLIGHTS',
  };

  final rows = [
    for (final m in detail.marks)
      BarRow(
        mark: m.mark,
        diaMm: m.diameterMm,
        count: m.count,
        spacingMm: m.spacingMm,
        lengthMm: m.cutLengthMm,
        purpose: '${m.role} - ${m.position}, ${m.shape}',
      ),
  ];

  final sheet = ShopSheet(
    projectName: projectName,
    number: 'S-09',
    title: 'STAIR DETAILS',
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
      '$arrangement: ${space.totalRisers} risers of ${space.riserMm.round()} mm, '
          'going ${space.treadMm.round()} mm, 2R + T = '
          '${space.comfortMm.round()} mm, slope '
          '${space.slopeDeg.toStringAsFixed(1)} deg.',
      'Waist ${detail.waistMm.round()} mm, cover ${detail.coverMm.round()} mm, '
          'L_d = ${detail.ldMm.round()} mm, steel '
          '${detail.totalMassKg.round()} kg.',
      'Clear height between a flight and the flight over it: '
          '${detail.clearanceMm.round()} mm.',
    ],
  );

  final notes = 4;
  _views(
    doc,
    sheet,
    StairDrawing.sheets(detail),
    sheet.drawingAreaFor(rows.length, noteCount: notes),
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
  ({double x0, double y0, double x1, double y1}) area,
) {
  final half = (area.x1 - area.x0) / 2;
  final topH = (area.y1 - area.y0) * 0.52;
  final narrow = (area.x1 - area.x0) * 0.24;
  final cells = [
    (sheets.plan, area.x0, area.y0 + topH, half, area.y1 - (area.y0 + topH)),
    (sheets.side, area.x0 + half, area.y0 + topH, half, area.y1 - (area.y0 + topH)),
    (sheets.elevation, area.x0, area.y0, narrow, topH),
    (sheets.section, area.x0 + narrow, area.y0, area.x1 - (area.x0 + narrow), topH),
  ];

  for (final (view, cx, cy, cellW, cellH) in cells) {
    _view(doc, sheet, view, cx, cy, cellW, cellH);
  }
}

/// One view in its cell: its geometry at one scale, its own dimensions and
/// labels, and its name, scale and note in the cell's strips.
void _view(
  DxfDocument doc,
  ShopSheet sheet,
  StairView view,
  double cellX,
  double cellY,
  double cellW,
  double cellH,
) {
  final pad = sheet.smallMm * 2.0;
  final titleH = sheet.smallMm * 2.4;
  final noteH = sheet.smallMm * 2.0;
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
  if (!minX.isFinite) {
    minX = 0;
    maxX = 1;
    minY = 0;
    maxY = 1;
  }
  final geoW = math.max(maxX - minX, 1);
  final geoH = math.max(maxY - minY, 1);
  final fit = math.min(areaW / geoW, areaH / geoH);

  DxfPoint at(SheetPoint p) => DxfPoint(
    left + (p.x - minX) * fit,
    bottom + (p.y - minY) * fit,
  );

  // Everything drawn in this cell, kept so a label can be placed where it is
  // read: a label printed across a bar is a label a man reads twice and trusts
  // once.
  final lines = <({double x1, double y1, double x2, double y2})>[];
  final placed = <({double x0, double y0, double x1, double y1})>[];
  bool insideBand(double x, double y) =>
      x >= cellX + pad * 0.5 &&
      x <= cellX + cellW - pad * 0.5 &&
      y >= cellY + noteH &&
      y <= cellY + cellH - titleH;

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
    lines.add((
      x1: at(s.a).x,
      y1: at(s.a).y,
      x2: at(s.b).x,
      y2: at(s.b).y,
    ));
  }

  // The dimensions: the measured line, offset to the side the view asked for,
  // with the module's own number on it.
  final dimH = sheet.smallMm * 0.7;
  final dimLabels = <({String text, double x, double y})>[];
  for (final d in view.dims) {
    final a = at(d.a), b = at(d.b);
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) continue;
    final nx = -dy / len * d.offset * fit;
    final ny = dx / len * d.offset * fit;
    if (!insideBand(a.x + nx, a.y + ny) ||
        !insideBand(b.x + nx, b.y + ny)) {
      continue;
    }
    doc.line(
      a.x + nx,
      a.y + ny,
      b.x + nx,
      b.y + ny,
      layer: DxfLayers.dims,
    );
    // The number is placed after every dimension line is drawn, so a number
    // cannot be put where a line drawn later will cross it.
    dimLabels.add((
      text: d.text,
      x: (a.x + b.x) / 2 + nx,
      y: (a.y + b.y) / 2 + ny + dimH * 0.4,
    ));
    lines.add((
      x1: a.x + nx,
      y1: a.y + ny,
      x2: b.x + nx,
      y2: b.y + ny,
    ));
  }

  for (final l in dimLabels) {
    _place(
      doc,
      l.text,
      x: l.x,
      y: l.y,
      h: dimH,
      lines: lines,
      placed: placed,
      insideBand: insideBand,
    );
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
      doc.text(
        a.label,
        x: to.x + sheet.smallMm * 0.3,
        y: to.y + sheet.smallMm * 0.3,
        heightMm: sheet.smallMm * 0.7,
        layer: DxfLayers.text,
      );
    }
  }

  // The labels, at a size that can be read on paper: never below the sheet's
  // own small text, never above twice it. Each is placed where nothing already
  // drawn runs through it; one that cannot be placed is left out rather than
  // printed across a bar.
  for (final t in view.texts) {
    final p = at(t.at);
    final h = math.max(
      sheet.smallMm * 0.8,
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
    _place(
      doc,
      t.text,
      x: x,
      y: p.y,
      h: h,
      lines: lines,
      placed: placed,
      insideBand: insideBand,
    );
  }

  // The cell's own strips: the view's name and its printed scale above, its
  // note under it.
  doc.text(
    '${view.title}    1:${(100 / fit).round()}',
    x: cellX + pad,
    y: cellY + cellH - titleH * 0.7,
    heightMm: sheet.smallMm * 1.1,
    layer: DxfLayers.title,
  );
  doc.text(
    view.note,
    x: cellX + pad,
    y: cellY + noteH * 0.45,
    heightMm: sheet.smallMm * 0.7,
    layer: DxfLayers.text,
  );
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
      if (box.x0 < o.x1 && o.x0 < box.x1 && box.y0 < o.y1 && o.y0 < box.y1) {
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
  double side(double px, double py, double ax, double ay, double bx, double by) =>
      (bx - ax) * (py - ay) - (by - ay) * (px - ax);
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
