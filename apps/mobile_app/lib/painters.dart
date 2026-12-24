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
    this.bottomMain,
    this.bottomOther,
    this.topMain,
    this.topOther,
    this.bottomSpacingMm,
    this.topSpacingMm,
  });
  final double? thicknessMm;
  final double? coverMm;

  /// The bottom layer cut by the section: the bars running the other way, drawn
  /// as circles. Kept as the plain diameter and spacing for the one-way slab the
  /// older screens draw; a two-way slab passes [bottomMain] instead, which
  /// carries the count and the diameter together.
  final double? barDiameterMm;
  final double? spacingMm;

  /// A slab spanning two ways is steeled two ways, and a section through it
  /// shows both: the bars running across the cut as circles, and the bars
  /// running along it as a line at their own level. One direction on the drawing
  /// was a one-way slab drawn for a two-way floor.
  final BarLayer? bottomMain, bottomOther, topMain, topOther;

  /// The spacing of each direction, in mm. Null when the design holds none.
  final double? bottomSpacingMm, topSpacingMm;

  /// The layer the section cuts in the bottom direction: the explicit one when
  /// the screen passes it, otherwise the plain diameter and spacing.
  BarLayer? get _bottomMain =>
      bottomMain ??
      (barDiameterMm == null ? null : BarLayer(count: 1, diaMm: barDiameterMm));

  /// The spacing that belongs to the bottom direction the section cuts.
  double? get _bottomSpacing =>
      bottomMain != null ? bottomSpacingMm : (spacingMm ?? bottomSpacingMm);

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
    // The bottom layer the section cuts, and the layer running along it.
    final barY = coverY - 3;
    final topY = r.top + (r.top == coverY ? 3 : 3);
    final main = _bottomMain;
    final spacing = _bottomSpacing;
    final dotR = main?.diaMm == null ? 2.2 : (main!.diaMm! / 8).clamp(2.0, 4.0);
    if (main?.known == true && spacing != null && spacing > 0) {
      final step = (r.width / (r.width / (spacing / 4))).clamp(6.0, 24.0);
      for (var x = r.left + 6; x < r.right - 2; x += step) {
        c.drawCircle(Offset(x, barY), dotR, fillOf(MColors.rebar));
      }
    } else {
      for (var i = 1; i <= 6; i++) {
        c.drawCircle(
          Offset(r.left + r.width * i / 7, barY),
          dotR,
          fillOf(MColors.rebar),
        );
      }
    }
    // The other direction of a two-way slab: a line at its own level, because
    // the section runs along those bars instead of cutting them.
    void along(BarLayer? layer, double y) {
      if (layer == null || layer.diaMm == null || layer.diaMm! <= 0) return;
      c.drawLine(
        Offset(r.left + 4, y),
        Offset(r.right - 4, y),
        strokeOf(MColors.rebar, (layer.diaMm! / 10).clamp(0.8, 1.6)),
      );
    }

    along(bottomOther, barY - 4);
    if (topMain != null || topOther != null) {
      final topDia = topMain?.diaMm ?? topOther?.diaMm;
      final topSpacing = topSpacingMm;
      if (topDia != null && topDia > 0) {
        if (topSpacing != null && topSpacing > 0) {
          final step = (r.width / (r.width / (topSpacing / 4))).clamp(
            6.0,
            24.0,
          );
          for (var x = r.left + 6; x < r.right - 2; x += step) {
            c.drawCircle(
              Offset(x, topY + 3),
              (topDia / 8).clamp(2.0, 4.0),
              fillOf(MColors.rebar),
            );
          }
        }
      }
      along(topOther, topY);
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
      oldDelegate.showDimensions != showDimensions ||
      oldDelegate.bottomMain?.diaMm != bottomMain?.diaMm ||
      oldDelegate.bottomOther?.diaMm != bottomOther?.diaMm ||
      oldDelegate.topMain?.diaMm != topMain?.diaMm ||
      oldDelegate.topOther?.diaMm != topOther?.diaMm ||
      oldDelegate.bottomSpacingMm != bottomSpacingMm ||
      oldDelegate.topSpacingMm != topSpacingMm;
}

/// One layer of steel in a section: how many bars the engine placed, how thick,
/// the call that names them, and the dots that draw them.
///
/// The call and the dots are read from the same object. A section cannot print
/// seven bars and draw four: it draws `count` dots and its call says `count`, or
/// it draws nothing and the call is a dash. That rule is checked in
/// `test/painter_callouts_test.dart`.
class BarLayer {
  const BarLayer({this.count, this.diaMm});

  final int? count;
  final double? diaMm;

  bool get known => count != null && count! > 0 && diaMm != null && diaMm! > 0;

  /// 3T16, or a dash when the design has not given this layer.
  String get call => known ? '${count}T${_mm(diaMm!)}' : '—';

