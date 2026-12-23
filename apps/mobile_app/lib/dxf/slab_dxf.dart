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

    _plan(doc, lx: lx, ly: ly);
    final sectionX = lx + 1200;
    _section(doc, x: sectionX, y: 0, lx: lx);
    _labels(doc, x: sectionX, y: 0, lx: lx, ly: ly);
    _title(doc, width: sectionX + lx + 900);
    return doc;
  }

  void _plan(DxfDocument doc, {required double lx, required double ly}) {
    doc.text('PLAN', x: 0, y: ly + 320, heightMm: 120, layer: DxfLayers.text);
    doc.rect(0, 0, lx, ly, layer: DxfLayers.concrete);

    final bottomShort = chooseBar(design.asPosShort);
    final bottomLong = chooseBar(design.asPosLong);
    final topShort = chooseBar(design.asNegShort);
    final topLong = chooseBar(design.asNegLong);

    // The bottom mat, both ways, at the spacing the design chose.
    for (var y = 0.0; y <= ly; y += bottomLong.spacingMm) {
      doc.line(0, y, lx, y, layer: DxfLayers.bars);
    }
    for (var x = 0.0; x <= lx; x += bottomShort.spacingMm) {
      doc.line(x, 0, x, ly, layer: DxfLayers.links);
    }

    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(lx, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, ly),
      axis: DxfDimAxis.y,
      lineAtMm: -340,
      layer: DxfLayers.dims,
    );

    // The bar calls, on the sides they run along, as the sheet prints them.
    doc.text(
      'BOTTOM SHORT ${bottomShort.call}',
      x: lx * 0.15,
      y: -180,
      heightMm: 70,
      layer: DxfLayers.text,
    );
    // The long-direction call sits outside the plan with a leader: written over
    // the mesh it is read through forty bars.
    final longAt = ly * 0.5;
    doc.line(-60, longAt, -360, longAt, layer: DxfLayers.dims);
    doc.text(
      'BOTTOM LONG ${bottomLong.call}',
      x: -380,
      y: longAt - 25,
      heightMm: 70,
      layer: DxfLayers.text,
      align: DxfAlign.right,
    );
    doc.text(
      'TOP SHORT ${topShort.call}   TOP LONG ${topLong.call}',
      x: lx * 0.15,
      y: ly + 120,
      heightMm: 70,
      layer: DxfLayers.text,
    );
  }

  void _section(DxfDocument doc, {required double x, required double y, required double lx}) {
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
    mat(y + coverMm + bottomShort.diameter / 2, bottomShort.diameter, bottomShort.spacingMm);
    mat(y + t - coverMm - topShort.diameter / 2, topShort.diameter, topShort.spacingMm);
    doc.text(
      'TOP ${topShort.call}',
      x: x + lx + 120,
      y: y + t - coverMm - 30,
      heightMm: 60,
      layer: DxfLayers.text,
    );
    doc.text(
      'BOTTOM ${bottomShort.call}',
      x: x + lx + 120,
      y: y + coverMm - 20,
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

    row('$panel   ${_whole(lx)} x ${_whole(ly)} x ${_whole(design.thickness)}', size: 130);
    row('As bottom short ${_whole(design.asPosShort)} mm2/m  ->  ${chooseBar(design.asPosShort).call}');
    row('As bottom long  ${_whole(design.asPosLong)} mm2/m  ->  ${chooseBar(design.asPosLong).call}');
    row('As top short    ${_whole(design.asNegShort)} mm2/m  ->  ${chooseBar(design.asNegShort).call}');
    row('As top long     ${_whole(design.asNegLong)} mm2/m  ->  ${chooseBar(design.asNegLong).call}');
    row('As min ${_whole(design.asMin)} mm2/m');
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
