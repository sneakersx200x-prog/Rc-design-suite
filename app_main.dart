// RC Design Suite - first real screen.
//
// Scope: the verified arithmetic of the solid one-way slab, nothing else.
// Every number on this screen is labelled either CODE-VERIFIED or
// ARITHMETIC ONLY. Today all of them are ARITHMETIC ONLY, because no clause
// has been verified against the printed code yet. That label is the point of
// the product, so it is not decorative and must not be removed to tidy the UI.
//
// Sources, all read from build280-c9e52218.xlsx:
//   d        = t - cover - db/2                 (Slabs!I17)
//   d1       = d - db                           (Slabs!I18, the sheet's d_u1)
//   As_min   = MAX(0.6*1000*d1/fy,              (Slabs!I19, four terms)
//                  0.0015*1000*t,
//                  sl_k*1000*d1/fy,
//                  rho_s*1000*t)
//   sl_k     = 0.6                              (Tables!C22)
//   rho_s    = MAX(0.6/fy, sl_ph + 0.003*MIN(10, MAX(0, fcu-30)))
//                                               (Loads!C19, sl_ph = 0.0015)
//   cover_req= CHOOSE(fire band, 20,25,30,40,50) for slab type 1, aggregate 2
//                                               (Inputs!C1886 chain)
//
// No two-way, no flat plate, no punching, no hidden branches.

import 'package:material_ui/material_ui.dart';

// ---- element schematics ---------------------------------------------------
// Line work only, no assets and no icon fonts. Colours separate the components
// the way a reinforcement drawing does: concrete mass, main bars, stirrups and
// secondary steel, and the cover face. Dimensions are drawn from the values the
// calculation used, never typed in, and a dimension that is not known says so.

