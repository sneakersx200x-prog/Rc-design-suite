// One combined footing as a shop drawing: the plan with both columns on it, a
// section along the length, and the numbers the engine answers.
//
// Every number is the engine's own. The bar calls are the engine's own where it
// makes one (the longitudinal bars: it counts them and sets their spacing) and
// the spacing helper's where it states an area per metre (the transverse steel),
// with the area the call provides printed beside it so a reader can check it.

import '../bar_spacing.dart';
import '../seismic_note_text.dart';
import '../combined_footing_engine.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

class CombinedFootingDxf {
  const CombinedFootingDxf({
    required this.design,
    this.mark = 'CF1',
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final CombinedFootingDesign design;
  final String mark;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  CombinedFootingInput get i => design.i;

  DxfDocument build() {
    final doc = DxfDocument(title: 'Combined footing $mark');
    addElementLayers(doc);

    final l = design.lengthMm;
    final w = i.widthMm;

    _plan(doc, l: l, w: w);
    _section(doc, l: l, at: -w - 1600);
    final labelsEnd = _labels(doc, y: -w - 1600 - i.thicknessMm - 1200);
    _title(doc, width: l + 1600, at: labelsEnd - 900);
    return doc;
  }

  void _plan(DxfDocument doc, {required double l, required double w}) {
    doc.text('PLAN', x: 0, y: w + 420, heightMm: 120, layer: DxfLayers.text);
    doc.rect(0, 0, l, w, layer: DxfLayers.concrete);

    // The two columns, at the stations the engine puts them: column 1 at a1
    // from the left edge, column 2 a spacing further on.
    final c1 = (x: design.a1Mm, y: w / 2);
    final c2 = (x: design.a1Mm + i.spacingMm, y: w / 2);
    for (final c in [c1, c2]) {
      doc.rect(
        c.x - i.c1xMm / 2,
        c.y - i.c1yMm / 2,
        i.c1xMm,
        i.c1yMm,
        layer: DxfLayers.column,
      );
    }

    // The steel: the longitudinal bars run the length and are the engine's own
    // count and spacing; the transverse bars run the width at the spacing their
    // area needs.
    final longitudinal = _longitudinalCall();
    var at = i.coverMm + i.bottomBarMm / 2;
    while (at <= w - i.coverMm) {
      doc.line(i.coverMm, at, l - i.coverMm, at, layer: DxfLayers.bars);
      at += longitudinal.spacingMm;
    }
    final transverse = _transverseCall();
    at = i.coverMm + i.bottomBarMm / 2;
    while (at <= l - i.coverMm) {
      doc.line(at, i.coverMm, at, w - i.coverMm, layer: DxfLayers.mesh);
      at += transverse.spacingMm;
    }

    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(l, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -520,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, w),
      axis: DxfDimAxis.y,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    // The two stations, dimensioned from the left edge: the numbers a man sets
    // the columns out from.
    doc.dimension(
      a: DxfPoint(0, w),
      b: DxfPoint(c1.x, w),
      axis: DxfDimAxis.x,
      lineAtMm: w + 620,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(c1.x, w),
      b: DxfPoint(c2.x, w),
      axis: DxfDimAxis.x,
      lineAtMm: w + 620,
      layer: DxfLayers.dims,
    );
  }

  /// The section along the length: the base, its two mats, and the columns
  /// standing on it.
  void _section(DxfDocument doc, {required double l, required double at}) {
    final t = i.thicknessMm;
    doc.text(
      'SECTION A-A',
      x: 0,
      y: at + t + 520,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(0, at, l, t, layer: DxfLayers.concrete);

    final longitudinal = _longitudinalCall();
    final bottom = at + i.coverMm + i.bottomBarMm / 2;
    doc.line(0, bottom, l, bottom, layer: DxfLayers.bars);
    final topCall = _topCall();
    if (topCall != null) {
      final top = at + t - i.coverMm - i.topBarMm / 2;
      doc.line(0, top, l, top, layer: DxfLayers.bars);
    }

    for (final x in [design.a1Mm, design.a1Mm + i.spacingMm]) {
      doc.rect(x - i.c1xMm / 2, at + t, i.c1xMm, 600, layer: DxfLayers.column);
    }

    doc.dimension(
      a: DxfPoint(0, at),
      b: DxfPoint(0, at + t),
      axis: DxfDimAxis.y,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    doc.text(
      'BOTTOM ${longitudinal.call}   COVER ${i.coverMm.toStringAsFixed(0)}',
      x: 0,
      y: at - 320,
      heightMm: 80,
      layer: DxfLayers.text,
    );
  }

  /// The longitudinal call: the engine's own count, bar and spacing.
  _Call _longitudinalCall() => _Call(
    dia: i.bottomBarMm,
    spacingMm: design.barSpacingMm,
    count: design.barsLongitudinal,
    provided: design.barsLongitudinal * barAreaMm2(i.bottomBarMm),
    required: design.asAdoptedMm2,
  );

  /// The transverse call: the engine states an area per metre, so the spacing
  /// comes from the shared helper, which rounds down and never short.
  _Call _transverseCall() {
    final spacing = spacingFor(
      design.asTransverseAdoptedPerM,
      i.bottomBarMm,
      capMm: 300,
    );
    return _Call(
      dia: i.bottomBarMm,
      spacingMm: spacing,
      count: 0,
      provided: providedMm2PerM(i.bottomBarMm, spacing),
      required: design.asTransverseAdoptedPerM,
    );
  }

  /// The top steel, when the engine asks for any.
  _Call? _topCall() {
    if (design.barsTop <= 0) return null;
    final required = design.asTopRequiredMm2.isFinite
        ? (design.asTopRequiredMm2 > design.asMinMm2
              ? design.asTopRequiredMm2
              : design.asMinMm2)
        : design.asMinMm2;
    return _Call(
      dia: i.topBarMm,
      spacingMm: design.barSpacingTopMm,
      count: design.barsTop,
      provided: design.barsTop * barAreaMm2(i.topBarMm),
      required: required,
    );
  }

  double _labels(DxfDocument doc, {required double y}) {
    var at = y;
    void row(String s, {double size = 90}) {
      doc.text(s, x: 0, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    final longitudinal = _longitudinalCall();
    final transverse = _transverseCall();
    final top = _topCall();

    row(
      '$mark   COMBINED FOOTING   ${_whole(design.lengthMm)} x '
      '${_whole(i.widthMm)} x ${_whole(i.thicknessMm)}',
      size: 150,
    );
    row(
      'a1 = ${_whole(design.a1Mm)}   a2 = ${_whole(design.a2Mm)}   '
      'centres = ${_whole(i.spacingMm)}   '
      'e = ${_whole(design.eccentricityMm)}',
    );
    row(
      'q avg = ${design.qAvgKnm2.toStringAsFixed(1)}   '
      'q max = ${design.qMaxKnm2.toStringAsFixed(1)}   '
      'q min = ${design.qMinKnm2.toStringAsFixed(1)} kN/m2   '
      'utilisation = ${design.utilisation.toStringAsFixed(3)}',
    );
    row(
      'LONGITUDINAL: ${longitudinal.count} phi ${_whole(longitudinal.dia)} '
      '@ ${_whole(longitudinal.spacingMm)} c/c   '
      '(${_whole(longitudinal.provided)} provided, '
      '${_whole(longitudinal.required)} required)',
    );
    row(
      'TRANSVERSE: phi ${_whole(transverse.dia)} '
      '@ ${_whole(transverse.spacingMm)} c/c   '
      '(${_whole(transverse.provided)} provided, '
      '${_whole(transverse.required)} required)',
    );
    row(
      top == null
          ? 'TOP: none'
          : 'TOP: ${top.count} phi ${_whole(top.dia)} '
                '@ ${_whole(top.spacingMm)} c/c   '
                '(${_whole(top.provided)} provided, '
                '${_whole(top.required)} required)',
    );
    row(
      'Punching ratio ${design.punchingRatio.toStringAsFixed(3)}   '
      'shear ${design.shearRatioLongitudinal.toStringAsFixed(3)}   '
      'rigid: ${design.rigid ? 'yes' : 'no'}',
    );
    row(
      'Strap: ${design.strapRequired ? 'required' : 'not required'}'
      '${design.strapRequired ? ', M = ${design.strapMomentKnm.toStringAsFixed(1)} kN.m, '
                'As = ${_whole(design.asStrapMm2)} mm2' : ''}',
    );
    row(
      'Strap section adequate: ${design.strapSectionAdequate ? 'yes' : 'no'}',
      size: 80,
    );
    // The same sentence the screen and the sheet carry, at the same anchor the
    // footing and the pile cap use: a reader who has learned where the caveat
    // sits on those two must not have to hunt for it on this one.
    at -= 40;
    for (final line in seismicNoteLines()) {
      row(line, size: 55);
    }
    return at;
  }

  void _title(DxfDocument doc, {required double width, required double at}) {
    doc.line(0, at, width, at, layer: DxfLayers.title);
    doc.text(
      'COMBINED FOOTING $mark   PLAN AND SECTION   (mm)',
      x: 0,
      y: at - 300,
      heightMm: 150,
      layer: DxfLayers.title,
    );
    doc.text(
      'Project: $projectName',
      x: 0,
      y: at - 480,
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
      y: at - 620,
      heightMm: 75,
      layer: DxfLayers.title,
    );
    doc.text(
      'ECP 203-2025   $kAppName',
      x: 0,
      y: at - 740,
      heightMm: 75,
      layer: DxfLayers.title,
    );
  }
}

/// One bar call, with the area it provides and the area it was made for.
class _Call {
  const _Call({
    required this.dia,
    required this.spacingMm,
    required this.count,
    required this.provided,
    required this.required,
  });

  final double dia, spacingMm, provided, required;
  final int count;

  String get call =>
      'phi ${dia.toStringAsFixed(0)} @ '
      '${spacingMm.toStringAsFixed(0)} c/c';

  bool get satisfies => provided + 1e-6 >= required;
}

String _whole(double v) => v.toStringAsFixed(0);
