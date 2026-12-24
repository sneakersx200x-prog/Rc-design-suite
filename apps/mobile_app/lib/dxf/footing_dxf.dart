// One footing as a shop drawing: the plan and the section, in millimetres,
// from the footing the engine sized.
//
// The plan is what a steel fixer sets out from: the base rectangle, the column
// on it, and the two mats of bars at the spacings the engine chose, each
// running the way the engine says. The section is what the excavation and the
// blinding are checked against: the thickness, the column, the cover.
//
// The numbers are the engine's own: sizeB and sizeL in metres, thickness in mm,
// spacingB and spacingL as the design printed them. Nothing here re-designs a
// footing or rounds a size to something that looks neater.

import '../footing_engine.dart';
import '../seismic_note_text.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

/// A footing sheet: plan on the left, section on the right, the numbers under
/// the plan, and a title strip at the foot.
class FootingDxf {
  const FootingDxf({
    required this.footing,
    required this.config,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,

    /// The sheet this drawing is placed on has its own title block and writes
    /// its own labels; a drawing that carries a second title block inside the
    /// first prints two `ECP 203-2025` lines through each other.
    this.titleStrip = true,
    this.labelBlock = true,
  });

  final FootingResult footing;
  final FootingsConfig config;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;
  final bool titleStrip;
  final bool labelBlock;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Footing ${footing.code}');
    addElementLayers(doc);

    final b = footing.sizeBM * 1000;
    final l = footing.sizeLM * 1000;

    _plan(doc, b: b, l: l);
    final sectionX = b + 1200;
    _section(doc, x: sectionX, y: 0, b: b);
    if (labelBlock) _labels(doc, x: sectionX, y: 0, b: b, l: l);
    if (titleStrip) _title(doc, width: sectionX + b + 900);