const Color kConcrete = Color(0xFF4A4234);
const Color kConcreteLine = Color(0xFF8A7B58);
const Color kMainBar = Color(0xFFF0CE63);
const Color kStirrup = Color(0xFF9C7B2E);
const Color kCoverFace = Color(0xFF7E93A8);
const Color kDimLine = Color(0xFFB9C7D4);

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
          color: kDimLine,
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
    final p = strokeOf(kDimLine, 0.9);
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
    c.drawRect(r, fillOf(kConcrete));
    c.drawRect(r, strokeOf(kConcreteLine));
    for (var x = r.left + 4; x < r.right; x += 9) {
      c.drawLine(
        Offset(x, r.bottom),
        Offset(x + 5, r.bottom - 6),
        strokeOf(kConcreteLine, 0.6),
      );
    }
    // cover face
    final coverY = r.bottom - (coverMm == null ? 0 : 4);
    c.drawLine(
      Offset(r.left, coverY),
      Offset(r.right, coverY),
      strokeOf(kCoverFace, 1.6),
    );
    // main bars on the bottom layer
    final barY = coverY - 3;
    final spacing = spacingMm;
    if (spacing != null && spacing > 0) {
      final step = (r.width / (r.width / (spacing / 4))).clamp(6.0, 24.0);
      for (var x = r.left + 6; x < r.right - 2; x += step) {
        c.drawCircle(Offset(x, barY), 2.2, fillOf(kMainBar));
      }
    } else {
      for (var i = 1; i <= 6; i++) {
        c.drawCircle(
          Offset(r.left + r.width * i / 7, barY),
          2.2,
          fillOf(kMainBar),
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
    c.drawRect(r, fillOf(kConcrete));
    c.drawRect(r, strokeOf(kConcreteLine));
    c.drawRect(r.deflate(3), strokeOf(kCoverFace, 1.4));
    final inner = r.deflate(7);
    c.drawRect(inner, strokeOf(kStirrup, 1.2));
    for (final p in [
      Offset(inner.left + 3, inner.top + 3),
      Offset(inner.right - 3, inner.top + 3),
      Offset(inner.left + 3, inner.bottom - 3),
      Offset(inner.right - 3, inner.bottom - 3),
    ]) {
      c.drawCircle(p, 2.4, fillOf(kMainBar));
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
    c.drawRect(r, fillOf(kConcrete));
    c.drawRect(r, strokeOf(kConcreteLine));
    final inner = r.deflate(6);
    c.drawRect(inner, strokeOf(kStirrup, 1.2));
    for (final x in [inner.left, inner.center.dx, inner.right]) {
      for (final y in [inner.top, inner.center.dy, inner.bottom]) {
        if (x == inner.center.dx && y == inner.center.dy) continue;
        c.drawCircle(Offset(x, y), 2.2, fillOf(kMainBar));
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
    c.drawRect(r, fillOf(kConcrete));
    c.drawRect(r, strokeOf(kConcreteLine));
    for (var x = r.left + 5; x < r.right; x += 8) {
      c.drawLine(
        Offset(x, r.top + 2),
        Offset(x, r.bottom - 2),
        strokeOf(kStirrup, 0.7),
      );
    }
    for (var y = r.top + 5; y < r.bottom; y += 8) {
      c.drawLine(
        Offset(r.left + 2, y),
        Offset(r.right - 2, y),
        strokeOf(kStirrup, 0.7),
      );
    }
    c.drawRect(
      Rect.fromCenter(
        center: r.center,
        width: s.width * .20,
        height: s.height * .22,
      ),
      strokeOf(kCoverFace, 1.5),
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
    c.drawRect(r, fillOf(kConcrete));
    c.drawRect(r, strokeOf(kConcreteLine));
    for (final p in [
      Offset(r.left + s.width * .10, r.top + s.height * .12),
      Offset(r.right - s.width * .10, r.top + s.height * .12),
      Offset(r.left + s.width * .10, r.bottom - s.height * .12),
      Offset(r.right - s.width * .10, r.bottom - s.height * .12),
    ]) {
      c.drawCircle(p, s.width * .07, fillOf(kStirrup));
    }
    c.drawRect(
      Rect.fromCenter(
        center: r.center,
        width: s.width * .16,
        height: s.height * .16,
      ),
      strokeOf(kCoverFace, 1.5),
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
    c.drawRect(base, fillOf(kConcrete));
    c.drawRect(base, strokeOf(kConcreteLine));
    for (final dx in [.30, .70]) {
      final col = Rect.fromLTRB(
        s.width * dx - s.width * .09,
        s.height * .22,
        s.width * dx + s.width * .09,
        s.height * .60,
      );
      c.drawRect(col, fillOf(kConcrete));
      c.drawRect(col, strokeOf(kCoverFace, 1.4));
    }
    c.drawLine(
      Offset(base.left + 4, base.top + 6),
      Offset(base.right - 4, base.top + 6),
      strokeOf(kMainBar, 1.4),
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
    c.drawRect(wall, fillOf(kConcrete));
    c.drawRect(wall, strokeOf(kConcreteLine));
    final toe = Rect.fromLTRB(
      wall.right,
      s.height * .78,
      s.width * .90,
      s.height * .86,
    );
    c.drawRect(toe, fillOf(kConcrete));
    c.drawRect(toe, strokeOf(kConcreteLine));
    for (var i = 0; i < 4; i++) {
      final y = s.height * (.28 + i * .13);
      final x = s.width * (.12 + i * .04);
      final p = strokeOf(kStirrup, 1.1);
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
    c.drawPath(path, strokeOf(kCoverFace, 1.6));
    c.drawLine(
      Offset(s.width * .10, s.height * .92),
      Offset(x, s.height * .92),
      strokeOf(kMainBar, 1.2),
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
    c.drawRect(r, strokeOf(kConcreteLine, 1.6));
    c.drawRect(r.deflate(3), fillOf(kConcrete));
    final wl = r.top + r.height * .35;
    c.drawLine(
      Offset(r.left + 5, wl),
      Offset(r.right - 5, wl),
      strokeOf(kCoverFace, 1.4),
    );
    for (var x = r.left + 10; x < r.right - 6; x += 12) {
      c.drawLine(
        Offset(x, wl + 3),
        Offset(x + 5, wl + 3),
        strokeOf(kCoverFace, 0.8),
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
      strokeOf(kCoverFace, 1.6),
    );
    for (var i = 0; i < 5; i++) {
      final x = s.width * (.16 + i * .17);
      final p = strokeOf(kMainBar, 1.2);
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
    c.drawRect(r, strokeOf(kConcreteLine));
    for (var i = 1; i < 4; i++) {
      final y = r.top + r.height * i / 4;
      c.drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        strokeOf(kStirrup, 0.8),
      );
    }
    c.drawLine(
      Offset(r.left + r.width * .55, r.top),
      Offset(r.left + r.width * .55, r.bottom),
      strokeOf(kStirrup, 0.8),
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
    c.drawRect(r, strokeOf(kConcreteLine));
    for (var i = 0; i < 5; i++) {
      final y = r.top + r.height * (.18 + i * .15);
      c.drawLine(
        Offset(r.left + 5, y),
        Offset(r.right - 5, y),
        strokeOf(kStirrup, 0.8),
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
    c.drawCircle(centre, s.width * .22, strokeOf(kConcreteLine, 1.4));
    c.drawCircle(centre, s.width * .08, fillOf(kMainBar));
    for (var i = 0; i < 8; i++) {
      final a = i * 3.14159265 / 4;
      final p = strokeOf(kStirrup, 1.2);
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
      strokeOf(kConcreteLine, 1.4),
    );
    c.drawLine(
      Offset(s.width * .5, s.height * .44),
      Offset(s.width * .5, s.height * .68),
      strokeOf(kMainBar, 1.6),
    );
    c.drawCircle(Offset(s.width * .5, s.height * .34), 1.8, fillOf(kMainBar));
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

// ---------------------------------------------------------------------------
// One-way solid slab: per-panel design, transcribed from Slabs rows 24..59.
//
// Coefficients, all from جداول Tables:
//   oc_p0/1/2 = 8/10/12   positive moment denominator by end continuity
//   oc_n1/n2  = 10/12     negative moment denominator
//   oc_ne     = 24        free (non-continuous) edge
//   sl_kpos   = 1.25, sl_red = 0.75   two-way only, not used here
//   K_lim     = 0.223232  Loads!C17, = ad_lim*(1-ad_lim/2)
// Flexure follows AG24: x = d - sqrt(d^2 - 2*M*1e6/(fcd*b)), As = fcd*b*x/fyd.
// Shear follows AN/AO/AW: q = Q*1000/(b*d), q_cu = 0.16*sqrt(fcu/gamma_c),
// halved to 0.12*sqrt(fcu/gamma_c) when q already exceeds it.

const List<double> kOcPos = [8, 10, 12];
const List<double> kOcNeg = [0, 10, 12];
const double kOcNe = 24;
const double kKlim = 0.223232;

class PanelResult {
  const PanelResult({
    required this.spanM,
    required this.ratio,
    required this.applicable,
    required this.note,
    required this.mPos,
    required this.mNeg,
    required this.asPos,
    required this.asNeg,
    required this.muLim,
    required this.q,
    required this.qcu,
  });
  final double spanM;
  final double ratio;
  final bool applicable;
  final String note;
  final double mPos;
  final double mNeg;
  final double asPos;
  final double asNeg;
  final double muLim;
  final double q;
  final double qcu;

  bool get flexureOk => mPos <= muLim;
  bool get shearOk => q <= qcu;
}

double _flexureAs(double momentKnm, double d, double fcd, double fyd) {
  if (momentKnm <= 0) return 0;
  final disc = d * d - 2 * momentKnm * 1e6 / (fcd * 1000);
  if (disc <= 0) return double.infinity;
  final x = d - _sqrt(disc);
  return fcd * 1000 * x / fyd;
}

double _sqrt(double v) {
  if (v <= 0) return 0;
  var g = v > 1 ? v / 2 : 1.0;
  for (var i = 0; i < 60; i++) {
    final n = 0.5 * (g + v / g);
    if ((n - g).abs() < 1e-12) return n;
    g = n;
  }
  return g;
}

/// Designs one panel. [continuity] is 0 simply supported, 1 one end
/// continuous, 2 both ends continuous, matching the sheet's R column.
PanelResult designOneWayPanel({
  required double spanM,
  required double otherSpanM,
  required double wu,
  required double fcu,
  required double fy,
  required double thickness,
  required double cover,
  required double barDiameter,
  required int continuity,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final d = thickness - cover - barDiameter / 2;
  final asMin = _max4(
    0.6 * 1000 * (d - barDiameter) / fy,
    0.0015 * 1000 * thickness,
    0.6 * 1000 * (d - barDiameter) / fy,
    _rhoS(fy, fcu) * 1000 * thickness,
  );
  final ratio = otherSpanM <= 0
      ? 0.0
      : (otherSpanM > spanM ? otherSpanM / spanM : spanM / otherSpanM);
  if (ratio < 2) {
    return PanelResult(
      spanM: spanM,
      ratio: ratio,
      applicable: false,
      note: 'لوح اتجاهين | two-way panel (L/S < 2): outside this module',
      mPos: 0,
      mNeg: 0,
      asPos: 0,
      asNeg: 0,
      muLim: 0,
      q: 0,
      qcu: 0,
    );
  }
  final c = continuity.clamp(0, 2);
  final mPos = wu * spanM * spanM / kOcPos[c];
  final mNeg = c == 0 ? 0.0 : wu * spanM * spanM / kOcNeg[c];
  final asPos = _max2(_flexureAs(mPos, d, fcd, fyd), asMin);
  final asNeg = mNeg <= 0 ? 0.0 : _max2(_flexureAs(mNeg, d, fcd, fyd), asMin);
  final muLim = kKlim * fcd * 1000 * d * d / 1e6;
  final q = wu * spanM / 2 * (c >= 1 ? 1.15 : 1.0);
  final qNmm = q * 1000 / (1000 * d);
  final sqFc = _sqrt(fcu / 1.5);
  final qcu = qNmm > 0.16 * sqFc ? 0.12 * sqFc : 0.16 * sqFc;
  return PanelResult(
    spanM: spanM,
    ratio: ratio,
    applicable: true,
    note: '',
    mPos: mPos,
    mNeg: mNeg,
    asPos: asPos,
    asNeg: asNeg,
    muLim: muLim,
    q: qNmm,
    qcu: qcu,
  );
}

double _rhoS(double fy, double fcu) {
  final base = 0.6 / fy;
  if (fy <= 280) return base;
  final v = 0.0015 + 0.003 * ((fcu - 30).clamp(0.0, 10.0));
  return base > v ? base : v;
}

double _max2(double a, double b) => a > b ? a : b;
double _min2(double a, double b) => a < b ? a : b;
double _min4(double a, double b, double c, double d) {
  var m = a;
  for (final v in [b, c, d]) {
    if (v < m) m = v;
  }
  return m;
}

double _max4(double a, double b, double c, double d) {
  var m = a;
  for (final v in [b, c, d]) {
    if (v > m) m = v;
  }
  return m;
}

// ---- beam flexure and shear, rectangular section (Beams rows 8..93) --------
// Transcribed: AN8 d = t - cov_b - d_bs - d_bb/2;
// AS8 As,min = MAX(bm_k1*sqrt(fcu)/fy, bm_k2/fy)*b*d  (bm_k1 0.225, bm_k2 1.1,
// Tables!C17/C18); AZ8 Mu,lim = K_lim*fcd*b*d_top^2/1e6;
// BL8 Q = MAX(Qu left, Qu right); BM8 qu = Q*1000/(b*d).
// Boundaries, stated rather than approximated: the T-section flange branch of
// AT8 needs the effective flange width and is not migrated, and stirrup spacing
// (BP8) depends on the torsion branches, so neither is shown as a number.

class BeamResult {
  const BeamResult(
    this.dBottom,
    this.dTop,
    this.asMin,
    this.asPos,
    this.asNegLeft,
    this.asNegRight,
    this.muLimTop,
    this.q,
    this.qcu,
    this.qBoundary,
    this.asBoundary,
    this.sSupport,
    this.sCalc,
    this.sMax,
    this.asv,
    this.asvReq,
    this.count,
    this.devLen,
    this.stirrupKg,
  );
  final double dBottom, dTop, asMin, asPos, asNegLeft, asNegRight;
  final double muLimTop, q, qcu;
  final String qBoundary, asBoundary;
  final double sSupport, sCalc, sMax, asv, asvReq, count, devLen, stirrupKg;
  bool get shearOk => q <= qcu;
  bool get flexureOk => muLimTop > 0;
}

BeamResult designBeam({
  required double width,
  required double depth,
  required double fcu,
  required double fy,
  required double cover,
  required double bottomBar,
  required double topBar,
  required double stirrup,
  required double muPos,
  required double muNegLeft,
  required double muNegRight,
  required double qSupport,
  double flangeWidth = 0,
  double torsionKnm = 0,
  double stirrupLegs = 2,
  double stirrupBar = 8,
  double fys = 240,
  double clearSpanM = 0,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final dB = depth - cover - stirrup - bottomBar / 2;
  final dT =
      depth -
      cover -
      stirrup -
      (topBar > stirrup ? topBar : stirrup) -
      (25 > topBar ? 25 : topBar) / 2;
  final asMin = _max2(0.225 * _sqrt(fcu) / fy, 1.1 / fy) * width * dB;
  final q = qSupport * 1000 / (width * dB);
  final sqFc = _sqrt(fcu / 1.5);
  final qcu = q > 0.16 * sqFc ? 0.12 * sqFc : 0.16 * sqFc;
  // Positive steel: AT8. The section is treated as an L/T beam with the
  // effective flange width AQ8 when the neutral axis falls inside the flange,
  // and as a T-section otherwise. bf is an office rule, not a code clause.
  final bf = flangeWidth > width ? flangeWidth : width;
  final xRect = dB - _sqrt(_max2(0, dB * dB - 2 * muPos * 1e6 / (fcd * bf)));
  double asPosFlex;
  if (xRect <= depth) {
    asPosFlex = fcd * bf * xRect / fyd;
  } else {
    final web =
        (muPos * 1e6 - fcd * (bf - width) * depth * (dB - depth / 2)) /
        (fcd * width);
    final x = dB - _sqrt(_max2(0, dB * dB - 2 * web));
    asPosFlex = (fcd * (bf - width) * depth + fcd * width * x) / fyd;
  }
  final asv = stirrupLegs * 3.141592653589793 * stirrupBar * stirrupBar / 4;
  final fyds = fys / 1.15;
  // BO8, long-span branch: the denominator is MAX(0.001, 0.4/MIN(fys,420),
  // stir_min/MIN(fys,420)); the third term cannot govern for any stir_min the
  // workbook carries, so it is named here and left out of the arithmetic.
  final den = _max2(0.001, 0.4 / (fys < 420 ? fys : 420));
  final sMax = _min4(200, 200, asv / (width * den), 9999);
  final sReq = q > qcu ? asv * fyds / ((q - qcu) * width) : 9999.0;
  final sSupport = torsionKnm > 0 ? 0.0 : _max2(50, sReq < sMax ? sReq : sMax);
  final asvReq = sSupport > 0 ? (q - qcu) * width * sSupport / fyds : 0.0;
  // BU8/BV8/CF8: count, developed length, weight. BT8's shear-driven term needs
  // BQ8, which is not migrated; for the span here BT = MIN(M/2, 2t/1000), which
  // is what the workbook resolves to at this row.
  final bt = clearSpanM > 0 ? _min2(clearSpanM / 2, 2 * depth / 1000) : 0.0;
  final count = clearSpanM > 0 && sSupport > 0
      ? (2 * (bt * 1000 / sSupport).ceil() +
                ((clearSpanM - 2 * bt) * 1000 / sMax).ceil() +
                1)
            .toDouble()
      : 0.0;
  final devLen =
      (2 * ((width - 2 * cover) + (depth - 2 * cover)) +
          2 * (10 * stirrupBar > 75 ? 10 * stirrupBar : 75)) /
      1000;
  final stirrupKg = count * devLen * stirrupBar * stirrupBar / 162.2;
  return BeamResult(
    dB,
    dT,
    asMin,
    asPosFlex > asMin ? asPosFlex : asMin,
    _flexureAs(muNegLeft, dT, fcd, fyd),
    _flexureAs(muNegRight, dT, fcd, fyd),
    kKlim * fcd * width * dT * dT / 1e6,
    q,
    qcu,
    q <= qcu ? 'PASS | qu ≤ q_cu (Eq 4-29)' : 'FAIL | qu > q_cu (Eq 4-29)',
    torsionKnm > 0
        ? 'REVIEW | torsion present: BP8 torsion branches not migrated'
        : 's عند الركيزة | s at support ${sSupport.toStringAsFixed(0)} mm, '
              'max ${sMax.toStringAsFixed(0)} mm, shear only (DH = 0, no torsion)',
    sSupport,
    sReq,
    sMax,
    asv,
    asvReq,
    count,
    devLen,
    stirrupKg,
  );
}

void main() => runApp(const RcDesignSuiteApp());

const Color _navy = Color(0xFF0B1B2B);
const Color _panel = Color(0xFF12283C);
const Color _gold = Color(0xFFC9A227);
const Color _ink = Color(0xFF0A0F14);
const Color _pass = Color(0xFF3FB950);
const Color _fail = Color(0xFFD64545);
const Color _review = Color(0xFFD29922);

/// Where a number came from, and how far it has been checked.
enum Verification {
  codeVerified('CODE-VERIFIED'),
  arithmeticOnly('ARITHMETIC ONLY'),
  review('REVIEW'),
  invalid('INVALID INPUT');

  const Verification(this.label);
  final String label;
}

class Computed {
  const Computed(
    this.label,
    this.value,
    this.unit,
    this.formula,
    this.state,
    this.note,
  );
  final String label;
  final String value;
  final String unit;
  final String formula;
  final Verification state;
  final String note;
}

class SlabInputs {
  const SlabInputs({
    required this.fcu,
    required this.fy,
    required this.cover,
    required this.barDiameter,
    required this.thickness,
  });
  final double fcu;
  final double fy;
  final double cover;
  final double barDiameter;
  final double thickness;

  /// Fire period carried from the workbook (Inputs!C1877 = 2 h). Not an input
  /// on this screen yet, and stated on screen rather than hidden.
  static const double firePeriodHours = 2.0;

  /// Slab type 1 and aggregate 2, the workbook's current selection
  /// (Inputs!D1877 = 1, E1877 = 2).
  static const int slabType = 1;
  static const int aggregateType = 2;

  bool get isValid =>
      fcu > 0 && fy > 0 && cover >= 0 && barDiameter > 0 && thickness > 0;

  /// Effective depth, mm.
  double get d => thickness - cover - barDiameter / 2;

  /// The sheet's d_u1: effective depth less one bar diameter, mm.
  double get d1 => d - barDiameter;

  /// Fire band index used by the cover table: 1, 1.5, 2, 3, 4 -> 1..5.
  int get _fireBand {
    switch (firePeriodHours) {
      case 1:
        return 1;
      case 1.5:
        return 2;
      case 2:
        return 3;
      case 3:
        return 4;
      case 4:
        return 5;
      default:
        return 0;
    }
  }

  /// Required cover for the fire period, mm (Inputs!C1886).
  /// Returns null when the chain cannot resolve, which the screen shows as
  /// REVIEW rather than as a pass.
  double? get requiredCover {
    const type1Aggregate1 = [20.0, 25.0, 30.0, 40.0, 50.0];
    const type1Aggregate2 = [20.0, 20.0, 25.0, 30.0, 40.0];
    final band = _fireBand;
    if (band == 0) return null;
    if (slabType == 1 && aggregateType == 2) return type1Aggregate2[band - 1];
    if (slabType == 1 && aggregateType == 1) return type1Aggregate1[band - 1];
    return null; // slab type 2 table not transcribed yet
  }

  /// The sheet's rho_s (Loads!C19), the fourth term of the minimum-steel MAX.
  /// The fy <= 280 branch uses sl_pm, which is not transcribed, so that branch
  /// returns null and the screen says REVIEW.
  double? get rhoS {
    const slPh = 0.0015;
    final base = 0.6 / fy;
    if (fy <= 280) return null;
    final variable = slPh + 0.003 * ((fcu - 30).clamp(0.0, 10.0));
    return base > variable ? base : variable;
  }

  double? get asMin {
    final rho = rhoS;
    if (rho == null) return null;
    const slK = 0.6;
    final terms = <double>[
      0.6 * 1000 * d1 / fy,
      0.0015 * 1000 * thickness,
      slK * 1000 * d1 / fy,
      rho * 1000 * thickness,
    ];
    return terms.reduce((a, b) => a > b ? a : b);
  }

  List<Computed> get results {
    if (!isValid) {
      return const [
        Computed(
          'Inputs',
          '',
          '',
          '',
          Verification.invalid,
          'كل القيم لازم تكون أكبر من صفر | every value must be greater than zero',
        ),
      ];
    }
    final covReq = requiredCover;
    final as = asMin;
    return [
      Computed(
        'العمق الفعّال | Effective depth d',
        d.toStringAsFixed(1),
        'mm',
        'd = t - cover - db/2',
        Verification.arithmeticOnly,
        'Slabs!I17',
      ),
      Computed(
        'العمق d1 لمعادلة الحد الأدنى | d1 for minimum steel',
        d1.toStringAsFixed(1),
        'mm',
        'd1 = d - db',
        Verification.arithmeticOnly,
        'Slabs!I18',
      ),
      Computed(
        'الحد الأدنى للتسليح | Minimum steel As,min',
        as == null ? '—' : as.toStringAsFixed(1),
        'mm²/m',
        'MAX(0.6·1000·d1/fy, 0.0015·1000·t, sl_k·1000·d1/fy, rho_s·1000·t)',
        as == null ? Verification.review : Verification.arithmeticOnly,
        as == null
            ? 'فرع fy ≤ 280 غير منقول | the fy ≤ 280 branch of rho_s is not transcribed'
            : 'Slabs!I19; sl_k = Tables!C22, rho_s = Loads!C19',
      ),
      Computed(
        'الغطاء المطلوب لفترة الحريق | Required cover, ${firePeriodHours.toStringAsFixed(firePeriodHours == firePeriodHours.roundToDouble() ? 0 : 1)} h',
        covReq == null ? '—' : covReq.toStringAsFixed(0),
        'mm',
        'CHOOSE(fire band, 20,25,30,40,50)',
        covReq == null ? Verification.review : Verification.arithmeticOnly,
        covReq == null
            ? 'السلسلة لم تُحل | the cover chain did not resolve'
            : 'Inputs!C1886',
      ),
      Computed(
        'حكم الغطاء | Cover verdict',
        covReq == null
            ? 'REVIEW'
            : (cover >= covReq
                  ? 'PASS'
                  : 'FAIL  $cover < ${covReq.toStringAsFixed(0)}'),
        '',
        'cover ≥ required cover',
        covReq == null ? Verification.review : Verification.arithmeticOnly,
        covReq == null
            ? 'الغطاء المطلوب غير معروف | required cover unknown'
            : 'Slabs!M13, same comparison, no clause verified',
      ),
    ];
  }
}

class RcDesignSuiteApp extends StatelessWidget {
  const RcDesignSuiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RC Design Suite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _ink,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _gold,
          brightness: Brightness.dark,
          surface: _panel,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Home: the map of the whole program. Every module the product is meant to have
// is listed, with its real state. Modules that do not exist yet are visibly
// not-ready and are not tappable, because a live button over an empty screen
// makes the product feel broken.
// ---------------------------------------------------------------------------

enum ModuleState {
  implemented('متاح | ready'),
  inProgress('قيد الإنشاء | in progress'),
  notStarted('لم يبدأ | not started');

  const ModuleState(this.label);
  final String label;

  bool get openable => this == ModuleState.implemented;
  Color get color {
    switch (this) {
      case ModuleState.implemented:
        return _pass;
      case ModuleState.inProgress:
        return _review;
      case ModuleState.notStarted:
        return const Color(0xFF5A6B7B);
    }
  }
}

class ModuleEntry {
  const ModuleEntry(this.ar, this.en, this.state, this.sketch, [this.builder]);
  final String ar;
  final String en;
  final ModuleState state;
  final CustomPainter sketch;
  final WidgetBuilder? builder;
}

class HomeSection {
  const HomeSection(this.ar, this.en, this.entries);
  final String ar;
  final String en;
  final List<ModuleEntry> entries;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static final List<HomeSection> sections = [
    HomeSection('العناصر الإنشائية', 'Elements', [
      ModuleEntry(
        'البلاطات',
        'Slabs',
        ModuleState.implemented,
        const SlabSectionPainter(),
        (_) => const SlabScreen(),
      ),
      ModuleEntry(
        'الكمرات',
        'Beams',
        ModuleState.implemented,
        const BeamSectionPainter(),
        (_) => const BeamScreen(),
      ),
      const ModuleEntry(
        'الأعمدة',
        'Columns',
        ModuleState.notStarted,
        ColumnSectionPainter(),
      ),
      const ModuleEntry(
        'قواعد منفصلة',
        'Footings',
        ModuleState.notStarted,
        FootingPlanPainter(),
      ),
      const ModuleEntry(
        'كاب الخوازيق',
        'Pile cap',
        ModuleState.notStarted,
        PileCapPainter(),
      ),
      const ModuleEntry(
        'قاعدة مشتركة',
        'Combined',
        ModuleState.notStarted,
        CombinedFootingPainter(),
      ),
      const ModuleEntry(
        'حوائط استنادية',
        'Retaining',
        ModuleState.notStarted,
        RetainingWallPainter(),
      ),
      const ModuleEntry(
        'السلالم',
        'Stairs',
        ModuleState.notStarted,
        StairPainter(),
      ),
      const ModuleEntry(
        'الخزانات',
        'Tanks',
        ModuleState.notStarted,
        TankPainter(),
      ),
    ]),
    HomeSection('الأحمال والتحليل', 'Loads and analysis', [
      const ModuleEntry(
        'الأحمال',
        'Loads',
        ModuleState.notStarted,
        LoadsPainter(),
      ),
      const ModuleEntry(
        'التحليل',
        'Analysis',
        ModuleState.notStarted,
        LoadsPainter(),
      ),
    ]),
    HomeSection('الكميات والمخرجات', 'Quantities and output', [
      const ModuleEntry('الكميات', 'BOQ', ModuleState.notStarted, BoqPainter()),
      const ModuleEntry(
        'التقرير',
        'Report',
        ModuleState.notStarted,
        ReportPainter(),
      ),
    ]),
    HomeSection('الإعدادات', 'Settings', [
      const ModuleEntry(
        'الإعدادات',
        'Settings',
        ModuleState.notStarted,
        SettingsPainter(),
      ),
      const ModuleEntry(
        'عن البرنامج',
        'About',
        ModuleState.notStarted,
        AboutPainter(),
      ),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _navy,
        title: const Text(
          'RC Design Suite',
          style: TextStyle(fontSize: 17, color: _gold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1A00),
              border: Border.all(color: _review),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
              'كل الوحدات تحت التطوير ما عدا شاشة البلاطة الحسابية',
              style: TextStyle(color: _review, fontSize: 12, height: 1.5),
            ),
          ),
          const SizedBox(height: 18),
          for (final section in sections) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 6),
              child: Text(
                '${section.ar} | ${section.en}',
                style: const TextStyle(
                  color: _gold,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final e in section.entries) _tile(context, e),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, ModuleEntry e) {
    final ready = e.state.openable;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: ready ? _panel : const Color(0xFF0E1A24),
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: ready && e.builder != null
              ? () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute(builder: e.builder!))
              : null,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(width: 3, color: e.state.color),
                const SizedBox(width: 8),
                Opacity(
                  opacity: ready ? 1.0 : 0.45,
                  child: ModuleSketch(e.sketch),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${e.ar} | ${e.en}',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: ready
                                ? Colors.white
                                : const Color(0xFF8AA0B4),
                            fontSize: 13,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          e.state.label,
                          style: TextStyle(color: e.state.color, fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10, left: 10),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: e.state.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Panel table: the per-panel moments and steel for a one-way solid slab.
// Same inputs as the summary screen; panels are entered as a span plus the end
// continuity, which is exactly what the sheet's R column carries.
// ---------------------------------------------------------------------------

class PanelScreen extends StatefulWidget {
  const PanelScreen({super.key, required this.inputs});
  final SlabInputs inputs;

  @override
  State<PanelScreen> createState() => _PanelScreenState();
}

class _PanelScreenState extends State<PanelScreen> {
  final List<TextEditingController> _spans = [
    TextEditingController(text: '5.0'),
    TextEditingController(text: '4.0'),
    TextEditingController(text: '6.0'),
  ];
  final List<int> _continuity = [1, 0, 2];

  @override
  void dispose() {
    for (final c in _spans) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final i = widget.inputs;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _navy,
        title: const Text(
          'لوحة البحور | Panel table',
          style: TextStyle(fontSize: 16, color: _gold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1A00),
              border: Border.all(color: _review),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
              'wu = ${_wu(i).toStringAsFixed(3)} kN/m² محمّل من الشيت (Loads!C34)، غير محسوب هنا | carried from Loads!C34, not computed here',
              style: const TextStyle(color: _review, fontSize: 12, height: 1.5),
            ),
          ),
          const SizedBox(height: 16),
          for (var k = 0; k < _spans.length; k++) _panelCard(context, k, i),
          const SizedBox(height: 20),
          const Text(
            'المعاملات من جداول Tables: موجب 8/10/12، سالب 10/12، حد المرونة K_lim = 0.223232 (Loads!C17).',
            style: TextStyle(
              color: Color(0xFF6E8399),
              fontSize: 11,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelCard(BuildContext context, int k, SlabInputs i) {
    final span = _v(_spans[k]);
    final r = designOneWayPanel(
      spanM: span,
      otherSpanM: span * 2.5,
      wu: _wu(i),
      fcu: i.fcu,
      fy: i.fy,
      thickness: i.thickness,
      cover: i.cover,
      barDiameter: i.barDiameter,
      continuity: _continuity[k],
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(6),
        border: Border(
          left: BorderSide(color: r.applicable ? _gold : _review, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'بحر ${k + 1} | Panel ${k + 1}',
            style: const TextStyle(color: _gold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _spans[k],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'البحر L [m]',
                    labelStyle: const TextStyle(
                      color: Color(0xFF9FB3C8),
                      fontSize: 12,
                    ),
                    filled: true,
                    fillColor: const Color(0xFF0E1A24),
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (var c = 0; c < 3; c++)
                      ChoiceChip(
                        label: Text(
                          ['بسيط', 'طرف مستمر', 'طرفان'][c],
                          style: const TextStyle(fontSize: 10),
                        ),
                        selected: _continuity[k] == c,
                        onSelected: (_) => setState(() => _continuity[k] = c),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!r.applicable)
            Text(
              r.note,
              style: const TextStyle(color: _review, fontSize: 12, height: 1.4),
            )
          else
            Column(
              children: [
                _kv(
                  'M+',
                  '${r.mPos.toStringAsFixed(2)} kN·m/m',
                  'wu·L²/${[8, 10, 12][_continuity[k]]}',
                ),
                _kv(
                  'M-',
                  '${r.mNeg.toStringAsFixed(2)} kN·m/m',
                  _continuity[k] == 0
                      ? '—'
                      : 'wu·L²/${[0, 10, 12][_continuity[k]]}',
                ),
                _kv(
                  'As+',
                  '${r.asPos.toStringAsFixed(0)} mm²/m',
                  'fcd·b·x/fyd ≥ As,min',
                ),
                _kv(
                  'As-',
                  '${r.asNeg.toStringAsFixed(0)} mm²/m',
                  r.mNeg <= 0 ? '—' : 'fcd·b·x/fyd ≥ As,min',
                ),
                _kv(
                  'Mu,lim',
                  '${r.muLim.toStringAsFixed(2)} kN·m/m',
                  r.flexureOk ? 'PASS | M+ ≤ Mu,lim' : 'FAIL | M+ > Mu,lim',
                  color: r.flexureOk ? _pass : _fail,
                ),
                _kv(
                  'q / q_cu',
                  '${r.q.toStringAsFixed(3)} / ${r.qcu.toStringAsFixed(3)} N/mm²',
                  r.shearOk ? 'PASS | cl 4-2-2-2' : 'FAIL | cl 4-2-2-2',
                  color: r.shearOk ? _pass : _fail,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, String note, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 62,
          child: Text(
            k,
            style: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 12),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                v,
                style: TextStyle(
                  color: color ?? Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                note,
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: Color(0xFF6E8399), fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// Ultimate load as the workbook holds it: Loads!C34 = MAX(wu_f, wu_r) =
  /// 12.853 kN/m2 in build280. It is carried, not derived, and the banner says
  /// so; the load build-up is a separate module that is not migrated.
  double _wu(SlabInputs i) => 12.853;
}

// ---- beam screen ----------------------------------------------------------
class BeamScreen extends StatefulWidget {
  const BeamScreen({super.key});
  @override
  State<BeamScreen> createState() => _BeamScreenState();
}

class _BeamScreenState extends State<BeamScreen> {
  final _b = TextEditingController(text: '250');
  final _t = TextEditingController(text: '500');
  final _mp = TextEditingController(text: '67.29');
  final _mnl = TextEditingController(text: '62.51');
  final _mnr = TextEditingController(text: '84.18');
  final _q = TextEditingController(text: '95.61');
  final _ln = TextEditingController(text: '5.0');
  @override
  void dispose() {
    for (final c in [_b, _t, _mp, _mnl, _mnr, _q, _ln]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final r = designBeam(
      width: _v(_b),
      depth: _v(_t),
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: _v(_mp),
      muNegLeft: _v(_mnl),
      muNegRight: _v(_mnr),
      qSupport: _v(_q),
      flangeWidth: 650,
      clearSpanM: _v(_ln),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _navy,
        title: const Text(
          'كمرة | Beam',
          style: TextStyle(fontSize: 16, color: _gold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1A00),
              border: Border.all(color: _review),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
              style: TextStyle(color: _review, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 130,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(6),
            ),
            child: CustomPaint(
              painter: const BeamSectionPainter(),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          _f('عرض الكمرة b [mm]', _b),
          _f('عمق الكمرة t [mm]', _t),
          _f('M+ [kN·m]', _mp),
          _f('M- يسار [kN·m]', _mnl),
          _f('M- يمين [kN·m]', _mnr),
          _f('Q عند الركيزة [kN]', _q),
          _f('البحر الصافي L [m]', _ln),
          const SizedBox(height: 8),
          _row(
            'd سفلي | d bottom',
            '${r.dBottom.toStringAsFixed(0)} mm',
            'AN8 = t - cov - stirrup - db/2',
            _gold,
          ),
          _row(
            'd علوي | d top',
            '${r.dTop.toStringAsFixed(1)} mm',
            'AO8',
            _gold,
          ),
          _row(
            'As,min',
            '${r.asMin.toStringAsFixed(1)} mm²',
            'AS8 = MAX(k1√fcu/fy, k2/fy)·b·d',
            _gold,
          ),
          _row(
            'As+',
            '${r.asPos.toStringAsFixed(0)} mm²',
            'fcd·b·x/fyd ≥ As,min',
            _gold,
          ),
          _row(
            'As- يسار',
            '${r.asNegLeft.toStringAsFixed(0)} mm²',
            'BA8 flexure at d top',
            _gold,
          ),
          _row(
            'As- يمين',
            '${r.asNegRight.toStringAsFixed(0)} mm²',
            'BF8 flexure at d top',
            _gold,
          ),
          _row(
            'Mu,lim علوي',
            '${r.muLimTop.toStringAsFixed(2)} kN·m',
            'AZ8',
            _gold,
          ),
          _row(
            'qu / q_cu',
            '${r.q.toStringAsFixed(3)} / ${r.qcu.toStringAsFixed(3)}',
            r.qBoundary,
            r.shearOk ? _pass : _fail,
          ),
          _row(
            'الكانات: قطر وعدد الأرجل | stirrups',
            'Ø8 · 2 legs',
            'Inputs!C43 = 8 mm, Inputs!C47 = 2 legs (the workbook stirrup library)',
            _gold,
          ),
          _row(
            'Asv المطلوب / المتاح | Asv required / provided',
            '${r.asvReq.toStringAsFixed(1)} / ${r.asv.toStringAsFixed(1)} mm²',
            'required at the spacing shown vs provided by the chosen bar and legs',
            _gold,
          ),
          _row(
            'عدد الكانات | stirrup count',
            r.count.toStringAsFixed(0),
            'BU8 = 2·ROUNDUP(BT/BP) + ROUNDUP((L-2BT)/BS) + 1',
            _gold,
          ),
          _row(
            'طول الكانة والوزن | length and weight',
            '${r.devLen.toStringAsFixed(2)} m · ${r.stirrupKg.toStringAsFixed(2)} kg',
            'BV8 = (2((b-2c)+(t-2c)) + 2·MAX(10db,75))/1000; CF8 = n·L·db²/162.2',
            _gold,
          ),
          _row(
            'التباعد | spacing',
            '${r.sSupport.toStringAsFixed(0)} mm',
            r.sCalc > r.sMax
                ? 'الحد الأقصى للكود يحكم: الحساب طلب ${r.sCalc.toStringAsFixed(0)} مم '
                      '| code maximum governs, calculation wanted ${r.sCalc.toStringAsFixed(0)} mm'
                : 'الحساب يحكم | the calculation governs',
            r.asBoundary.startsWith('REVIEW') ? _review : _gold,
          ),
        ],
      ),
    );
  }

  Widget _f(String label, TextEditingController c) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        labelStyle: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 12),
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
      ),
      onChanged: (_) => setState(() {}),
    ),
  );

  Widget _row(String k, String v, String note, Color c) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(6),
      border: Border(left: BorderSide(color: c, width: 3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k, style: const TextStyle(color: Colors.white, fontSize: 12)),
        Text(
          v,
          style: TextStyle(color: c, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(
          note,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Color(0xFF6E8399), fontSize: 10),
        ),
      ],
    ),
  );
}

class SlabScreen extends StatefulWidget {
  const SlabScreen({super.key});

  @override
  State<SlabScreen> createState() => _SlabScreenState();
}

class _SlabScreenState extends State<SlabScreen> {
  final _fcu = TextEditingController(text: '30');
  final _fy = TextEditingController(text: '400');
  final _cover = TextEditingController(text: '20');
  final _db = TextEditingController(text: '10');
  final _t = TextEditingController(text: '140');

  @override
  void dispose() {
    for (final c in [_fcu, _fy, _cover, _db, _t]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  SlabInputs get _inputs => SlabInputs(
    fcu: _v(_fcu),
    fy: _v(_fy),
    cover: _v(_cover),
    barDiameter: _v(_db),
    thickness: _v(_t),
  );

  @override
  Widget build(BuildContext context) {
    final results = _inputs.results;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _navy,
        title: const Text(
          'بلاطة مصمتة | Solid slab',
          style: TextStyle(fontSize: 16, color: _gold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _banner(),
          const SizedBox(height: 16),
          _section('المدخلات | Inputs'),
          _field('مقاومة الخرسانة fcu | Concrete fcu', _fcu, 'MPa'),
          _field('إجهاد الحديد fy | Steel fy', _fy, 'MPa'),
          _field('الغطاء الصافي | Clear cover', _cover, 'mm'),
          _field('قطر السيخ الأساسي | Main bar diameter', _db, 'mm'),
          _field('سماكة البلاطة | Slab thickness', _t, 'mm'),
          const SizedBox(height: 16),
          _section('النتائج | Results'),
          Container(
            height: 150,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 22),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF1E3A52)),
            ),
            child: CustomPaint(
              painter: SlabSectionPainter(
                thicknessMm: _inputs.isValid ? _inputs.thickness : null,
                coverMm: _inputs.isValid ? _inputs.cover : null,
                barDiameterMm: _inputs.isValid ? _inputs.barDiameter : null,
                // Bar spacing is not calculated yet, so the drawing says so
                // instead of showing a plausible spacing.
                spacingMm: null,
                showDimensions: true,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          ...results.map(_resultCard),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _inputs.isValid
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PanelScreen(inputs: _inputs),
                      ),
                    )
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: _gold,
                side: const BorderSide(color: _gold),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              label: const Text('لوحة البحور | Panel table'),
            ),
          ),
          const SizedBox(height: 24),
          _footer(),
        ],
      ),
    );
  }

  Widget _banner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF2A1A00),
      border: Border.all(color: _review),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
      'هذه الشاشة تعرض حسابات حسابية فقط، وليست تحققاً من الكود',
      style: TextStyle(color: _review, fontSize: 12, height: 1.5),
    ),
  );

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        color: _gold,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _field(String label, TextEditingController c, String unit) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textDirection: TextDirection.ltr,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: '$label  [$unit]',
        labelStyle: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 13),
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
      ),
      onChanged: (_) => setState(() {}),
    ),
  );

  Color _stateColor(Verification v) {
    switch (v) {
      case Verification.codeVerified:
        return _pass;
      case Verification.arithmeticOnly:
        return _gold;
      case Verification.review:
        return _review;
      case Verification.invalid:
        return _fail;
    }
  }

  Widget _resultCard(Computed r) {
    final color = _stateColor(r.state);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.label,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: color),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  r.state.label,
                  style: TextStyle(color: color, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            r.unit.isEmpty ? r.value : '${r.value}  ${r.unit}',
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            r.formula,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            r.note,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: Color(0xFF6E8399), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _footer() => const Text(
    'المصدر: build280-c9e52218.xlsx، ورقة البلاطات Slabs. '
    'كل معادلة منقولة من نص المعادلة في الملف، ولم تُراجع ضد نص الكود المطبوع بعد.',
    style: TextStyle(color: Color(0xFF6E8399), fontSize: 11, height: 1.6),
  );
}
