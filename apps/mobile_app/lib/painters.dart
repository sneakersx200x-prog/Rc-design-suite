import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'footing_engine.dart';
import 'design/tokens.dart';

// ---- element schematics ---------------------------------------------------
// Line work only, no assets and no icon fonts. Colours separate the components
// the way a reinforcement drawing does: concrete mass, main bars, stirrups and
// secondary steel, and the cover face. Dimensions are drawn from the values the
// calculation used, never typed in, and a dimension that is not known says so.

abstract class _Base extends CustomPainter {
  const _Base();
  Paint strokeOf(Color c, [double w = 1.3]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;
  Paint fillOf(Color c) => Paint()..color = c;
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;

  void dimText(Canvas c, String text, Offset at, {double size = 8.5}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: MColors.dimension,
          fontSize: size,
          height: 1,
          fontFamily: 'Roboto',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at);
  }

  /// A dimension line with arrowheads at both ends.
  void dimLine(
    Canvas c,
    Offset a,
    Offset b,
    String label, {
    bool horizontal = true,
  }) {
    final p = strokeOf(MColors.dimension, 0.9);
    c.drawLine(a, b, p);
    const k = 3.0;
    if (horizontal) {
      c.drawLine(a, a + const Offset(k, -k / 2), p);
      c.drawLine(a, a + const Offset(k, k / 2), p);
      c.drawLine(b, b + const Offset(-k, -k / 2), p);
      c.drawLine(b, b + const Offset(-k, k / 2), p);
      dimText(
        c,
        label,
        Offset((a.dx + b.dx) / 2 - label.length * 2.4, a.dy - 11),
      );
    } else {
      c.drawLine(a, a + const Offset(-k / 2, k), p);
      c.drawLine(a, a + const Offset(k / 2, k), p);
      c.drawLine(b, b + const Offset(-k / 2, -k), p);
      c.drawLine(b, b + const Offset(k / 2, -k), p);
      dimText(c, label, Offset(a.dx - 22, (a.dy + b.dy) / 2 - 4));
    }
  }
}

/// Slab: section through the thickness, with the bar layer, the cover face and
/// real dimensions from the inputs.
class SlabSectionPainter extends _Base {
  const SlabSectionPainter({
    this.thicknessMm,
    this.coverMm,
    this.barDiameterMm,
    this.spacingMm,
    this.showDimensions = false,
  });
  final double? thicknessMm;
  final double? coverMm;
  final double? barDiameterMm;
  final double? spacingMm;

  /// Dimensions are drawn only on the element screen, where the inputs exist.
  /// On a 44 px tile they would be unreadable, so they are omitted entirely.
  final bool showDimensions;

  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .20,
      s.height * .30,
      s.width * .86,
      s.height * .62,
    );
    // concrete mass
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    for (var x = r.left + 4; x < r.right; x += 9) {
      c.drawLine(
        Offset(x, r.bottom),
        Offset(x + 5, r.bottom - 6),
        strokeOf(MColors.concreteEdge, 0.6),
      );
    }
    // cover face
    final coverY = r.bottom - (coverMm == null ? 0 : 4);
    c.drawLine(
      Offset(r.left, coverY),
      Offset(r.right, coverY),
      strokeOf(MColors.coverFace, 1.6),
    );
    // main bars on the bottom layer
    final barY = coverY - 3;
    final spacing = spacingMm;
    if (spacing != null && spacing > 0) {
      final step = (r.width / (r.width / (spacing / 4))).clamp(6.0, 24.0);
      for (var x = r.left + 6; x < r.right - 2; x += step) {
        c.drawCircle(Offset(x, barY), 2.2, fillOf(MColors.rebar));
      }
    } else {
      for (var i = 1; i <= 6; i++) {
        c.drawCircle(
          Offset(r.left + r.width * i / 7, barY),
          2.2,
          fillOf(MColors.rebar),
        );
      }
    }
    if (!showDimensions) return;
    // dimensions
    dimLine(
      c,
      Offset(r.left - 10, r.top),
      Offset(r.left - 10, r.bottom),
      thicknessMm == null ? 't ?' : 't ${_n(thicknessMm!)}',
      horizontal: false,
    );
    dimLine(
      c,
      Offset(r.right - 30, r.bottom + 14),
      Offset(r.right, r.bottom + 14),
      coverMm == null ? 'cover ?' : _n(coverMm!),
    );
    dimText(
      c,
      barDiameterMm == null ? 'db ?' : 'db ${_n(barDiameterMm!)}',
      Offset(r.left + 4, r.top - 12),
    );
    dimText(
      c,
      spacing == null ? 's —' : 's ${_n(spacing)}',
      Offset(r.right - 44, r.bottom + 22),
    );
  }

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  bool shouldRepaint(covariant SlabSectionPainter oldDelegate) =>
      oldDelegate.thicknessMm != thicknessMm ||
      oldDelegate.coverMm != coverMm ||
      oldDelegate.barDiameterMm != barDiameterMm ||
      oldDelegate.spacingMm != spacingMm ||
      oldDelegate.showDimensions != showDimensions;
}

