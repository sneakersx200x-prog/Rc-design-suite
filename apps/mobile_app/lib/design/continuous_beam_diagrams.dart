// The three diagrams the beam engine produces, drawn from the same numbers the
// design uses: the load along the beam with its reactions, the shear, and the
// moment with continuity at every support. Nothing is smoothed or interpolated
// beyond the points the solver returned.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../continuous_beam.dart';
import 'drawing_ink.dart';
import 'tokens.dart';

class ContinuousBeamDiagrams extends StatelessWidget {
  const ContinuousBeamDiagrams({
    super.key,
    required this.result,
    this.height = 300,
  });
  final ContinuousBeamResult result;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _ContinuousPainter(result, DrawingInk.of(context)),
  );
}

class _ContinuousPainter extends CustomPainter {
  _ContinuousPainter(this.r, this.ink);

  final ContinuousBeamResult r;
  final DrawingInk ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (r.spans.isEmpty) return;
    final total = r.spans.fold<double>(0, (a, s) => a + s.lengthM);
    if (total <= 0) return;

    const padL = 34.0, padR = 18.0;
    final width = size.width - padL - padR;
    double xOf(double chainageM) => padL + width * chainageM / total;

    final panelH = (size.height - 84) / 3;
    final loadTop = 16.0;
    final shearTop = loadTop + panelH + 34;
    final momentTop = shearTop + panelH + 34;

    // Support chainages.
    final supports = <double>[];
    var acc = 0.0;
    for (final s in r.spans) {
      supports.add(acc);
      acc += s.lengthM;
    }
    supports.add(acc);

    // ---- load panel -------------------------------------------------------
    _label(canvas, 'LOAD  kN/m', Offset(2, loadTop - 13), ink.dim);
    final loadBase = loadTop + panelH - 18;
    final maxW = r.spans.map((s) => s.wKnm).fold(0.0, math.max);
    final arrowH = panelH * 0.55;
    for (var i = 0; i < r.spans.length; i++) {
      final s = r.spans[i];
      final x0 = xOf(supports[i]), x1 = xOf(supports[i + 1]);
      if (s.wKnm > 0 && maxW > 0) {
        final h = arrowH * s.wKnm / maxW;
        final rect = Rect.fromLTRB(x0, loadBase - h, x1, loadBase);
        canvas.drawRect(
          rect,
          Paint()..color = ink.mainBar.withValues(alpha: 0.10),
        );
        canvas.drawLine(
          Offset(x0, loadBase - h),
          Offset(x1, loadBase - h),
          Paint()
            ..color = ink.mainBar
            ..strokeWidth = 1.2,
        );
        final n = math.max(2, (s.lengthM / 1.0).round());
        for (var k = 0; k <= n; k++) {
          final x = x0 + (x1 - x0) * k / n;
          canvas.drawLine(
            Offset(x, loadBase - h),
            Offset(x, loadBase),
            Paint()
              ..color = ink.mainBar.withValues(alpha: 0.5)
              ..strokeWidth = 0.8,
          );
        }
        _text(
          canvas,
          '${s.wKnm.toStringAsFixed(1)} kN/m',
          Offset(x0 + 4, loadBase - h - 12),
          ink.mainBar,
          9,
        );
      }
      for (final p in s.pointLoads) {
        final x = xOf(supports[i] + p.atM);
        canvas.drawLine(
          Offset(x, loadBase - arrowH),
          Offset(x, loadBase),
          Paint()
            ..color = ink.face
            ..strokeWidth = 1.4,
        );
        _text(
          canvas,
          '${p.kn.toStringAsFixed(0)} kN',
          Offset(x + 3, loadBase - arrowH),
          ink.face,
          9,
        );
      }
    }
    canvas.drawLine(
      Offset(padL, loadBase),
      Offset(padL + width, loadBase),
      Paint()
        ..color = ink.hatch
        ..strokeWidth = 1,
    );

