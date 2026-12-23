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

import '../beam_bars.dart';
import '../beam_design.dart';
import '../building_model.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';

/// A beam sheet: the elevation above, the section beside it, the member's own
/// numbers under it, and a title strip at the foot.
class BeamDxf {
  const BeamDxf({
    required this.line,
    required this.design,
    required this.inputs,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final BeamLine line;
  final BeamDesign design;
  final BeamDesignInputs inputs;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Beam ${line.name}');
    addElementLayers(doc);

    final b = design.widthMm;
    final h = design.depthMm;
    final span = (line.beams.first.spanM * 1000).roundToDouble();

    _elevation(doc, length: span, depth: h);
    final sectionX = span + 1200;
    _section(doc, x: sectionX, y: 0, b: b, h: h);
    _labels(doc, x: sectionX, y: 0, b: b, h: h);
    _title(doc, width: sectionX + b + 900);

    return doc;
  }

  /// The beam seen from the side: its two faces, the top and bottom bars, the
  /// links across the span, and the span dimension.
  void _elevation(
    DxfDocument doc, {
    required double length,
    required double depth,
  }) {
    final bars = BeamBarCall.of(design, inputs);
    doc.text(
      'ELEVATION',
      x: 0,
      y: depth + 320,
      heightMm: 120,
      layer: DxfLayers.text,
    );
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
      lineAtMm: -400,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, depth),
      axis: DxfDimAxis.y,
      lineAtMm: -300,
      layer: DxfLayers.dims,
    );
    // The link spacing, as a note on the beam: it is a repeated dimension, and a
    // chain of forty dimensions across a beam is unreadable.
    doc.text(
      'LINKS phi ${_whole(design.stirrupBarMm)} @ ${_whole(spacing)} c/c',
      x: 0,
      y: depth + 120,
      heightMm: 70,
      layer: DxfLayers.text,
    );
    // The bar rows, called out where each one governs: the top steel over the
    // support, the bottom steel at mid-span. A label in the middle for both
    // says the wrong thing about the top row, which is not the mid-span steel.
    doc.text(
      '${bars.top.label}   As ${_whole(bars.top.requiredMm2)}',
      x: inset + 40,
      y: topBarY + 70,
      heightMm: 70,
      layer: DxfLayers.text,
    );
    doc.text(
      '${bars.bottom.label}   As ${_whole(bars.bottom.requiredMm2)}',
      x: length * 0.5,
      y: bottomBarY - 140,
      heightMm: 70,
      layer: DxfLayers.text,
    );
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
    final bars = BeamBarCall.of(design, inputs);
    doc.text(
      'SECTION',
      x: x,
      y: y + h + 320,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, b, h, layer: DxfLayers.concrete);

    final inset = inputs.coverMm + design.stirrupBarMm / 2;
    doc.rect(
      x + inset,
      y + inset,
      b - 2 * inset,
      h - 2 * inset,
      layer: DxfLayers.links,
    );

    // The rows, at the count the design's steel needs: every bar the label
    // names is a bar on the drawing.
    void row(BeamBarRow r, double cy) {
      final inset = inputs.coverMm + design.stirrupBarMm + r.diaMm / 2;
      final span = b - 2 * inset;
      for (var k = 0; k < r.count; k++) {
        final at = r.count == 1
            ? inset + span / 2
            : inset + span * k / (r.count - 1);
        doc.circle(x + at, y + cy, r.diaMm / 2, layer: DxfLayers.bars);
      }
    }

    row(
      bars.bottom,
      inputs.coverMm + design.stirrupBarMm + bars.bottom.diaMm / 2,
    );
    row(
      bars.top,
      h - inputs.coverMm - design.stirrupBarMm - bars.top.diaMm / 2,
    );

    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + b, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - 420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + h),
      axis: DxfDimAxis.y,
      lineAtMm: x - 320,
      layer: DxfLayers.dims,
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double b,
    required double h,
  }) {
    final bars = BeamBarCall.of(design, inputs);
    var at = y - 800;
    void row(String s, {double size = 80}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row('${line.name}   ${_whole(b)} x ${_whole(h)}', size: 140);
    row('BOTTOM: ${bars.bottom.label}  As ${_whole(bars.bottom.requiredMm2)}');
    row('TOP: ${bars.top.label}  As ${_whole(bars.top.requiredMm2)}');
    row('As min = ${_whole(design.asMinMm2)} mm2');
  }

  void _title(DxfDocument doc, {required double width}) {
    final y = -1900.0;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'BEAM ${line.name}   SECTION AND ELEVATION   (mm)',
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
      'Rev $revision   $stamp${isDemo ? '   DEFAULT MODEL' : ''}',
      x: 0,
      y: y - 620,
      heightMm: 75,
      layer: DxfLayers.title,
    );
    doc.text(
      'ECP 203-2025   ASTRUCT',
      x: 0,
      y: y - 740,
      heightMm: 75,
      layer: DxfLayers.title,
    );
  }
}

String _whole(double v) => v.toStringAsFixed(0);