/// Beam: section with stirrup, main bars and the cover face.
class BeamSectionPainter extends _Base {
  const BeamSectionPainter({this.widthMm, this.depthMm});
  final double? widthMm;
  final double? depthMm;
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .16,
      s.height * .22,
      s.width * .84,
      s.height * .78,
    );
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    c.drawRect(r.deflate(3), strokeOf(MColors.coverFace, 1.4));
    final inner = r.deflate(7);
    c.drawRect(inner, strokeOf(MColors.stirrup, 1.2));
    for (final p in [
      Offset(inner.left + 3, inner.top + 3),
      Offset(inner.right - 3, inner.top + 3),
      Offset(inner.left + 3, inner.bottom - 3),
      Offset(inner.right - 3, inner.bottom - 3),
    ]) {
      c.drawCircle(p, 2.4, fillOf(MColors.rebar));
    }
    if (widthMm != null) {
      dimLine(
        c,
        Offset(r.left, r.bottom + 12),
        Offset(r.right, r.bottom + 12),
        widthMm!.toStringAsFixed(0),
      );
    }
  }
}

/// Column: section with the bar cage.
class ColumnSectionPainter extends _Base {
  const ColumnSectionPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .24,
      s.height * .12,
      s.width * .76,
      s.height * .88,
    );
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    final inner = r.deflate(6);
    c.drawRect(inner, strokeOf(MColors.stirrup, 1.2));
    for (final x in [inner.left, inner.center.dx, inner.right]) {
      for (final y in [inner.top, inner.center.dy, inner.bottom]) {
        if (x == inner.center.dx && y == inner.center.dy) continue;
        c.drawCircle(Offset(x, y), 2.2, fillOf(MColors.rebar));
      }
    }
  }
}

/// Isolated footing: plan with the column stub and the mesh.
class FootingPlanPainter extends _Base {
  const FootingPlanPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .08,
      s.height * .20,
      s.width * .92,
      s.height * .80,
    );
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    for (var x = r.left + 5; x < r.right; x += 8) {
      c.drawLine(
        Offset(x, r.top + 2),
        Offset(x, r.bottom - 2),
        strokeOf(MColors.stirrup, 0.7),
      );
    }
    for (var y = r.top + 5; y < r.bottom; y += 8) {
      c.drawLine(
        Offset(r.left + 2, y),
        Offset(r.right - 2, y),
        strokeOf(MColors.stirrup, 0.7),
      );
    }
    c.drawRect(
      Rect.fromCenter(
        center: r.center,
        width: s.width * .20,
        height: s.height * .22,
      ),
      strokeOf(MColors.coverFace, 1.5),
    );
  }
}

