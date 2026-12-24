// One pile cap as a shop drawing: the plan and the section, in millimetres,
// from the cap the engine designed.
//
// The plan is the setting-out sheet: the cap outline, every pile at the position
// the input gives it, the column on top, and the bar mat. The section is the
// same cap cut through its length: the thickness, the column, the piles under
// it, and the depth the bars sit at.
//
// Every position is the design's: pileX and pileY are the fractions the input
// holds multiplied by the cap's own size, so a pile is drawn where the design
// put it, not where a regular spacing would put it.

import '../pile_cap_engine.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import '../seismic_note_text.dart';
import 'dxf_document.dart';
import '../app_identity.dart';

class PileCapDxf {
  const PileCapDxf({
    required this.design,
    required this.name,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final PileCapDesign design;

  /// The cap's mark on the sheet, which the design itself does not carry.
  final String name;

  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Pile cap $name');
    addElementLayers(doc);

    final l = design.i.lengthMm;
    final w = design.i.widthMm;

    _plan(doc, l: l, w: w);
    final sectionX = l + 1400;
    _section(doc, x: sectionX, y: 0, l: l);
    _labels(doc, x: sectionX, y: 0, l: l, w: w);
    _title(doc, width: sectionX + l + 900);

    return doc;
  }

  void _plan(DxfDocument doc, {required double l, required double w}) {
    final i = design.i;
    doc.text('PLAN', x: 0, y: w + 340, heightMm: 120, layer: DxfLayers.text);
    doc.rect(0, 0, l, w, layer: DxfLayers.concrete);

    // The bar mat first, then the piles and the column on top of it: a pile
    // buried under forty lines of steel is a pile a fixer cannot set out.
    final cover = i.coverMm;
    if (design.spacingX > 0) {
      for (var y = cover; y <= w - cover; y += design.spacingX) {
        doc.line(cover, y, l - cover, y, layer: DxfLayers.bars);
      }
      for (var x = cover; x <= l - cover; x += design.spacingX) {
        doc.line(x, cover, x, w - cover, layer: DxfLayers.mesh);
      }
    }

    // The piles, at the positions the design holds.
    for (var k = 0; k < design.pileX.length; k++) {
      doc.circle(
        design.pileX[k],
        design.pileY[k],
        i.pileDiameterMm / 2,
        layer: DxfLayers.concrete,
      );
    }

    // The column, on its own centre.
    doc.rect(
      i.columnCentreXMm - i.columnXMm / 2,
      i.columnCentreYMm - i.columnYMm / 2,
      i.columnXMm,
      i.columnYMm,
      layer: DxfLayers.concrete,
    );

    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(l, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, w),
      axis: DxfDimAxis.y,
      lineAtMm: -340,
      layer: DxfLayers.dims,
    );
  }

  void _section(
    DxfDocument doc, {
    required double x,
    required double y,
    required double l,
  }) {
    final i = design.i;
    final t = i.thicknessMm;
    doc.text(
      'SECTION',
      x: x,
      y: y + t + 520,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, l, t, layer: DxfLayers.concrete);

    // The piles under the cap, drawn as circles cut through, so the depth the
    // cap sits at is on the sheet.
    for (var k = 0; k < design.pileX.length; k++) {
      doc.circle(
        x + design.pileX[k],
        y - i.pileDiameterMm / 2,
        i.pileDiameterMm / 2,
        layer: DxfLayers.concrete,
      );
    }

    // The column above, to the stub height the sheet shows.
    final stub = 400.0;
    doc.rect(
      x + i.columnCentreXMm - i.columnXMm / 2,
      y + t,
      i.columnXMm,
      stub,
      layer: DxfLayers.concrete,
    );

    // The steel, at its depth: the bottom mat as the bars it is, a dot per bar
    // at the count and spacing the design chose, and the top mat where the
    // engine gives one.
    void mat(int count, double spacing, double atY, double dia) {
      if (count < 2 || spacing <= 0) return;
      final used = (count - 1) * spacing;
      final start = i.coverMm + (l - 2 * i.coverMm - used) / 2;
      for (var k = 0; k < count; k++) {
        doc.circle(
          x + start + spacing * k,
          atY,
          dia / 2,
          layer: DxfLayers.bars,
        );
      }
    }

    mat(
      design.barsX,
      design.spacingX,
      y + i.coverMm + i.bottomBarMm / 2,
      i.bottomBarMm,
    );
    // The top mat the sheet's own steel line counts (steelTopKg): same bar
    // count and spacing as the bottom mat, at the top cover.
    if (design.steelTopKg > 0) {
      // The top mat the engine chose: 0.10% of the section at 6-7-2-2-6, and
      // the bar that provides it. The input's diameter is null unless the
      // engineer named one.
      mat(
        design.barsTopEachWay,
        design.topSpacingMm,
        y + t - i.coverMm - design.topBarMmChosen / 2,
        design.topBarMmChosen,
      );
    }

    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + l, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - i.pileDiameterMm - 500,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + t),
      axis: DxfDimAxis.y,
      lineAtMm: x - 220,
      layer: DxfLayers.dims,
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double l,
    required double w,
  }) {
    var at = y - design.i.pileDiameterMm - 900;
    void row(String s, {double size = 80}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row(
      '$name   ${_whole(l)} x ${_whole(w)} x ${_whole(design.i.thicknessMm)}',
      size: 130,
    );
    row('PILES: ${design.i.pileCount} phi ${_whole(design.i.pileDiameterMm)}');
    row(
      'BARS: ${design.barsX} phi ${_whole(design.i.bottomBarMm)} @ ${_whole(design.spacingX)}',
    );
    row('As provided = ${_whole(design.asPerMetre)} mm2/m');
    // The cover is on the sheet because it is what the mat is set from, and a
    // cap drawn without it is a cap whose steel has no stated depth.
    row('COVER: ${_whole(design.i.coverMm)} mm');
    row(
      'COLUMN: ${_whole(design.i.columnXMm)} x ${_whole(design.i.columnYMm)}',
    );
    // The same sentence the screen carries: the cap's numbers were not checked
    // against a seismic action, because none reached them.
    at -= 40;
    for (final line in seismicNoteLines()) {
      row(line, size: 55);
    }
  }

  void _title(DxfDocument doc, {required double width}) {
    final y = -2600.0;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'PILE CAP $name   PLAN AND SECTION   (mm)',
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
