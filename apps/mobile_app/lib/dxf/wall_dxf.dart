// One wall as a drawing: the elevation, the plan and the numbers the design
// carries.
//
// What the design has and what it does not, stated on the sheet:
//   * It has the wall's thickness, length and height, the slenderness check, the
//     moment path and the steel each face needs, as an area per metre.
//   * It has no bar size and no spacing per face: the engine states the area, and
//     a drawing that chose phi 10 @ 200 would be choosing a bar the design never
//     made. The elevation therefore shows the wall, its dimensions and its steel
//     requirement, and the note says the bar call is not the app's to make.
//
// The elevation's hatch lines are the steel requirement drawn as a grid at the
// spacing that requirement implies for a 10 mm bar, labelled as such: a picture
// of the steel, not a bar call.

import '../wall_engine.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

class WallDxf {
  const WallDxf({
    required this.wall,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final WallDesign wall;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Wall ${wall.input.id}');
    addElementLayers(doc);

    // The wall's own numbers, in millimetres: t, length and height are already
    // the drawing's unit, and multiplying them again drew a three-kilometre wall.
    final t = wall.input.t ?? 200;
    final l = wall.input.length ?? 4000;
    final h = wall.input.height ?? 3000;

    _elevation(doc, l: l, h: h);
    // The plan under the elevation, then the numbers under the plan, then the
    // strip: one column, read downwards, the way a wall sheet is read.
    const planY = -1400.0;
    _plan(doc, t: t, l: l, y: planY);
    _labels(doc, x: 0, y: planY - t - 700, t: t, l: l, h: h);
    _title(doc, width: l + 1200, footY: planY - t - 3600);
    return doc;
  }

  /// The wall seen from its face: outline, the steel requirement as a grid, and
  /// the two dimensions.
  void _elevation(DxfDocument doc, {required double l, required double h}) {
    doc.text(
      'ELEVATION',
      x: 0,
      y: h + 320,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(0, 0, l, h, layer: DxfLayers.concrete);

    // No steel grid is drawn. The engine states an area per face and chooses no
    // bar, so a grid at a spacing this drawing worked out would be a bar call
    // the design never made - and a 75 mm grid over a four-metre wall is a black
    // rectangle, not a drawing. The requirement is printed beside the wall.

    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(l, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, h),
      axis: DxfDimAxis.y,
      lineAtMm: -320,
      layer: DxfLayers.dims,
    );
  }

  /// The wall in plan: its thickness and its length, with the two faces named.
  void _plan(
    DxfDocument doc, {
    required double t,
    required double l,
    required double y,
  }) {
    doc.text(
      'PLAN',
      x: 0,
      y: y + t + 320,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(0, y, l, t, layer: DxfLayers.concrete);
    doc.dimension(
      a: DxfPoint(0, y),
      b: DxfPoint(0, y + t),
      axis: DxfDimAxis.y,
      lineAtMm: -320,
      layer: DxfLayers.dims,
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double t,
    required double l,
    required double h,
  }) {
    var at = y;
    void row(String s, {double size = 120}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row(
      '${wall.input.id}   ${_whole(l)} x ${_whole(h)} x ${_whole(t)}',
      size: 200,
    );
    row(
      'As per face: ${wall.asPerFace == null ? 'not computed' : '${_whole(wall.asPerFace!)} mm2/m'}',
    );
    row(
      'As provided: ${wall.asProvided == null ? 'none' : '${_whole(wall.asProvided!)} mm2/m'}',
    );
    row(
      'As min: ${wall.asMinTotalMm2 == null ? 'not computed' : '${_whole(wall.asMinTotalMm2!)} mm2/m'}',
    );
    row('Slenderness: ${wall.slendernessCheck}');
    row(
      'STEEL: the engine states the area per face and chooses no diameter or',
      size: 90,
    );
    row('spacing, so no bar is drawn here until it does.', size: 90);
  }

  void _title(DxfDocument doc, {required double width, required double footY}) {
    final y = footY;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'WALL ${wall.input.id}   ELEVATION AND PLAN   (mm)',
      x: 0,
      y: y - 300,
      heightMm: 150,
      layer: DxfLayers.title,
    );
    doc.text(
      'Project: $projectName',
      x: 0,
      y: y - 480,
      heightMm: 90,
      layer: DxfLayers.title,
    );
    final d = date;
    final stamp = d == null
        ? ''
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
              '${d.day.toString().padLeft(2, '0')}';
    doc.text(
      'Rev $revision   $stamp',
      x: 0,
      y: y - 620,
      heightMm: 75,
      layer: DxfLayers.title,
    );
    doc.text(
      'ECP 203-2025   $kAppName',
      x: 0,
      y: y - 740,
      heightMm: 75,
      layer: DxfLayers.title,
    );
  }
}

String _whole(double v) => v.toStringAsFixed(0);