/// Pile cap: plan over piles.
class PileCapPainter extends _Base {
  const PileCapPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .08,
      s.height * .18,
      s.width * .92,
      s.height * .82,
    );
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    for (final p in [
      Offset(r.left + s.width * .10, r.top + s.height * .12),
      Offset(r.right - s.width * .10, r.top + s.height * .12),
      Offset(r.left + s.width * .10, r.bottom - s.height * .12),
      Offset(r.right - s.width * .10, r.bottom - s.height * .12),
    ]) {
      c.drawCircle(p, s.width * .07, fillOf(MColors.stirrup));
    }
    c.drawRect(
      Rect.fromCenter(
        center: r.center,
        width: s.width * .16,
        height: s.height * .16,
      ),
      strokeOf(MColors.coverFace, 1.5),
    );
  }
}

/// Combined footing: two columns on one base.
class CombinedFootingPainter extends _Base {
  const CombinedFootingPainter();
  @override
  void paint(Canvas c, Size s) {
    final base = Rect.fromLTRB(
      s.width * .06,
      s.height * .60,
      s.width * .94,
      s.height * .80,
    );
    c.drawRect(base, fillOf(MColors.concrete));
    c.drawRect(base, strokeOf(MColors.concreteEdge));
    for (final dx in [.30, .70]) {
      final col = Rect.fromLTRB(
        s.width * dx - s.width * .09,
        s.height * .22,
        s.width * dx + s.width * .09,
        s.height * .60,
      );
      c.drawRect(col, fillOf(MColors.concrete));
      c.drawRect(col, strokeOf(MColors.coverFace, 1.4));
    }
    c.drawLine(
      Offset(base.left + 4, base.top + 6),
      Offset(base.right - 4, base.top + 6),
      strokeOf(MColors.rebar, 1.4),
    );
  }
}

/// Retaining wall: elevation with the earth pressure.
class RetainingWallPainter extends _Base {
  const RetainingWallPainter();
  @override
  void paint(Canvas c, Size s) {
    final wall = Rect.fromLTRB(
      s.width * .34,
      s.height * .18,
      s.width * .50,
      s.height * .86,
    );
    c.drawRect(wall, fillOf(MColors.concrete));
    c.drawRect(wall, strokeOf(MColors.concreteEdge));
    final toe = Rect.fromLTRB(
      wall.right,
      s.height * .78,
      s.width * .90,
      s.height * .86,
    );
    c.drawRect(toe, fillOf(MColors.concrete));
    c.drawRect(toe, strokeOf(MColors.concreteEdge));
    for (var i = 0; i < 4; i++) {
      final y = s.height * (.28 + i * .13);
      final x = s.width * (.12 + i * .04);
      final p = strokeOf(MColors.stirrup, 1.1);
      c.drawLine(Offset(x, y), Offset(wall.left - 2, y), p);
      c.drawLine(Offset(wall.left - 2, y), Offset(wall.left - 6, y - 2), p);
      c.drawLine(Offset(wall.left - 2, y), Offset(wall.left - 6, y + 2), p);
    }
  }
}

/// Stair: flight with the waist slab.
class StairPainter extends _Base {
  const StairPainter();
  @override
  void paint(Canvas c, Size s) {
    final path = Path()..moveTo(s.width * .10, s.height * .80);
    var x = s.width * .10;
    var y = s.height * .80;
    const steps = 5;
    final dx = (s.width * .80) / steps;
    final dy = (s.height * .50) / steps;
    for (var i = 0; i < steps; i++) {
      path.lineTo(x, y - dy);
      path.lineTo(x + dx, y - dy);
      x += dx;
      y -= dy;
    }
    c.drawPath(path, strokeOf(MColors.coverFace, 1.6));
    c.drawLine(
      Offset(s.width * .10, s.height * .92),
      Offset(x, s.height * .92),
      strokeOf(MColors.rebar, 1.2),
    );
  }
}

/// Tank: section with walls and the water line.
class TankPainter extends _Base {
  const TankPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .14,
      s.height * .28,
      s.width * .86,
      s.height * .80,
    );
    c.drawRect(r, strokeOf(MColors.concreteEdge, 1.6));
    c.drawRect(r.deflate(3), fillOf(MColors.concrete));
    final wl = r.top + r.height * .35;
    c.drawLine(
      Offset(r.left + 5, wl),
      Offset(r.right - 5, wl),
      strokeOf(MColors.coverFace, 1.4),
    );
    for (var x = r.left + 10; x < r.right - 6; x += 12) {
      c.drawLine(
        Offset(x, wl + 3),
        Offset(x + 5, wl + 3),
        strokeOf(MColors.coverFace, 0.8),
      );
    }
  }
}

