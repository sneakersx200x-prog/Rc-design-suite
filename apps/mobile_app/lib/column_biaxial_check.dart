import 'dart:math' as math;

// The strain-compatibility cross-check of the column section, transcribed from
// his Columns sheet's DG to DL block of build357.
//
// It is a cross-check and nothing else. His sheet prints it beside the
// simplified CG/CH capacity and labels it NOT VERIFIED, because the clause
// check of the section capacity itself is not done. It therefore never changes
// a verdict in this app either: the card shows it, and the governing check
// stays the one the design path computes.
//
// The method is his, term for term. A strain state is set by the neutral axis
// depth c, measured from the compression face:
//   strain at x from that face   eps(x) = Es * 0.003 * (c - x) / c, clamped to
//                                +/- fyd, compression positive
//   concrete force               fcd * h * MIN(k_a * c, b), block depth k_a*c
//   face bars                    one group at d' and one at b - d', the count
//                                on the face perpendicular to the bending
//   side bars                    the bars on the two faces parallel to the
//                                bending, spread between d' and b - d'
// The axial at c is the sum of those forces and the moment about mid-depth is
// their sum times the lever arm. His bisection walks c down from 3b in eleven
// halving steps, taking the sign of (P(c) - Pu) at each, and reports the moment
// at the depth it lands on.

class StrainCompatResult {
  const StrainCompatResult({
    required this.mCapXKNm,
    required this.mCapYKNm,
    required this.pAtCxKN,
    required this.pAtCyKN,
    required this.neutralAxisXMm,
    required this.neutralAxisYMm,
    required this.valid,
    required this.note,
  });

  final double mCapXKNm;
  final double mCapYKNm;

  /// The axial the section carries at the neutral axis depth the walk landed
  /// on. If it is not within one per cent of the design axial, the depth is out
  /// of range and the cross-check says so instead of reporting a moment.
  final double pAtCxKN;
  final double pAtCyKN;
  final double neutralAxisXMm;
  final double neutralAxisYMm;
  final bool valid;
  final String note;
}

const double _es = 200000.0;

double _clampFy(double e, double fyd) => math.max(-fyd, math.min(fyd, e));

double _eps(double c, double x) => c <= 0 ? 0 : _es * 0.003 * (c - x) / c;

/// One direction of the section: [depthMm] is the dimension measured in the
/// direction of bending, [faceBars] the bars on the face perpendicular to it,
/// [sideBars] the bars on each of the two faces parallel to it.
class ColumnSectionResponse {
  const ColumnSectionResponse({
    required this.depthMm,
    required this.widthMm,
    required this.dPrimeMm,
    required this.faceBars,
    required this.sideBars,
    required this.barAreaMm2,
    required this.fcd,
    required this.fyd,
  });

  final double depthMm;
  final double widthMm;
  final double dPrimeMm;
  final int faceBars;
  final int sideBars;
  final double barAreaMm2;
  final double fcd;
  final double fyd;

  static const double blockFactor = 0.8;

  double axialAt(double c) {
    final block = math.min(blockFactor * c, depthMm);
    var p = fcd * widthMm * block;
    // The two face groups: the near one at d', the far one at depth - d'.
    p +=
        barAreaMm2 *
        faceBars *
        (_clampFy(_eps(c, dPrimeMm), fyd) +
            _clampFy(_eps(c, depthMm - dPrimeMm), fyd));
    // The side groups, spread between d' and depth - d'. His sheet allows up to
    // 24 positions and skips the two that belong to the face groups.
    final n = math.min(24, sideBars - 2);
    for (var i = 1; i <= n; i++) {
      final x = dPrimeMm + (depthMm - 2 * dPrimeMm) * i / (sideBars - 1);
      p += 2 * barAreaMm2 * _clampFy(_eps(c, x), fyd);
    }
    return p / 1000;
  }

