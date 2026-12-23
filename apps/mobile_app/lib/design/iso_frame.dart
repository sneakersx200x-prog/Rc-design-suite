// A six-storey reinforced-concrete frame, drawn as a section elevation the way
// it is drawn on a sheet: cut columns and slabs hatched, beams in outline, a
// return face for depth, grid bubbles and dimension chains.
//
// Real proportions: 6.00 m bays, 3.00 m storeys, 0.60 m beams, 0.40 m columns,
// 0.20 m slabs. All vector, so it is sharp at any DPI.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

const double _bay = 6.0; // m
const double _storey = 3.0; // m
const double _beam = 0.6; // m
const double _col = 0.4; // m
const double _slab = 0.2; // m
const int _bays = 3;
const int _levels = 6;

class IsoFrame extends StatelessWidget {
  const IsoFrame({super.key, this.showDimensions = true, this.compact = false});
  final bool showDimensions;

  /// A miniature: the same frame, its margins and furniture dropped so it
  /// still reads at a hundred pixels.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: IsoFramePainter(
        pal: context.palette,
        showDimensions: showDimensions,
        compact: compact,
      ),
    );
  }
}

class IsoFramePainter extends CustomPainter {
  IsoFramePainter({
    required this.pal,
    this.showDimensions = true,
    this.compact = false,
  });

  /// The palette the drawing is painted in, handed in by the widget that
  /// builds it: a painter has no context to read one from.
  final SheetPalette pal;
  final bool showDimensions;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final span = _bays * _bay;
    final height = _levels * _storey;
    // Room for the height dimension on the left and the bay chain below.
    final left = compact ? 3.0 : 38.0, right = compact ? 4.0 : 16.0;
    final top = compact ? 3.0 : 8.0, bottom = compact ? 6.0 : 50.0;
    final s = math.min(
      (size.width - left - right) / (span + _cos30 * _returnDepth + 0.5),
      (size.height - top - bottom) / (height + _sin30 * _returnDepth + 0.9),
    );
    final ox = left + (size.width - left - right - span * s) / 2;
    final oy = size.height - bottom;

    Offset p(double x, double z) => Offset(ox + x * s, oy - z * s);

    // Glow falling from the top of the drawing.
    final glowCentre = Offset(size.width / 2, oy - height * s * 1.02);
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              MColors.blue500.withValues(alpha: 0.42),
              MColors.blue600.withValues(alpha: 0.10),
              MColors.blue600.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(
            Rect.fromCircle(center: glowCentre, radius: size.width * 1.05),
          );
    canvas.drawCircle(glowCentre, size.width * 1.05, glow);