/// Loads: an arrow set on a span.
class LoadsPainter extends _Base {
  const LoadsPainter();
  @override
  void paint(Canvas c, Size s) {
    final y = s.height * .70;
    c.drawLine(
      Offset(s.width * .08, y),
      Offset(s.width * .92, y),
      strokeOf(MColors.coverFace, 1.6),
    );
    for (var i = 0; i < 5; i++) {
      final x = s.width * (.16 + i * .17);
      final p = strokeOf(MColors.rebar, 1.2);
      c.drawLine(Offset(x, s.height * .22), Offset(x, y - 2), p);
      c.drawLine(Offset(x, y - 2), Offset(x - 2.5, y - 7), p);
      c.drawLine(Offset(x, y - 2), Offset(x + 2.5, y - 7), p);
    }
  }
}

/// Bill of quantities: a quantity table.
class BoqPainter extends _Base {
  const BoqPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .12,
      s.height * .16,
      s.width * .88,
      s.height * .84,
    );
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    for (var i = 1; i < 4; i++) {
      final y = r.top + r.height * i / 4;
      c.drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        strokeOf(MColors.stirrup, 0.8),
      );
    }
    c.drawLine(
      Offset(r.left + r.width * .55, r.top),
      Offset(r.left + r.width * .55, r.bottom),
      strokeOf(MColors.stirrup, 0.8),
    );
  }
}

/// Report: a document with written lines.
class ReportPainter extends _Base {
  const ReportPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTRB(
      s.width * .22,
      s.height * .12,
      s.width * .78,
      s.height * .88,
    );
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    for (var i = 0; i < 5; i++) {
      final y = r.top + r.height * (.18 + i * .15);
      c.drawLine(
        Offset(r.left + 5, y),
        Offset(r.right - 5, y),
        strokeOf(MColors.stirrup, 0.8),
      );
    }
  }
}

/// Settings: a control dial.
class SettingsPainter extends _Base {
  const SettingsPainter();
  @override
  void paint(Canvas c, Size s) {
    final centre = s.center(Offset.zero);
    c.drawCircle(centre, s.width * .22, strokeOf(MColors.concreteEdge, 1.4));
    c.drawCircle(centre, s.width * .08, fillOf(MColors.rebar));
    for (var i = 0; i < 8; i++) {
      final a = i * 3.14159265 / 4;
      final p = strokeOf(MColors.stirrup, 1.2);
      c.drawLine(
        Offset(
          centre.dx + s.width * .24 * _cos(a),
          centre.dy + s.width * .24 * _sin(a),
        ),
        Offset(
          centre.dx + s.width * .33 * _cos(a),
          centre.dy + s.width * .33 * _sin(a),
        ),
        p,
      );
    }
  }
}

/// About: an information mark.
class AboutPainter extends _Base {
  const AboutPainter();
  @override
  void paint(Canvas c, Size s) {
    c.drawCircle(
      s.center(Offset.zero),
      s.width * .30,
      strokeOf(MColors.concreteEdge, 1.4),
    );
    c.drawLine(
      Offset(s.width * .5, s.height * .44),
      Offset(s.width * .5, s.height * .68),
      strokeOf(MColors.rebar, 1.6),
    );
    c.drawCircle(Offset(s.width * .5, s.height * .34), 1.8, fillOf(MColors.rebar));
  }
}

double _cos(double a) => _sin(a + 1.5707963267948966);
double _sin(double a) {
  var x = a % 6.283185307179586;
  if (x > 3.141592653589793) x -= 6.283185307179586;
  final x2 = x * x;
  return x * (1 - x2 / 6 + x2 * x2 / 120 - x2 * x2 * x2 / 5040);
}

/// A framed schematic for a module tile.
class ModuleSketch extends StatelessWidget {
  const ModuleSketch(this.painter, {super.key, this.size = 44});
  final CustomPainter painter;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: painter),
  );
}

