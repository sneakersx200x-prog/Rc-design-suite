// One slab panel as a shop drawing: the plan with both mats, the section
// through the thickness, and the bar calls the design chose.
//
// Every bar call is the design's own: chooseBar() is the same function the slab
// screen and the PDF sheet use to turn an As into a diameter and a spacing, so
// the drawing cannot print a bar the design did not choose. The four As values
// (bottom and top, short and long) are the design's, and each is drawn on the
// direction it belongs to.

import '../slab_two_way.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

class SlabDxf {
  const SlabDxf({
    required this.design,
    required this.coverMm,
    required this.panel,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final TwoWayDesign design;

  /// The cover the panel was designed with. A drawing that assumes a cover is a
  /// drawing that can put the steel at the wrong depth, so it is passed in from
  /// the design's own inputs rather than written here.
  final double coverMm;

  final String panel;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Slab $panel');
    addElementLayers(doc);

    final lx = design.shortSpan * 1000;
    final ly = design.longSpan * 1000;

    final bottomShort = chooseBar(design.asPosShort);
    final bottomLong = chooseBar(design.asPosLong);
    final topShort = chooseBar(design.asNegShort);
    final topLong = chooseBar(design.asNegLong);

    // Two plans, because a slab has two mats and drawing both on one plan is
    // how a fixer puts the top steel in the bottom.
    _plan(
      doc,
      x: 0,
      y: 0,
      lx: lx,
      ly: ly,
      heading: 'BOTTOM MAT',
      alongShort: bottomShort,
      alongLong: bottomLong,
      layerShort: DxfLayers.mesh,
      layerLong: DxfLayers.bars,
      mat: 'BOTTOM',
    );
    final secondX = lx + 1400;
    _plan(
      doc,
      x: secondX,
      y: 0,
      lx: lx,
      ly: ly,
      heading: 'TOP MAT',
      alongShort: topShort,
      alongLong: topLong,
      layerShort: DxfLayers.bars,
      layerLong: DxfLayers.mesh,
      mat: 'TOP',
    );
    final sectionX = secondX + lx + 1400;
    _section(doc, x: sectionX, y: 0, lx: lx);
    _labels(doc, x: sectionX, y: 0, lx: lx, ly: ly);
    _title(doc, width: sectionX + lx + 1600);
    return doc;
  }

  void _plan(
    DxfDocument doc, {
    required double x,
    required double y,
    required double lx,
    required double ly,
    required String heading,
    required BarLine alongShort,
    required BarLine alongLong,
    required String layerShort,
    required String layerLong,
    required String mat,
  }) {
    doc.text(
      heading,
      x: x,
      y: y + ly + 620,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, lx, ly, layer: DxfLayers.concrete);

    for (var at = 0.0; at <= ly; at += alongLong.spacingMm) {
      doc.line(x, y + at, x + lx, y + at, layer: layerLong);
    }
    for (var at = 0.0; at <= lx; at += alongShort.spacingMm) {
      doc.line(x + at, y, x + at, y + ly, layer: layerShort);
    }

    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + lx, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - 420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + ly),
      axis: DxfDimAxis.y,
      lineAtMm: x - 340,
      layer: DxfLayers.dims,
    );

    // The two calls for this mat, in the same two places under every plan: the
    // short direction on the first line, the long on the second. They used to
    // hang off the plan's left edge, which put the bottom mat's long call far
    // outside the sheet and the top mat's between the two plans, so the same
    // kind of note sat somewhere different on each plan and the reader had to
    // find it twice.
    doc.text(
      '$mat SHORT ${alongShort.call}',
      x: x + lx * 0.15,
      y: y - 180,
      heightMm: 70,
      layer: DxfLayers.text,
    );
    doc.text(
      '$mat LONG ${alongLong.call}',
      x: x + lx * 0.15,
      y: y - 320,
      heightMm: 70,
      layer: DxfLayers.text,
    );
  }

  void _section(
    DxfDocument doc, {
    required double x,
    required double y,
    required double lx,
  }) {
    final t = design.thickness;
    doc.text(
      'SECTION',
      x: x,
      y: y + t + 520,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, lx, t, layer: DxfLayers.concrete);

    // The two mats, each as the bars it is: a row of dots at its own cover, so
    // the top steel and the bottom steel are two layers a reader can tell
    // apart rather than two hairlines that look like the same thing.
    void mat(double atY, double dia, double spacing) {
      if (spacing <= 0) return;
      for (var at = coverMm + dia / 2; at <= lx - coverMm; at += spacing) {
        doc.circle(x + at, atY, dia / 2, layer: DxfLayers.bars);
      }
    }

    final bottomShort = chooseBar(design.asPosShort);
    final topShort = chooseBar(design.asNegShort);
    mat(
      y + coverMm + bottomShort.diameter / 2,
      bottomShort.diameter,
      bottomShort.spacingMm,
    );
    mat(
      y + t - coverMm - topShort.diameter / 2,
      topShort.diameter,
      topShort.spacingMm,
    );
    // The two mats are named under the section, not against the sheet's edge:
    // a label on the border is a label that gets cut when the sheet is plotted
    // at a different scale.
    doc.text(
      'TOP ${topShort.call}',
      x: x,
      y: y - 200,
      heightMm: 60,
      layer: DxfLayers.text,
    );
    doc.text(
      'BOTTOM ${bottomShort.call}',
      x: x,
      y: y - 330,
      heightMm: 60,
      layer: DxfLayers.text,
    );

    // The section carries the thickness only. Its width is dimensioned on the
    // plan, and a second dimension under a 130 mm deep section draws a box the
    // eye reads as another element on the sheet.
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + t),
      axis: DxfDimAxis.y,
      lineAtMm: x - 320,
      layer: DxfLayers.dims,
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double lx,
    required double ly,
  }) {
    var at = y - 1000;
    void row(String s, {double size = 80}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row(
      '$panel   ${_whole(lx)} x ${_whole(ly)} x ${_whole(design.thickness)}',
      size: 130,
    );
    row(
      'As bottom short ${_whole(design.asPosShort)} mm2/m  ->  ${chooseBar(design.asPosShort).call}',
    );
    row(
      'As bottom long  ${_whole(design.asPosLong)} mm2/m  ->  ${chooseBar(design.asPosLong).call}',
    );
    row(
      'As top short    ${_whole(design.asNegShort)} mm2/m  ->  ${chooseBar(design.asNegShort).call}',
    );
    row(
      'As top long     ${_whole(design.asNegLong)} mm2/m  ->  ${chooseBar(design.asNegLong).call}',
    );
    row('As min ${_whole(design.asMinPerMetreMm2)} mm2/m');
  }

  void _title(DxfDocument doc, {required double width}) {
    final y = -2600.0;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'SLAB $panel   PLAN AND SECTION   (mm)',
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