    // The fade belongs to the texture, not to the drawing's edges.
    //
    // It used to be the shader on every stroke, and its bottom end is 12 per
    // cent ink: on paper that is about 1.2:1 against the page, which is a line
    // the eye does not find. The strokes that make a box read as a box now take
    // a solid ink at 78 per cent (3.9:1 on the light page, 14:1 on the dark),
    // and only the interior hatch and the slab fills keep the fade. A drawing
    // whose outline disappears at its base is not a drawing of a building.
    _fade =
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            pal.fill.withValues(alpha: 0.95),
            pal.fill.withValues(alpha: 0.12),
          ],
        ).createShader(
          Rect.fromLTRB(0, oy - height * s - s, size.width, oy + s * 0.4),
        );

    // Footings and the soil hatch: the cut line a section sits on.
    final soil = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = pal.fill.withValues(alpha: 0.20);
    for (var x = -1.0; x <= span + 1.0; x += 0.42) {
      canvas.drawLine(p(x, -0.02), p(x + 0.30, -0.34), soil);
    }
    final footing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = pal.fill.withValues(alpha: 0.78);
    for (var i = 0; i <= _bays; i++) {
      final x = i * _bay;
      final r = Rect.fromLTRB(
        p(x - 0.9, 0).dx,
        p(x, 0).dy,
        p(x + 0.9, -0.55).dx,
        p(x, -0.55).dy,
      );
      canvas.drawRect(r, footing);
      _hatchRect(canvas, r, soil, s * 0.5, pal);
    }

    _frame(canvas, p, s, pal);

    if (!showDimensions || compact) return;
    _dimensions(canvas, p, s, size, span, height);
  }

  late Shader _fade;

  /// Depth of the return face, in metres of plan, drawn at 30 degrees.
  static const double _returnDepth = 2.2;
  static const double _cos30 = 0.866;
  static const double _sin30 = 0.5;

  void _frame(
    Canvas canvas,
    Offset Function(double, double) p,
    double s,
    SheetPalette pal,
  ) {
    final a = 0.78;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = pal.fill.withValues(alpha: a);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = pal.fill.withValues(alpha: a * 0.55);
    final hatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = pal.fill.withValues(alpha: a * 0.5);
    // The frame's own edges: solid ink, so they clear the 3:1 a graphical
    // object needs. Only the hatch inside the cut keeps the fade.
    hatch.shader = _fade;

    final span = _bays * _bay;

    // Ground line.
    final g0 = p(-1.4, 0), g1 = p(span + 1.4, 0);
    canvas.drawLine(
      g0,
      g1,
      Paint()
        ..strokeWidth = 1.4
        ..color = pal.fill.withValues(alpha: 0.78),
    );

    // Slabs and beams at every level.
    for (var k = 1; k <= _levels; k++) {
      final zTop = k * _storey;
      final slabRect = Rect.fromLTRB(
        p(0, zTop).dx,
        p(0, zTop).dy,
        p(span, zTop - _slab).dx,
        p(span, zTop - _slab).dy,
      );
      canvas.drawRect(
        slabRect,
        Paint()..color = pal.fill.withValues(alpha: 0.07),
      );
      canvas.drawRect(slabRect, line);
      _hatchRect(canvas, slabRect, hatch, s * 0.55, pal);

      // The beam soffit, one line across the bays, its ends landing on columns.
      final soffit = p(0, zTop - _slab - _beam).dy;
      canvas.drawLine(
        Offset(p(0, 0).dx, soffit),
        Offset(p(span, 0).dx, soffit),
        soft,
      );
    }

    // Columns, cut and hatched.
    for (var i = 0; i <= _bays; i++) {
      final x = i * _bay;
      final r = Rect.fromLTRB(
        p(x - _col / 2, _levels * _storey).dx,
        p(x, _levels * _storey).dy,
        p(x + _col / 2, 0).dx,
        p(x, 0).dy,
      );
      canvas.drawRect(r, line);
      _hatchRect(canvas, r, hatch, s * 0.5, pal);
    }

    // The return face: each floor line continues back at 30 degrees, so the
    // elevation reads as a frame in space rather than a flat grid.
    final back = Offset(_cos30 * _returnDepth * s, -_sin30 * _returnDepth * s);
    final span2 = _bays * _bay;
    for (var k = 0; k <= _levels; k++) {
      final z = k * _storey;
      final e = p(span2, z);
      canvas.drawLine(e, e + back, soft);
      final e2 = p(span2, z - _slab);
      canvas.drawLine(e2, e2 + back, soft);
    }
    final farBase = p(span2, 0) + back;
    final farTop = p(span2, _levels * _storey) + back;
    canvas.drawLine(farBase, farTop, soft);
    canvas.drawLine(Offset(g0.dx, p(0, 0).dy), farBase, line);
    canvas.drawLine(p(span2, _levels * _storey), farTop, line);

    // Two members picked out, the way a selection reads on a model: the beam
    // over the middle bay at the fourth floor, and the column it bears on.
    final sel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = MColors.blue500;
    final z4 = 4 * _storey - _slab;
    canvas.drawLine(p(_bay, z4), p(_bay * 2, z4), sel);
    final cx = _bay * 2;
    canvas.drawLine(p(cx, 3 * _storey), p(cx, 4 * _storey - _slab), sel);
  }

  void _hatchRect(
    Canvas canvas,
    Rect r,
    Paint paint,
    double step,
    SheetPalette pal,
  ) {
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += step) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), paint);
    }
    canvas.restore();
  }

  void _dimensions(
    Canvas canvas,
    Offset Function(double, double) p,
    double s,
    Size size,
    double span,
    double height,
  ) {
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = pal.fill.withValues(alpha: 0.28);
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = pal.fill.withValues(alpha: 0.50);

    // Storey chain on the left, one tick per floor.
    final chainX = p(0, 0).dx - 16;
    canvas.drawLine(
      Offset(chainX, p(0, 0).dy),
      Offset(chainX, p(0, height).dy),
      dim,
    );
    for (var k = 0; k <= _levels; k++) {
      final y = p(0, k * _storey).dy;
      canvas.drawLine(Offset(chainX - 3.5, y), Offset(chainX + 3.5, y), tick);
    }
    _label(
      canvas,
      '3.00',
      Offset(chainX - 11, p(0, height).dy + (_levels * _storey * s) / 2),
      rotate: -math.pi / 2,
      size: 11.0,
    );

    // Overall height, further out.
    final overallX = chainX - 20;
    canvas.drawLine(
      Offset(overallX, p(0, 0).dy),
      Offset(overallX, p(0, height).dy),
      dim,
    );
    canvas.drawLine(
      Offset(overallX - 4, p(0, 0).dy),
      Offset(overallX + 4, p(0, 0).dy),
      tick,
    );
    canvas.drawLine(
      Offset(overallX - 4, p(0, height).dy),
      Offset(overallX + 4, p(0, height).dy),
      tick,
    );
    _label(
      canvas,
      '18.00',
      Offset(overallX - 12, p(0, height).dy + (_levels * _storey * s) / 2),
      rotate: -math.pi / 2,
      size: 11.0,
    );

    // Level datum on the ground line, the way a sheet marks zero.
    final datumAt = p(-0.9, 0);
    final tri = Path()
      ..moveTo(datumAt.dx, datumAt.dy)
      ..lineTo(datumAt.dx - 4, datumAt.dy - 7)
      ..lineTo(datumAt.dx + 4, datumAt.dy - 7)
      ..close();
    canvas.drawPath(tri, Paint()..color = pal.fill.withValues(alpha: 0.45));
    _label(canvas, '0.00', Offset(datumAt.dx, datumAt.dy - 15), size: 8.5);

    // Bay chain below, with grid bubbles.
    final bayY = p(0, 0).dy + 26;
    canvas.drawLine(Offset(p(0, 0).dx, bayY), Offset(p(span, 0).dx, bayY), dim);
    for (var i = 0; i <= _bays; i++) {
      final x = p(i * _bay, 0).dx;
      canvas.drawLine(Offset(x, bayY - 4), Offset(x, bayY + 4), tick);
      canvas.drawLine(Offset(x, bayY - 4), Offset(x, p(0, 0).dy - 2), dim);
      final bubble = Rect.fromCircle(center: Offset(x, bayY + 16), radius: 7);
      canvas.drawCircle(bubble.center, 7, dim);
      _label(canvas, String.fromCharCode(65 + i), bubble.center, size: 8.5);
    }
    for (var i = 0; i < _bays; i++) {
      final x0 = p(i * _bay, 0).dx, x1 = p((i + 1) * _bay, 0).dx;
      _label(canvas, '6.00', Offset((x0 + x1) / 2, bayY - 9));
    }
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    double size = 9.0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: size,
          letterSpacing: size >= 10 ? 1.1 : 0.9,
          fontWeight: FontWeight.w600,
          color: const Color(0x99FFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant IsoFramePainter oldDelegate) =>
      oldDelegate.showDimensions != showDimensions;
}

/// The blueprint grid the sheet sits on: 24 px squares at 3 percent.
class SheetGrid extends CustomPainter {
  const SheetGrid({
    this.step = 24,
    this.alpha = 0.03,
    this.color = const Color(0x08FFFFFF),
  });
  final double step;
  final double alpha;

  /// The grid line colour, from the sheet palette, so the blueprint inverts with
  /// the theme instead of staying white on a light ground.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant SheetGrid old) =>
      old.step != step || old.alpha != alpha || old.color != color;
}
