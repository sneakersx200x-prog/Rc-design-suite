// One beam line as a shop drawing: the elevation and the section, in
// millimetres, from the design the beam screen is showing.
//
// The bars are the layout the beam sheet states: two in the bottom, two in the
// top. The engine sizes the steel as an area (As) and does not choose a bar
// count, so the drawing prints the areas and draws the two-and-two layout
// rather than inventing a count that would look more finished than the design
// is. That is the same rule the PDF sheet follows.
//
// The links are drawn at the design's own spacing across the span, and the
// spacing is dimensioned and named, so a fixer reads the number from the same
// place the design printed it.

import '../bar_schedules.dart';
import '../beam_design.dart';
import '../building_model.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

/// A beam sheet: the elevation above, the section beside it, the member's own
/// numbers under it, and a title strip at the foot.
class BeamDxf {
  const BeamDxf({
    required this.line,
    required this.design,
    required this.inputs,
    required this.projectName,
    required this.calls,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
    this.textScale = 1.0,
    this.drawText = true,
    this.dimTextMm = 75,
  });

  final BeamLine line;
  final BeamDesign design;
  final BeamDesignInputs inputs;
  final String projectName;

  /// The bars, as the bar schedule prints them. The drawing does not work out
  /// its own call: one member, one call, and the table is where it is decided.
  final DrawnCalls calls;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  /// Grows the words and the room they take together. Every gap that exists to
  /// separate two lines is a multiple of the text size, not a fixed number of
  /// millimetres: a drawing whose words are enlarged into fixed gaps is a
  /// drawing whose lines run into each other.
  final double textScale;

  /// When false the drawing is its geometry only: no labels, no title block.
  /// The sheet that places it writes the words at its own size, so a beam on an
  /// A3 prints its numbers at 2.5 mm instead of at whatever the drawing's scale
  /// happens to leave.
  final bool drawText;

  /// The dimension numbers' height, in the drawing's own units. The sheet sets
  /// it from the scale it will print at.
  final double dimTextMm;

  /// A length that exists to hold a word: it grows with the words.
  double _t(double mm) => mm * textScale;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Beam ${line.name}');
    addElementLayers(doc);

    final b = design.widthMm;
    final h = design.depthMm;
    final span = (line.beams.first.spanM * 1000).roundToDouble();

    _elevation(doc, length: span, depth: h);
    final sectionX = span + 1200;
    _section(doc, x: sectionX, y: 0, b: b, h: h);
    if (drawText) {
      _labels(doc, x: sectionX, y: 0, b: b, h: h);
      _title(doc, width: sectionX + b + 900);
    }