    return doc;
  }

  void _plan(DxfDocument doc, {required double b, required double l}) {
    doc.text('PLAN', x: 0, y: l + 320, heightMm: 120, layer: DxfLayers.text);
    doc.rect(0, 0, b, l, layer: DxfLayers.concrete);

    // The bars: one direction drawn across the full width at the design's
    // spacing, the other the same way across the length, so both mats are on
    // the plan. The first and last bars sit at the cover from the face.
    // The two mats at the counts the engine chose, spread evenly between the
    // cover lines: n bars make n-1 equal gaps, which is what a fixer sets out.
    // Stepping by the spacing instead leaves whatever is left over as one wide
    // gap at one edge and a tight one at the other.
    final cover = config.coverMm;
    // The bars sit at the design's own spacing, and what is left over is split
    // equally between the two ends. That keeps the number on the sheet and the
    // number on the drawing the same: a mesh stretched to fill the width would
    // print 185 beside bars 195 apart, and the sheet would be lying about one
    // of them.
    void meshBars(int count, double spacing, bool alongB) {
      if (count < 2 || spacing <= 0) return;
      final room = alongB ? l : b;
      final used = (count - 1) * spacing;
      final start = cover + (room - 2 * cover - used) / 2;
      for (var k = 0; k < count; k++) {
        final at = start + spacing * k;
        if (alongB) {
          doc.line(cover, at, b - cover, at, layer: DxfLayers.bars);
        } else {
          doc.line(at, cover, at, l - cover, layer: DxfLayers.mesh);
        }
      }
    }

    meshBars(footing.barsB, footing.spacingB, true);
    meshBars(footing.barsL, footing.spacingL, false);

    // The column, on top of the mats and on its own layer: a setting-out line
    // that disappears into forty lines of steel is not a setting-out line.
    final cb = footing.columnBMm, ch = footing.columnHMm;
    doc.layer(DxfLayers.column, kDxfBlack, lineWeightMm: 0.50);
    doc.rect((b - cb) / 2, (l - ch) / 2, cb, ch, layer: DxfLayers.column);

    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(b, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -700,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, l),
      axis: DxfDimAxis.y,
      lineAtMm: -620,
      layer: DxfLayers.dims,
    );
    // The column, dimensioned outside the base: a 450 dimension with its two
    // arrowheads inside the mesh is read through twelve bars, and a dimension
    // that has to be hunted for is not a setting-out dimension.
    doc.dimension(
      a: DxfPoint((b - cb) / 2, l),
      b: DxfPoint((b + cb) / 2, l),
      axis: DxfDimAxis.x,
      // Clear of the caption a set writes above the drawing: at l + 700 the
      // number sat 27 units under it, which is a collision however measured.
      lineAtMm: l + 400,
      layer: DxfLayers.dims,
      textHeightMm: 70,
      arrowMm: 30,
    );
  }

  void _section(
    DxfDocument doc, {
    required double x,
    required double y,
    required double b,
  }) {
    final t = footing.thicknessMm;
    doc.text(
      'SECTION',
      x: x,
      y: y + t + 320,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, b, t, layer: DxfLayers.concrete);

    // The column above the base, to its own height on the sheet: the stub that
    // the base was designed for.
    final cb = footing.columnBMm;
    final stub = t + 400;
    doc.rect(x + (b - cb) / 2, y + t, cb, 400, layer: DxfLayers.concrete);
    doc.line(
      x + (b - cb) / 2,
      y + stub,
      x + (b + cb) / 2,
      y + stub,
      layer: DxfLayers.concrete,
    );

    // The bars, as a line near the bottom face, both ways read as one line in
    // section.
    // The bottom mat, as the bars it is: a dot per bar at the count and spacing
    // the engine chose, at the cover the section is detailed to.
    final barY = y + config.coverMm + config.footingBarMm / 2;
    if (footing.barsB >= 2 && footing.spacingB > 0) {
      final used = (footing.barsB - 1) * footing.spacingB;
      final start = config.coverMm + (b - 2 * config.coverMm - used) / 2;
      for (var k = 0; k < footing.barsB; k++) {
        doc.circle(
          x + start + footing.spacingB * k,
          barY,
          config.footingBarMm / 2,
          layer: DxfLayers.bars,
        );
      }
    }
    // No top steel, and the sheet says so: cl. 6-7-2-2-6 gives the isolated
    // footing its mat at the bottom, and a section with no note reads as a
    // missing top mat rather than a designed one.
    doc.text(
      'NO TOP STEEL (6-7-2-2-6)',
      x: x,
      y: y + t + 90,
      // 60, not 55: the sheet scales this drawing up, and at 55 the note
      // landed at 246 units on S-03 - four short of the 2.5 mm it must print at.
      heightMm: 60,
      layer: DxfLayers.text,
    );

    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + b, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - 400,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + t),
      axis: DxfDimAxis.y,
      lineAtMm: x - 240,
      layer: DxfLayers.dims,
    );
  }

  void _labels(
    DxfDocument doc, {
    required double x,
    required double y,
    required double b,
    required double l,
  }) {
    var at = y - 900;
    void row(String s, {double size = 80}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row(
      '${footing.code}   ${_whole(b)} x ${_whole(l)} x ${_whole(footing.thicknessMm)}',
      size: 130,
    );
    row(
      'Bars B: ${footing.barsB} phi ${_whole(config.footingBarMm)} @ ${_whole(footing.spacingB)}',
    );
    row(
      'Bars L: ${footing.barsL} phi ${_whole(config.footingBarMm)} @ ${_whole(footing.spacingL)}',
    );
    row('Cover ${_whole(config.coverMm)}   d = ${_whole(footing.dActualMm)}');
    row('Dowels: ${footing.dowelCount}');
    // The drawing prints a bearing and a size, and neither was checked against
    // a seismic action: the same sentence the screen carries, wrapped for a
    // drawing that has one line per text entity.
    // The note is longer than the column of rows above it. At the row size it
    // ran past the last line of it and through the title rule at y = -2200:
    // nine lines of 55 at 1.8 spacing reach -2542, and a drawing that prints a
    // sentence across its own frame is a drawing a man cannot read. It is set
    // smaller and tighter here, and measured so its last line lands above the
    // rule rather than through it.
    at -= 40;
    final noteLines = seismicNoteLines();
    const noteSize = 38.0;
    const noteStep = 48.0;
    const titleRuleY = -2200.0;
    var noteY = at;
    final noteBottom = noteY - (noteLines.length - 1) * noteStep;
    if (noteBottom < titleRuleY + noteSize + 40) {
      noteY = titleRuleY + noteSize + 40 + (noteLines.length - 1) * noteStep;
    }
    for (final line in noteLines) {
      doc.text(line, x: x, y: noteY, heightMm: noteSize, layer: DxfLayers.text);
      noteY -= noteStep;
    }
  }

  void _title(DxfDocument doc, {required double width}) {
    final y = -2200.0;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'FOOTING ${footing.code}   PLAN AND SECTION   (mm)',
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