    // Reactions, upward, below the beam line.
    for (var i = 0; i < supports.length; i++) {
      final x = xOf(supports[i]);
      final h = 10 + 8 * (r.reactions[i].abs() / math.max(1, r.designShear));
      canvas.drawLine(
        Offset(x, loadBase),
        Offset(x, loadBase + h),
        Paint()
          ..color = ink.mainBar
          ..strokeWidth = 1.4,
      );
      _text(
        canvas,
        r.reactions[i].toStringAsFixed(1),
        Offset(x - 10, loadBase + h + 1),
        ink.mainBar,
        9,
      );
    }
    for (final x in supports) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(xOf(x), loadBase), width: 5, height: 5),
        Paint()..color = ink.dim,
      );
    }

    // ---- shear panel ------------------------------------------------------
    _label(canvas, 'SHEAR  kN', Offset(2, shearTop - 13), ink.dim);
    final vMax = math.max(
      1e-9,
      r.reactions.map((e) => e.abs()).fold(0.0, math.max),
    );
    final shearAxis = shearTop + panelH / 2;
    final vScale = (panelH * 0.42) / vMax;
    canvas.drawLine(
      Offset(padL, shearAxis),
      Offset(padL + width, shearAxis),
      Paint()
        ..color = ink.hatch
        ..strokeWidth = 1,
    );
    _polyline(
      canvas,
      r,
      xOf,
      (p) => shearAxis - p.vKn * vScale,
      ink.mainBar,
      shearAxis,
    );

    // ---- moment panel -----------------------------------------------------
    _label(canvas, 'MOMENT  kN.m', Offset(2, momentTop - 13), ink.dim);
    final mMax = math.max(1e-9, r.designMoment);
    final momentAxis = momentTop + panelH * 0.42;
    final mScale = (panelH * 0.36) / mMax;
    canvas.drawLine(
      Offset(padL, momentAxis),
      Offset(padL + width, momentAxis),
      Paint()
        ..color = ink.hatch
        ..strokeWidth = 1,
    );
    // The diagram is drawn on the tension side, which is his sheet's
    // convention and the Egyptian one: sagging below the axis, hogging above.
    _polyline(
      canvas,
      r,
      xOf,
      (p) => momentAxis + p.mKnm * mScale,
      ink.mainBar,
      momentAxis,
    );

    // Support moments marked at the support chainages.
    var off = 0.0;
    for (var i = 0; i < r.spans.length; i++) {
      final l = r.spans[i].lengthM;
      final xs = xOf(off + l);
      final mm = r.supportMoments[i + 1];
      if (mm.abs() > 0.05) {
        final y = momentAxis + mm * mScale;
        canvas.drawCircle(Offset(xs, y), 2.4, Paint()..color = ink.link);
        _text(
          canvas,
          mm.toStringAsFixed(1),
          Offset(xs + 4, y + 2),
          ink.link,
          9,
        );
      }
      off += l;
    }
    off = 0;
    for (final s in r.spanResults) {
      if (s.maxSagging <= 0.05) {
        off += s.span.lengthM;
        continue;
      }
      final xs = xOf(off + s.maxSaggingAtM);
      final y = momentAxis + s.maxSagging * mScale;
      canvas.drawCircle(Offset(xs, y), 2.4, Paint()..color = ink.mainBar);
      _text(
        canvas,
        s.maxSagging.toStringAsFixed(1),
        Offset(xs + 4, y + 2),
        ink.mainBar,
        9,
      );
      off += s.span.lengthM;
    }
  }

  void _polyline(
    Canvas canvas,
    ContinuousBeamResult r,
    double Function(double) xOf,
    double Function(BeamPoint) yOf,
    Color colour,
    double axisY,
  ) {
    final path = Path();
    final fill = Path();
    var first = true;
    var offset = 0.0;
    var lastX = 0.0;
    for (final s in r.spanResults) {
      for (final p in s.points) {
        final x = xOf(offset + p.xM);
        final y = yOf(p);
        if (first) {
          path.moveTo(x, y);
          fill
            ..moveTo(x, axisY)
            ..lineTo(x, y);
          first = false;
        } else {
          path.lineTo(x, y);
          fill.lineTo(x, y);
        }
        lastX = x;
      }
      offset += s.span.lengthM;
    }
    fill
      ..lineTo(lastX, axisY)
      ..close();
    canvas.drawPath(fill, Paint()..color = colour.withValues(alpha: 0.10));
    canvas.drawPath(
      path,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _label(Canvas canvas, String s, Offset at, Color colour) =>
      _text(canvas, s, at, colour, 9);

  void _text(Canvas canvas, String s, Offset at, Color colour, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: colour,
          fontSize: size,
          fontFamily: 'Roboto',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _ContinuousPainter old) => old.r != r;
}

/// The screen block for one beam: what it carries, the three diagrams, and the
/// two numbers the section is designed against, all from the same result.
class BeamDiagramCard extends StatelessWidget {
  const BeamDiagramCard({
    super.key,
    required this.name,
    required this.result,
    required this.widthMm,
    required this.depthMm,
    this.fireLine = 'not evaluated: no fire period set, and none assumed',
    this.designShearKN,
  });

  final String name;
  final ContinuousBeamResult result;
  final double widthMm, depthMm;
  final String fireLine;

  /// The shear the section is designed for, when it comes from the shear load
  /// case rather than from this result. Null means this result's own shear.
  final double? designShearKN;

  @override
  Widget build(BuildContext context) {
    final spans = result.spans
        .map((s) => s.lengthM.toStringAsFixed(1))
        .join(' + ');
    final w = result.spans.first.wKnm;
    return Container(
      decoration: BoxDecoration(
        // The diagram card is a card like any other: the palette's surface and
        // its hairline, so it is white on paper and raised on navy.
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.hairline),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The name, the spans and the section, with the section on the right
          // edge while there is room for the other two beside it. When there is
          // not - a narrow phone, or the reader's text size - the name and the
          // spans take a line each instead of pushing the section off the card,
          // which is what a Spacer does when nothing is left to space.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: context.palette.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$spans m',
                      style: TextStyle(
                        color: context.palette.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${widthMm.toStringAsFixed(0)} x ${depthMm.toStringAsFixed(0)}',
                style: TextStyle(color: context.palette.muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${w.toStringAsFixed(1)} kN/m over every span, from the model',
            style: TextStyle(color: context.palette.muted, fontSize: 11),
          ),
          const SizedBox(height: 6),
          SizedBox(height: 300, child: ContinuousBeamDiagrams(result: result)),
          const SizedBox(height: 8),
          _row(
            context.palette,
            'Max sagging',
            '${result.maxSagging.toStringAsFixed(1)} kN.m',
          ),
          _row(
            context.palette,
            'Max hogging',
            '${result.maxHogging.toStringAsFixed(1)} kN.m',
          ),
          _row(
            context.palette,
            'Design moment',
            '${result.designMoment.toStringAsFixed(1)} kN.m',
          ),
          _row(
            context.palette,
            'Design shear at face',
            '${(designShearKN ?? result.designShearAtFace(0.5)).toStringAsFixed(1)} kN',
          ),
          _row(
            context.palette,
            'Shear, moment case',
            '${result.designShearAtFace(0.5).toStringAsFixed(1)} kN at the face',
          ),
          _row(
            context.palette,
            'Largest reaction',
            '${result.designShear.toStringAsFixed(1)} kN',
          ),
          _row(
            context.palette,
            'Load on the beam',
            '${_totalLoad.toStringAsFixed(1)} kN',
          ),
          _row(
            context.palette,
            'Sum of reactions',
            '${_sumReactions.toStringAsFixed(1)} kN',
          ),
          _row(context.palette, 'Fire', fireLine),
        ],
      ),
    );
  }

  /// The load the spans carry, and the reactions that carry it. Both are on
  /// the screen so the reader can add them up and see them agree.
  double get _totalLoad => result.spans.fold<double>(
    0,
    (a, s) =>
        a +
        s.wKnm * s.lengthM +
        s.pointLoads.fold<double>(0, (b, p) => b + p.kn),
  );

  double get _sumReactions => result.reactions.fold<double>(0, (a, b) => a + b);

  Widget _row(SheetPalette p, String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Text(k, style: TextStyle(color: p.muted, fontSize: 11)),
        ),
        Expanded(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: TextStyle(color: p.ink, fontSize: 11),
          ),
        ),
      ],
    ),
  );
}