    return doc;
  }

  /// The beam seen from the side: its two faces, the top and bottom bars, the
  /// links across the span, and the span dimension.
  void _elevation(
    DxfDocument doc, {
    required double length,
    required double depth,
  }) {
    if (drawText) {
      doc.text(
        'ELEVATION',
        x: 0,
        y: depth + _t(320),
        heightMm: _t(120),
        layer: DxfLayers.text,
      );
    }
    doc.line(0, 0, length, 0, layer: DxfLayers.concrete);
    doc.line(0, depth, length, depth, layer: DxfLayers.concrete);
    doc.line(0, 0, 0, depth, layer: DxfLayers.concrete);
    doc.line(length, 0, length, depth, layer: DxfLayers.concrete);

    // The bars: the centres the section uses, carried along the span.
    final inset = inputs.coverMm + design.stirrupBarMm;
    final topBarY = depth - inset - inputs.topBarMm / 2;
    final bottomBarY = inset + inputs.bottomBarMm / 2;
    for (final y in [topBarY, bottomBarY]) {
      doc.line(0, y, length, y, layer: DxfLayers.bars);
    }
    // The two bars of each row, seen from the side as two lines: the near bar
    // and the far one, so the row reads as two.
    for (final y in [topBarY, bottomBarY]) {
      doc.line(0, y - 0.1, length, y - 0.1, layer: DxfLayers.bars);
    }
    // The links: a vertical line at every spacing across the span, and the
    // first and last at the ends.
    final spacing = design.stirrupSpacingMm;
    if (spacing > 0) {
      doc.line(inset, 0, inset, depth, layer: DxfLayers.links);
      for (var at = spacing; at < length - inset; at += spacing) {
        doc.line(at, 0, at, depth, layer: DxfLayers.links);
      }
      doc.line(
        length - inset,
        0,
        length - inset,
        depth,
        layer: DxfLayers.links,
      );
    }

    // The span, under the beam; the depth, at its left.
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(length, 0),
      axis: DxfDimAxis.x,
      lineAtMm: _t(-400),
      layer: DxfLayers.dims,
      textHeightMm: dimTextMm,
      arrowMm: _t(35),
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, depth),
      axis: DxfDimAxis.y,
      lineAtMm: _t(-300),
      layer: DxfLayers.dims,
      textHeightMm: dimTextMm,
      arrowMm: _t(35),
    );
    // The link spacing, as a note on the beam: it is a repeated dimension, and a
    // chain of forty dimensions across a beam is unreadable.
    if (drawText) {
      doc.text(
        'LINKS phi ${_whole(design.stirrupBarMm)} @ ${_whole(spacing)} c/c',
        x: 0,
        y: depth + _t(120),
        heightMm: _t(70),
        layer: DxfLayers.text,
      );
    }
    // The bar rows, called out where each one governs: the top steel over the
    // support, the bottom steel at mid-span. A label in the middle for both
    // says the wrong thing about the top row, which is not the mid-span steel.
    if (drawText) {
      doc.text(
        '${calls.topLabel}   As ${_whole(design.asNegMm2)}',
        x: inset + 40,
        y: topBarY + _t(70),
        heightMm: _t(70),
        layer: DxfLayers.text,
      );
    }
    if (drawText) {
      doc.text(
        '${calls.bottomLabel}   As ${_whole(design.asPosMm2)}',
        x: length * 0.5,
        y: bottomBarY - _t(140),
        heightMm: _t(70),
        layer: DxfLayers.text,
      );
    }
  }

  /// The section: outline, link, two bars top and two bottom, the two
  /// dimensions, and the cover note.
  void _section(
    DxfDocument doc, {
    required double x,
    required double y,
    required double b,
    required double h,
  }) {
    if (drawText) {
      doc.text(
        'SECTION',
        x: x,
        y: y + h + _t(320),
        heightMm: _t(120),
        layer: DxfLayers.text,
      );
    }
    doc.rect(x, y, b, h, layer: DxfLayers.concrete);

    final inset = inputs.coverMm + design.stirrupBarMm / 2;
    doc.rect(
      x + inset,
      y + inset,
      b - 2 * inset,
      h - 2 * inset,
      layer: DxfLayers.links,
    );

    // The rows, at the count and the diameter the schedule prints: every bar
    // the label names is a bar on the drawing, drawn at the size the label
    // says. A drawing that draws three bars under a label that says seven is
    // the defect this is here to stop.
    void row(int count, double diaMm, double cy) {
      if (count <= 0 || diaMm <= 0) return;
      final inset = inputs.coverMm + design.stirrupBarMm + diaMm / 2;
      final span = b - 2 * inset;
      for (var k = 0; k < count; k++) {
        final at = count == 1
            ? inset + span / 2
            : inset + span * k / (count - 1);
        doc.circle(x + at, y + cy, diaMm / 2, layer: DxfLayers.bars);
      }
    }

    row(
      calls.bottomCount,
      calls.bottomDiaMm,
      inputs.coverMm + design.stirrupBarMm + calls.bottomDiaMm / 2,
    );
    row(
      calls.topCount,
      calls.topDiaMm,
      h - inputs.coverMm - design.stirrupBarMm - calls.topDiaMm / 2,
    );

    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + b, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - _t(420),
      layer: DxfLayers.dims,
      textHeightMm: dimTextMm,
      arrowMm: _t(35),
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + h),
      axis: DxfDimAxis.y,
      lineAtMm: x - _t(320),
      layer: DxfLayers.dims,
      textHeightMm: dimTextMm,
      arrowMm: _t(35),
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double b,
    required double h,
  }) {
    var at = y - _t(800);
    void row(String s, {double size = 80}) {
      size = _t(size);
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row('${line.name}   ${_whole(b)} x ${_whole(h)}', size: 140);
    row('BOTTOM: ${calls.bottomLabel}  As ${_whole(design.asPosMm2)}');
    row('TOP: ${calls.topLabel}  As ${_whole(design.asNegMm2)}');
    row('As min = ${_whole(design.asMinMm2)} mm2');
  }

  void _title(DxfDocument doc, {required double width}) {
    final y = -_t(1900);
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'BEAM ${line.name}   SECTION AND ELEVATION   (mm)',
      x: 0,
      y: y - _t(300),
      heightMm: _t(150),
      layer: DxfLayers.title,
    );
    doc.text(
      'Project: $projectName',
      x: 0,
      y: y - _t(480),
      heightMm: _t(90),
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
      y: y - _t(620),
      heightMm: _t(75),
      layer: DxfLayers.title,
    );
    doc.text(
      'ECP 203-2025   $kAppName',
      x: 0,
      y: y - _t(740),
      heightMm: _t(75),
      layer: DxfLayers.title,
    );
  }
}

String _whole(double v) => v.toStringAsFixed(0);