  double momentAt(double c) {
    final block = math.min(blockFactor * c, depthMm);
    var m = fcd * widthMm * block * (depthMm / 2 - block / 2);
    final near = _clampFy(_eps(c, dPrimeMm), fyd);
    final far = _clampFy(_eps(c, depthMm - dPrimeMm), fyd);
    m += barAreaMm2 * faceBars * (near - far) * (depthMm / 2 - dPrimeMm);
    final n = math.min(24, sideBars - 2);
    for (var i = 1; i <= n; i++) {
      final x = dPrimeMm + (depthMm - 2 * dPrimeMm) * i / (sideBars - 1);
      final e = _eps(c, x);
      // (|e + fyd| - |e - fyd|) / 2 is the clamped stress, written his way.
      final stress = ((e + fyd).abs() - (e - fyd).abs()) / 2;
      m += 2 * barAreaMm2 * stress * (depthMm / 2 - x);
    }
    return m / 1000000;
  }

  /// His twelve-step walk: from 3d, eleven halving steps. start at 3d and halve the step, stepping up while
  /// the axial at the current depth is below the design axial.
  double neutralAxisFor(double puKN) {
    var c = 3 * depthMm;
    for (var k = 1; k <= 11; k++) {
      c += (axialAt(c) < puKN ? 1 : -1) * 3 * depthMm / math.pow(2, k);
    }
    return c;
  }
}

StrainCompatResult strainCompatCheck({
  required double bMm,
  required double hMm,
  required double dPrimeMm,
  required int barsFaceB,
  required int barsFaceH,
  required double barDiaMm,
  required double fcu,
  required double fy,
  required double puKN,
  required double mEqXKNm,
  required double mEqYKNm,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  final area = math.pi * barDiaMm * barDiaMm / 4;

  final x = ColumnSectionResponse(
    depthMm: bMm,
    widthMm: hMm,
    dPrimeMm: dPrimeMm,
    faceBars: barsFaceH,
    sideBars: barsFaceB,
    barAreaMm2: area,
    fcd: fcd,
    fyd: fyd,
  );
  final y = ColumnSectionResponse(
    depthMm: hMm,
    widthMm: bMm,
    dPrimeMm: dPrimeMm,
    faceBars: barsFaceB,
    sideBars: barsFaceH,
    barAreaMm2: area,
    fcd: fcd,
    fyd: fyd,
  );

  final cx = x.neutralAxisFor(puKN);
  final cy = y.neutralAxisFor(puKN);
  final px = x.axialAt(cx);
  final py = y.axialAt(cy);

  // His guard: the bar layout has to be a perimeter ring with at least two bars
  // on each face and at most 26 side positions, and the axial at the depth it
  // lands on has to be within one per cent of the design axial.
  final ringOk =
      2 * barsFaceB + 2 * barsFaceH - 4 > 0 &&
      barsFaceB >= 2 &&
      barsFaceH >= 2 &&
      barsFaceB <= 26 &&
      barsFaceH <= 26;
  final inRange =
      (px - puKN).abs() <= 0.01 * math.max(puKN, 1) &&
      (py - puKN).abs() <= 0.01 * math.max(puKN, 1);
  final valid = ringOk && inRange;

  final note = !ringOk
      ? 'bar layout is not a perimeter ring, or has more than 24 side positions: not valid'
      : !inRange
      ? 'the cross-check is out of range: the design axial is beyond the section range at this '
            'bar arrangement'
      : 'the cross-check agrees with the design path within one per cent of the axial at the '
            'depth it lands on, and the section capacity itself is not verified against the clause';

  return StrainCompatResult(
    mCapXKNm: math.max(0, x.momentAt(cx)),
    mCapYKNm: math.max(0, y.momentAt(cy)),
    pAtCxKN: px,
    pAtCyKN: py,
    neutralAxisXMm: cx,
    neutralAxisYMm: cy,
    valid: valid,
    note: note,
  );
}
