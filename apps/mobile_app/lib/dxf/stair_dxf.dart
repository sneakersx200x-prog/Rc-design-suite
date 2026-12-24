// One stair flight as a shop drawing: the flight in longitudinal section at its
// own scale, the transverse section beside it, the bars as the engine's calls,
// and the numbers the screen prints.
//
// The drawing takes its geometry from the input (going, riser, count, width,
// waist, bearing, cover) and its steel from the engine through StairBars. It
// chooses no bar and no spacing of its own: the main call is the engine's own
// spacingMm, and the other three carry the area they were worked out from, on
// the sheet, beside the call.

import 'dart:math' as math;

import '../stair_bars.dart';
import '../stair_engine.dart';
import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

class StairDxf {
  const StairDxf({
    required this.input,
    required this.design,
    this.mark = 'ST1',
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final StairInput input;
  final StairResult design;
  final String mark;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  double get _g => input.goingMm;
  double get _r => input.riserMm;
  double get _run => input.goingsPerFlight * _g;
  double get _rise => input.goingsPerFlight * _r;
  double get _t => input.thicknessMm;
  double get _theta => math.atan2(_r, _g);
  double get _sin => math.sin(_theta);
  double get _cos => math.cos(_theta);

  DxfDocument build() {
    final doc = DxfDocument(title: 'Stair $mark');
    addElementLayers(doc);

    _longitudinal(doc);
    final sectionX = _run + math.max(2200, input.flightWidthM * 1000 + 1200);
    _transverse(doc, x: sectionX);
    final labelsEnd = _labels(doc, x: 0, y: -_t * _cos - 1500);
    _title(
      doc,
      width: sectionX + input.flightWidthM * 1000 + 1400,
      at: labelsEnd - 900,
    );
    return doc;
  }

  /// The flight seen from the side: the steps, the waist, the bars, the
  /// bearings and the two overall dimensions.
  void _longitudinal(DxfDocument doc) {
    final run = _run, rise = _rise;
    final nx = _sin, ny = -_cos; // the waist's normal, pointing down the slope
    final t = _t;

    // The steps, drawn as they are built: one riser then one going, repeated.
    final steps = <DxfPoint>[DxfPoint(0, 0)];
    var x = 0.0, y = 0.0;
    for (var i = 0; i < input.goingsPerFlight; i++) {
      y += _r;
      steps.add(DxfPoint(x, y));
      x += _g;
      steps.add(DxfPoint(x, y));
    }
    for (var i = 0; i < steps.length - 1; i++) {
      doc.line(
        steps[i].x,
        steps[i].y,
        steps[i + 1].x,
        steps[i + 1].y,
        layer: DxfLayers.concrete,
      );
    }

    // The waist: the soffit runs parallel to the slope, a thickness away.
    final soffitStart = DxfPoint(t * nx, t * ny);
    final soffitEnd = DxfPoint(run + t * nx, rise + t * ny);
    doc.line(
      soffitStart.x,
      soffitStart.y,
      soffitEnd.x,
      soffitEnd.y,
      layer: DxfLayers.concrete,
    );
    doc.line(0, 0, soffitStart.x, soffitStart.y, layer: DxfLayers.concrete);
    doc.line(run, rise, soffitEnd.x, soffitEnd.y, layer: DxfLayers.concrete);

    // The bearings: the length the flight sits on each end, drawn as the flat
    // it bears on rather than as a dimension over nothing.
    final bearing = input.bearingMm;
    doc.line(-bearing, 0, 0, 0, layer: DxfLayers.concrete);
    doc.line(run, rise, run + bearing, rise, layer: DxfLayers.concrete);
    doc.dimension(
      a: DxfPoint(-bearing, 0),
      b: DxfPoint(0, 0),
      axis: DxfDimAxis.x,
      lineAtMm: 320,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(run, rise),
      b: DxfPoint(run + bearing, rise),
      axis: DxfDimAxis.x,
      lineAtMm: rise + 320,
      layer: DxfLayers.dims,
    );

    // The main bars: one line, at the cover the design holds, parallel to the
    // soffit. A flight's main steel is a mat, so one line stands for the mat in
    // this view and the transverse section shows the bars in it.
    final inset = t - input.coverMm - input.barMm / 2;
    final barStart = DxfPoint(inset * nx, inset * ny);
    final barEnd = DxfPoint(run + inset * nx, rise + inset * ny);
    doc.line(barStart.x, barStart.y, barEnd.x, barEnd.y, layer: DxfLayers.bars);
    // The distribution bars run across the flight: in this view they are dots.
    for (var i = 1; i <= 4; i++) {
      final f = i / 5;
      doc.circle(
        barStart.x + (barEnd.x - barStart.x) * f,
        barStart.y + (barEnd.y - barStart.y) * f,
        input.barMm / 2 + 12,
        layer: DxfLayers.mesh,
      );
    }

    // The top mesh, where the engine asks for one: over the top of the flight,
    // at the cover from the surface.
    final top = StairBars.topMesh(input, design);
    if (top != null) {
      final topInset = input.coverMm + 4;
      final from = 0.55;
      // The mesh sits UNDER the top surface, so it moves along the waist's
      // normal (which points down the slope), not against it: the first cut
      // drew it above the steps, outside the concrete.
      final a = DxfPoint(
        run * from + topInset * nx,
        rise * from + topInset * ny,
      );
      final b = DxfPoint(run + topInset * nx, rise + topInset * ny);
      doc.line(a.x, a.y, b.x, b.y, layer: DxfLayers.bars);
      doc.text(
        'TOP MESH ${top.call}',
        x: run * from,
        y: rise * from + 760,
        heightMm: 70,
        layer: DxfLayers.text,
      );
    }

    doc.text(
      'SECTION A-A',
      x: 0,
      y: rise + 700,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.text(
      'THETA ${design.thetaDeg.toStringAsFixed(2)} deg',
      x: run * 0.34,
      y: rise * 0.34 + 420,
      heightMm: 75,
      layer: DxfLayers.text,
    );

    // The waist, as a note with a leader to the soffit: a thickness measured
    // perpendicular to the slope is not a dimension a reader can take off the
    // page without measuring the angle first.
    final mid = 0.5;
    final onSoffit = DxfPoint(run * mid + t * nx, rise * mid + t * ny);
    final shoulder = DxfPoint(run * mid - 1600, rise * mid - 1300);
    doc.line(
      onSoffit.x,
      onSoffit.y,
      shoulder.x,
      shoulder.y,
      layer: DxfLayers.dims,
    );
    doc.text(
      'WAIST t = ${_whole(t)}',
      x: shoulder.x - 120,
      y: shoulder.y - 40,
      heightMm: 75,
      layer: DxfLayers.text,
      align: DxfAlign.right,
    );

    // The run and the rise: the two numbers a man sets out from.
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(run, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -_t * _cos - 900,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(0, 0),
      b: DxfPoint(0, rise),
      axis: DxfDimAxis.y,
      lineAtMm: -bearing - 700,
      layer: DxfLayers.dims,
    );
  }

  /// The flight cut across its width: the slab, the main bars as dots at their
  /// spacing, and the distribution bar as the line that runs along the flight.
  void _transverse(DxfDocument doc, {required double x}) {
    final w = input.flightWidthM * 1000;
    final t = _t;
    doc.text(
      'SECTION B-B',
      x: x,
      y: t + 520,
      heightMm: 120,
      layer: DxfLayers.text,
    );
    doc.rect(x, 0, w, t, layer: DxfLayers.concrete);

    final main = StairBars.main(input, design);
    for (
      var at = input.coverMm + input.barMm / 2;
      at <= w - input.coverMm;
      at += main.spacingMm
    ) {
      doc.circle(
        x + at,
        input.coverMm + input.barMm / 2,
        input.barMm / 2,
        layer: DxfLayers.bars,
      );
    }
    // The distribution bar sits above the main steel, at its own cover.
    final distAt = t - input.coverMm - 4;
    doc.line(
      x + input.coverMm,
      distAt,
      x + w - input.coverMm,
      distAt,
      layer: DxfLayers.mesh,
    );

    doc.dimension(
      a: DxfPoint(x, 0),
      b: DxfPoint(x + w, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -420,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, 0),
      b: DxfPoint(x, t),
      axis: DxfDimAxis.y,
      lineAtMm: x - 320,
      layer: DxfLayers.dims,
    );
  }

  /// The numbers, in the same order and the same rounding the stair screen
  /// prints them, so a man reading the sheet and a man reading the screen see
  /// one design rather than two.
  double _labels(DxfDocument doc, {required double x, required double y}) {
    var at = y;
    void row(String s, {double size = 90}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    row(
      '$mark   FLIGHT ${_whole(_run)} x ${_whole(_rise)}   '
      'WAIST ${_whole(_t)}   WIDTH ${_whole(input.flightWidthM * 1000)}',
      size: 150,
    );
    row(
      'THETA ${design.thetaDeg.toStringAsFixed(2)} deg   '
      'RISE ${_whole(_rise)}   RUN ${_whole(_run)}   '
      'GOING ${_whole(_g)}   RISER ${_whole(_r)}',
    );

    final main = StairBars.main(input, design);
    final dist = StairBars.distribution(input, design);
    final top = StairBars.topMesh(input, design);
    final over = StairBars.overSupports(input, design);
    row('MAIN: ${main.withArea}');
    row('DIST: ${dist.withArea}');
    row(
      top == null
          ? 'TOP MESH: none (waist ${_whole(_t)} <= 160)'
          : 'TOP MESH: ${top.withArea}',
    );
    if (over != null) row('${over.what}: ${over.withArea}');

    row(
      'Lc = ${design.clearSpanM.toStringAsFixed(3)} m   '
      'L = ${design.spanM.toStringAsFixed(3)} m   '
      'd = ${_whole(design.effectiveDepthMm)} mm',
    );
    row(
      'tmin = ${_whole(design.minThicknessMm)} mm   '
      'wu = ${design.factoredKnm2.toStringAsFixed(3)} kN/m2   '
      'M = ${design.momentKnmPerM.toStringAsFixed(3)} kN.m/m',
    );
    row(
      'As = ${_whole(design.asProvided)} mm2/m   '
      'As req = ${_whole(design.asRequired)}   '
      'As min = ${_whole(design.asMinPerMetreMm2)}',
    );
    row(
      'Required: DIST ${_whole(design.distribution)} mm2/m, '
      'over supports ${_whole(design.bottomAtSupports)} mm2/m',
      size: 80,
    );
    row(
      'The 2025 print has no design clause for stairs: the flight is a '
      'one-way solid slab',
      size: 65,
    );
    row('under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3.', size: 65);
    return at;
  }

  void _title(DxfDocument doc, {required double width, required double at}) {
    final y = at;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'STAIR $mark   SECTIONS   (mm)',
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
