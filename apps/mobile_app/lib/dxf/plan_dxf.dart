// The plan sheet: the drawing on the sheet, as a DXF in millimetres.
//
// What it is: the walls as they are drawn (two faces and their ends, at their
// own thickness), the columns as their own squares, the holes as the box they
// cut with a cross through it, the overall dimensions of what is drawn, and a
// title strip that says which floor and which project.
//
// What it is not: a design. The sheet carries no steel, no bar call and no
// verdict, because the plan does not decide any of those - the member screens
// do, and their own sheets print them. A plan that guessed a bar call would be
// a drawing a fixer could build from, and it would not be the design.
//
// The drawing's own metres become millimetres, and its Y is turned over: on the
// screen y grows downward, and in a drawing it grows up. Without the flip the
// sheet is a mirror of the plan, and a mirror is the one error a drawing must
// never make.

import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../plan_editor/plan_doc.dart';
import '../plan_editor/plan_axes.dart';
import '../plan_editor/plan_joints.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

class PlanDxf {
  const PlanDxf({
    required this.doc,
    required this.projectName,
    this.level = 0,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
    this.gridStepM = 0.25,
  });

  final PlanDoc doc;
  final String projectName;

  /// The storey this sheet is: one floor per sheet, the way the editor draws
  /// one floor at a time.
  final int level;

  final String revision;
  final DateTime? date;
  final bool isDemo;

  /// The drawing's grid, in metres. The axes are the grid lines a member lies
  /// along, so the file needs the same step the sheet was drawn on.
  final double gridStepM;

  static const double _mm = 1000;

  DxfDocument build() {
    final sheet = DxfDocument(title: 'Plan, level ${level + 1}');
    addElementLayers(sheet);
    sheet.layer('OPENING', 8, lineType: 'DASHED', lineWeightMm: 0.18);

    final walls = doc.walls.where((w) => (w.level ?? 0) == level).toList();
    final columns = doc.columns.where((c) => (c.level ?? 0) == level).toList();
    final holes = doc.openings.where((o) => (o.level ?? 0) == level).toList();

    // The drawing is placed so its own bottom-left corner is at the origin:
    // a sheet whose geometry sits at (-4000, -3000) opens off screen.
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    void take(Offset p) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }

    for (final w in walls) {
      take(w.a);
      take(w.b);
    }
    for (final c in columns) {
      take(c.at - Offset(c.sizeM / 2, c.sizeM / 2));
      take(c.at + Offset(c.sizeM / 2, c.sizeM / 2));
    }
    for (final o in holes) {
      take(o.a);
      take(o.b);
    }
    if (!minX.isFinite) {
      // An empty floor still produces a file: a sheet with a title and nothing
      // on it is honest, and an export that refuses is a button that fails.
      minX = 0;
      maxX = 0;
      minY = 0;
      maxY = 0;
    }

    // The axes are the grid lines the drawing stands on, read off the members
    // themselves. They reach past the last wall, so the sheet is laid out to
    // hold them: a line that ends at the wall it belongs to is a line the
    // reader has to find the end of.
    // The building's own extent, before the axes reach past it: the two
    // numbers that set the building out are the building's, not the sheet's.
    final memberMinX = minX, memberMaxX = maxX;
    final memberMinY = minY, memberMaxY = maxY;
    final axes = PlanAxes.of(doc, gridStepM: gridStepM);
    final box = PlanAxes.extent(
      axes,
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
    );
    minX = box.minX;
    minY = box.minY;
    maxX = box.maxX;
    maxY = box.maxY;

    double x(double modelX) => (modelX - minX) * _mm;
    // The flip: the screen's y grows down, the drawing's grows up.
    double y(double modelY) => (maxY - modelY) * _mm;

    for (final w in walls) {
      _wall(sheet, w, x, y);
    }
    for (final c in columns) {
      _column(sheet, c, x, y);
    }
    for (final o in holes) {
      _hole(sheet, o, x, y);
    }

    _axes(
      sheet,
      axes,
      x,
      y,
      sheetWidthMm: (maxX - minX) * _mm,
      sheetHeightMm: (maxY - minY) * _mm,
    );

    final w = (memberMaxX - memberMinX) * _mm;
    final h = (memberMaxY - memberMinY) * _mm;
    final w0 = x(memberMinX), h0 = y(memberMaxY), h1 = y(memberMinY);
    // The two numbers that set the building out, outside the drawing: a
    // dimension that crosses the plan is a line through the picture.
    if (w > 0) {
      sheet.dimension(
        a: DxfPoint(w0, 0),
        b: DxfPoint(w0 + w, 0),
        axis: DxfDimAxis.x,
        lineAtMm: -900,
        layer: DxfLayers.dims,
        textHeightMm: 90,
        arrowMm: 45,
      );
    }
    if (h > 0) {
      sheet.dimension(
        a: DxfPoint(0, h0),
        b: DxfPoint(0, h1),
        axis: DxfDimAxis.y,
        lineAtMm: -900,
        layer: DxfLayers.dims,
        textHeightMm: 90,
        arrowMm: 45,
      );
    }