/// The adopted section of one column, drawn from the numbers the design used:
/// outline, stirrup, and the bars on each face. Bar positions come from the
/// result, so the drawing cannot disagree with the table beside it.
class ColumnRebarPainter extends _Base {
  const ColumnRebarPainter(this.group);
  final ColumnGroupResult group;

  @override
  void paint(Canvas c, Size s) {
    final b = group.bMm;
    final h = group.hMm;
    final scale = math.min((s.width - 56) / b, (s.height - 48) / h);
    final r = Rect.fromCenter(
      center: Offset(s.width / 2, s.height / 2 - 6),
      width: b * scale,
      height: h * scale,
    );
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    final cover = (group.stirrupDiaMm + 25) * scale;
    final inner = r.deflate(cover);
    c.drawRRect(
      RRect.fromRectAndRadius(inner, const Radius.circular(3)),
      strokeOf(MColors.stirrup, 1.4),
    );
    final bar = inner.deflate(group.barDiaMm * scale * 0.6);
    final rBar = math.max(2.2, group.barDiaMm * scale / 2);
    void dot(Offset p) => c.drawCircle(p, rBar, fillOf(MColors.rebar));
    final nB = group.barsPerFaceB;
    final nH = group.barsPerFaceH;
    for (var i = 1; i < nB - 1; i++) {
      final x = bar.left + bar.width * i / (nB - 1);
      dot(Offset(x, bar.top));
      dot(Offset(x, bar.bottom));
    }
    for (var i = 1; i < nH - 1; i++) {
      final y = bar.top + bar.height * i / (nH - 1);
      dot(Offset(bar.left, y));
      dot(Offset(bar.right, y));
    }
    for (final p in [
      bar.topLeft,
      bar.topRight,
      bar.bottomLeft,
      bar.bottomRight,
    ]) {
      dot(p);
    }
    dimText(
      c,
      '${b.round()}×${h.round()}',
      Offset(s.width / 2, r.bottom + 12),
      size: 9,
    );
  }
}

/// Plan of one footing, drawn from the result: the footing outline at B by L,
/// the column at b by h in the middle, and the bottom bars in both directions
/// at the spacing the design chose.
class FootingResultPainter extends _Base {
  const FootingResultPainter(this.footing);
  final FootingResult footing;

  @override
  void paint(Canvas c, Size s) {
    final f = footing;
    final b = f.sizeBM * 1000;
    final l = f.sizeLM * 1000;
    final scale = math.min((s.width - 48) / b, (s.height - 44) / l);
    final outer = Rect.fromCenter(
      center: Offset(s.width / 2, s.height / 2 - 4),
      width: b * scale,
      height: l * scale,
    );
    c.drawRect(outer, fillOf(MColors.concrete));
    c.drawRect(outer, strokeOf(MColors.concreteEdge));
    final cover = 50 * scale;
    final inner = outer.deflate(cover);

    final stepX = f.spacingB * scale;
    for (var x = inner.left + stepX; x < inner.right - 1; x += stepX) {
      c.drawLine(
        Offset(x, inner.top),
        Offset(x, inner.bottom),
        strokeOf(MColors.rebar, 0.7),
      );
    }
    final stepY = f.spacingL * scale;
    for (var y = inner.top + stepY; y < inner.bottom - 1; y += stepY) {
      c.drawLine(
        Offset(inner.left, y),
        Offset(inner.right, y),
        strokeOf(MColors.stirrup, 0.7),
      );
    }

    final col = Rect.fromCenter(
      center: outer.center,
      width: f.columnBMm * scale,
      height: f.columnHMm * scale,
    );
    c.drawRect(col, fillOf(MColors.concrete));
    c.drawRect(col, strokeOf(MColors.dimension, 1.4));

    dimText(
      c,
      '${(f.sizeBM * 1000).round()}×${(f.sizeLM * 1000).round()}',
      Offset(s.width / 2, outer.bottom + 10),
      size: 9,
    );
  }
}