  /// The dots this layer is drawn with, inside the link.
  List<Offset> dotsIn(Rect inner, {required bool atTop}) {
    if (!known) return const [];
    final n = count!;
    final y = atTop ? inner.top + 5 : inner.bottom - 5;
    final left = inner.left + 5, right = inner.right - 5;
    if (n == 1) return [Offset((left + right) / 2, y)];
    return [
      for (var i = 0; i < n; i++)
        Offset(left + (right - left) * i / (n - 1), y),
    ];
  }
}

String _mm(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Where a beam section's lines and dots fall, worked out away from the canvas
/// so a test can count them without reading pixels.
class BeamSectionGeometry {
  const BeamSectionGeometry({
    required this.rect,
    required this.inner,
    required this.bottom,
    required this.top,
    required this.bottomDots,
    required this.topDots,
  });

  final Rect rect, inner;
  final BarLayer bottom, top;
  final List<Offset> bottomDots, topDots;

  List<Offset> get dots => [...bottomDots, ...topDots];
}

/// The box a section is drawn in: its proportions are the section's own.
///
/// A section drawn to a shape of its own tells the reader the wrong thing about
/// the member - a 250 x 500 beam drawn wide and short says 500 wide and 250
/// deep, and the dimensions printed beside it then contradict the picture. So
/// the drawn width and height keep the ratio of the two dimensions, and the
/// scale is the one that fits the longer side into the room the card leaves.
///
/// There is no minimum thickness: a slender section is drawn slender. The floor
/// is the bar and link line weights, which are in pixels and do not scale, so a
/// section narrower than a link's own thickness is a section drawn at a scale
/// nothing can read - the caller keeps it above that by giving the card room.
({double w, double h}) sectionBox(
  Size s,
  double? bMm,
  double? hMm, {
  double left = 48,
  double right = 28,
  double top = 30,
  double bottom = 40,
}) {
  final availW = math.max(8.0, s.width - left - right);
  final availH = math.max(8.0, s.height - top - bottom);
  if (bMm == null || hMm == null || bMm <= 0 || hMm <= 0) {
    return (w: availW, h: availH);
  }
  final k = math.min(availW / bMm, availH / hMm);
  return (w: bMm * k, h: hMm * k);
}

BeamSectionGeometry beamSectionGeometry(
  Size s, {
  double? widthMm,
  double? depthMm,
  BarLayer bottom = const BarLayer(),
  BarLayer top = const BarLayer(),
}) {
  final box = sectionBox(s, widthMm, depthMm);
  final r = Rect.fromCenter(
    center: Offset(s.width / 2, s.height / 2 - 4),
    width: box.w,
    height: box.h,
  );
  final inner = r.deflate(7);
  return BeamSectionGeometry(
    rect: r,
    inner: inner,
    bottom: bottom,
    top: top,
    bottomDots: bottom.dotsIn(inner, atTop: false),
    topDots: top.dotsIn(inner, atTop: true),
  );
}

/// Beam: section with the link, the two layers of steel, the cover face and the
/// dimensions the section was designed to.
class BeamSectionPainter extends _Base {
  const BeamSectionPainter({
    this.widthMm,
    this.depthMm,
    this.coverMm,
    this.bottom = const BarLayer(),
    this.top = const BarLayer(),
    this.linkDiaMm,
    this.linkSpacingMm,
  });

  final double? widthMm;
  final double? depthMm;
  final double? coverMm;
  final BarLayer bottom, top;
  final double? linkDiaMm;
  final double? linkSpacingMm;

  String get linkCall => (linkDiaMm == null || linkDiaMm! <= 0)
      ? '—'
      : 'T${_mm(linkDiaMm!)}'
            '${linkSpacingMm != null && linkSpacingMm! > 0 ? '@${_mm(linkSpacingMm!)}' : ''}';

  @override
  void paint(Canvas c, Size s) {
    final g = beamSectionGeometry(
      s,
      widthMm: widthMm,
      depthMm: depthMm,
      bottom: bottom,
      top: top,
    );
    final r = g.rect;
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    c.drawRect(r.deflate(3), strokeOf(MColors.coverFace, 1.4));
    c.drawRect(g.inner, strokeOf(MColors.stirrup, 1.2));
    for (final p in g.dots) {
      c.drawCircle(p, 2.4, fillOf(MColors.rebar));
    }

    // b under the section, h at its left, the cover from the face to the link.
    if (widthMm != null) {
      dimLine(
        c,
        Offset(r.left, r.bottom + 24),
        Offset(r.right, r.bottom + 24),
        'b = ${_mm(widthMm!)}',
      );
    }
    if (depthMm != null) {
      dimLine(
        c,
        Offset(r.left - 14, r.top),
        Offset(r.left - 14, r.bottom),
        'h = ${_mm(depthMm!)}',
        horizontal: false,
      );
    }
    if (coverMm != null) {
      dimText(
        c,
        'c = ${_mm(coverMm!)}',
        Offset(r.right + 5, r.bottom + 4),
        size: 8,
      );
    }

    // The calls, each beside the layer it names.
    dimText(c, g.top.call, Offset(r.left, r.top - 11), size: 9);
    dimText(c, g.bottom.call, Offset(r.left, r.bottom + 3), size: 9);
    dimText(c, linkCall, Offset(r.right - 34, r.top - 11), size: 9);
  }
}

/// Where a column section's lines and dots fall.
class ColumnSectionGeometry {
  const ColumnSectionGeometry({
    required this.rect,
    required this.inner,
    required this.barsPerFaceB,
    required this.barsPerFaceH,
    required this.barDiaMm,
    required this.dots,
  });

  final Rect rect, inner;
  final int? barsPerFaceB, barsPerFaceH;
  final double? barDiaMm;
  final List<Offset> dots;

  bool get known =>
      barsPerFaceB != null &&
      barsPerFaceH != null &&
      barsPerFaceB! > 1 &&
      barsPerFaceH! > 1 &&
      barDiaMm != null &&
      barDiaMm! > 0;

  /// The perimeter count the cage is made of: a corner is counted once.
  int? get count => known ? 2 * barsPerFaceB! + 2 * barsPerFaceH! - 4 : null;

  /// 8T16, or a dash when the design has not given the cage.
  String get call => count == null ? '—' : '${count}T${_mm(barDiaMm!)}';
}

ColumnSectionGeometry columnSectionGeometry(
  Size s, {
  double? widthMm,
  double? depthMm,
  int? barsPerFaceB,
  int? barsPerFaceH,
  double? barDiaMm,
}) {
  final box = sectionBox(s, widthMm, depthMm);
  final r = Rect.fromCenter(
    center: Offset(s.width / 2, s.height / 2 - 4),
    width: box.w,
    height: box.h,
  );
  final inner = r.deflate(6);
  final dots = <Offset>[];
  final nB = barsPerFaceB, nH = barsPerFaceH;
  if (nB != null &&
      nH != null &&
      nB > 1 &&
      nH > 1 &&
      barDiaMm != null &&
      barDiaMm > 0) {
    for (var i = 0; i < nB; i++) {
      final x = inner.left + inner.width * i / (nB - 1);
      dots.add(Offset(x, inner.top));
      dots.add(Offset(x, inner.bottom));
    }
    for (var i = 1; i < nH - 1; i++) {
      final y = inner.top + inner.height * i / (nH - 1);
      dots.add(Offset(inner.left, y));
      dots.add(Offset(inner.right, y));
    }
  }
  return ColumnSectionGeometry(
    rect: r,
    inner: inner,
    barsPerFaceB: barsPerFaceB,
    barsPerFaceH: barsPerFaceH,
    barDiaMm: barDiaMm,
    dots: dots,
  );
}

/// Column: section with the cage, the cover face and the dimensions.
class ColumnSectionPainter extends _Base {
  const ColumnSectionPainter({
    this.widthMm,
    this.depthMm,
    this.coverMm,
    this.barsPerFaceB,
    this.barsPerFaceH,
    this.barDiaMm,
    this.linkDiaMm,
    this.linkSpacingMm,
  });

  final double? widthMm;
  final double? depthMm;
  final double? coverMm;
  final int? barsPerFaceB;
  final int? barsPerFaceH;
  final double? barDiaMm;
  final double? linkDiaMm;
  final double? linkSpacingMm;

  String get linkCall => (linkDiaMm == null || linkDiaMm! <= 0)
      ? '—'
      : 'T${_mm(linkDiaMm!)}'
            '${linkSpacingMm != null && linkSpacingMm! > 0 ? '@${_mm(linkSpacingMm!)}' : ''}';

  @override
  void paint(Canvas c, Size s) {
    final g = columnSectionGeometry(
      s,
      widthMm: widthMm,
      depthMm: depthMm,
      barsPerFaceB: barsPerFaceB,
      barsPerFaceH: barsPerFaceH,
      barDiaMm: barDiaMm,
    );
    final r = g.rect;
    c.drawRect(r, fillOf(MColors.concrete));
    c.drawRect(r, strokeOf(MColors.concreteEdge));
    c.drawRect(r.deflate(3), strokeOf(MColors.coverFace, 1.4));
    c.drawRect(g.inner, strokeOf(MColors.stirrup, 1.2));
    for (final p in g.dots) {
      c.drawCircle(p, 2.2, fillOf(MColors.rebar));
    }

    if (widthMm != null) {
      dimLine(
        c,
        Offset(r.left, r.bottom + 24),
        Offset(r.right, r.bottom + 24),
        'b = ${_mm(widthMm!)}',
      );
    }
    if (depthMm != null) {
      dimLine(
        c,
        Offset(r.left - 14, r.top),
        Offset(r.left - 14, r.bottom),
        'h = ${_mm(depthMm!)}',
        horizontal: false,
      );
    }
    if (coverMm != null) {
      dimText(
        c,
        'c = ${_mm(coverMm!)}',
        Offset(r.right + 5, r.bottom + 4),
        size: 8,
      );
    }
    dimText(c, g.call, Offset(r.left, r.top - 11), size: 9);
    dimText(c, linkCall, Offset(r.right - 34, r.top - 11), size: 9);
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
    c.drawCircle(
      Offset(s.width * .5, s.height * .34),
      1.8,
      fillOf(MColors.rebar),
    );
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