    _title(sheet, width: math.max(w0 + w, 4000), footY: -2600);
    return sheet;
  }

  /// One wall, as the two faces and the two ends at its own thickness.
  void _wall(
    DxfDocument sheet,
    PlanRun w,
    double Function(double) x,
    double Function(double) y,
  ) {
    // The drawn outline is the wall after its joints, so the corner in the
    // file is one body and not two boxes crossing.
    final ends = PlanJoints.of(doc, w);
    final a = ends.a, b = ends.b;
    final len = (b - a).distance;
    if (len < 1e-6) return;
    // The unit normal, so the face is the wall's own thickness on both sides of
    // the line the user drew.
    final nx = -(b.dy - a.dy) / len * w.thicknessM / 2;
    final ny = (b.dx - a.dx) / len * w.thicknessM / 2;
    final p1 = Offset(a.dx + nx, a.dy + ny);
    final p2 = Offset(b.dx + nx, b.dy + ny);
    final p3 = Offset(b.dx - nx, b.dy - ny);
    final p4 = Offset(a.dx - nx, a.dy - ny);
    sheet.polyline(
      [
        DxfPoint(x(p1.dx), y(p1.dy)),
        DxfPoint(x(p2.dx), y(p2.dy)),
        DxfPoint(x(p3.dx), y(p3.dy)),
        DxfPoint(x(p4.dx), y(p4.dy)),
      ],
      layer: DxfLayers.concrete,
      closed: true,
    );
    // Its own length, above it: the number a fixer sets out from.
    sheet.text(
      _mmText(w.lengthM),
      x: (x(a.dx) + x(b.dx)) / 2,
      y: (y(a.dy) + y(b.dy)) / 2 + 180,
      heightMm: 90,
      layer: DxfLayers.dims,
      align: DxfAlign.centre,
    );
  }

  void _column(
    DxfDocument sheet,
    PlanColumn c,
    double Function(double) x,
    double Function(double) y,
  ) {
    final s = c.sizeM;
    sheet.rect(
      x(c.at.dx - s / 2),
      y(c.at.dy + s / 2),
      s * _mm,
      s * _mm,
      layer: DxfLayers.column,
    );
    sheet.text(
      c.id,
      x: x(c.at.dx),
      y: y(c.at.dy) - 60,
      heightMm: 90,
      layer: DxfLayers.text,
      align: DxfAlign.centre,
    );
  }

  /// A hole: the box it cuts, crossed, because a bare rectangle on a plan is a
  /// shaft and a crossed one is a hole.
  void _hole(
    DxfDocument sheet,
    PlanOpening o,
    double Function(double) x,
    double Function(double) y,
  ) {
    final b = o.box;
    final l = x(b.minX), r = x(b.maxX);
    final t = y(b.minY), bo = y(b.maxY);
    sheet.polyline(
      [DxfPoint(l, bo), DxfPoint(r, bo), DxfPoint(r, t), DxfPoint(l, t)],
      layer: 'OPENING',
      closed: true,
    );
    sheet.line(l, bo, r, t, layer: 'OPENING');
    sheet.line(l, t, r, bo, layer: 'OPENING');
  }

  /// The set-out grid: one line across the sheet per axis, and its name in a
  /// bubble at the edge. The bubble sits inside the overshoot, so nothing on
  /// the sheet is at a negative coordinate and the file opens where it should.
  void _axes(
    DxfDocument sheet,
    PlanAxes axes,
    double Function(double) x,
    double Function(double) y, {
    required double sheetWidthMm,
    required double sheetHeightMm,
  }) {
    if (axes.isEmpty) return;
    sheet.layer('AXES', 4, lineWeightMm: 0.13);
    const bubbleMm = 250.0;
    const insetMm = 320.0;
    for (final a in axes.vertical) {
      final sx = x(a.at);
      sheet.line(sx, 0, sx, sheetHeightMm, layer: 'AXES');
      final cy = insetMm;
      sheet.circle(sx, cy, bubbleMm, layer: 'AXES');
      sheet.text(
        a.label,
        x: sx,
        y: cy - 45,
        heightMm: 90,
        layer: 'AXES',
        align: DxfAlign.centre,
      );
    }
    for (final a in axes.horizontal) {
      final sy = y(a.at);
      sheet.line(0, sy, sheetWidthMm, sy, layer: 'AXES');
      final cx = insetMm;
      sheet.circle(cx, sy, bubbleMm, layer: 'AXES');
      sheet.text(
        a.label,
        x: cx,
        y: sy - 45,
        heightMm: 90,
        layer: 'AXES',
        align: DxfAlign.centre,
      );
    }
  }

  void _title(
    DxfDocument sheet, {
    required double width,
    required double footY,
  }) {
    final d = date ?? DateTime.now();
    final stamp =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    sheet.line(0, footY, math.max(width, 6000), footY, layer: DxfLayers.title);
    sheet.text(
      'PLAN · LEVEL ${level + 1}',
      x: 0,
      y: footY + 220,
      heightMm: 140,
      layer: DxfLayers.title,
    );
    sheet.text(
      '$projectName${isDemo ? ' (demo)' : ''} · rev $revision · $stamp',
      x: 0,
      y: footY + 60,
      heightMm: 80,
      layer: DxfLayers.title,
    );
    sheet.text(
      'All dimensions in mm · drawn from the sheet, not from a design',
      x: 0,
      y: footY - 140,
      heightMm: 70,
      layer: DxfLayers.text,
    );
    sheet.text(
      '${kAppName} · plan sheet',
      x: math.max(width, 6000),
      y: footY + 220,
      heightMm: 80,
      layer: DxfLayers.title,
      align: DxfAlign.right,
    );
  }

  static String _mmText(double metres) => (metres * 1000).round().toString();
}
