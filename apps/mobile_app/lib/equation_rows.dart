// The arithmetic behind every chart, written out for the page.
//
// A chart that shows a number without the equation that made it is a number he
// has to take on trust. Each row carries the symbol, the equation, the same
// equation with this project's numbers in it, the result, the unit and where
// the equation comes from: a clause and a page where the code was read, and
// UNVERIFIED or office rule where it was not. Nothing here computes a number of
// its own: every result is read off the object the chart was drawn from, and
// the substitution is that object's own intermediate values, so a row and its
// chart cannot say two different things.
//
// The table is also the shape the sheet exporter takes: [equationTable] gives
// one map per row with the six columns in order, and [equationTableCsv] writes
// them out with a header. Building the PDF is the exporter's job, not this
// file's.

import 'dart:math' as math;

import 'l10n.dart';

import 'beam_interaction.dart';
import 'column_biaxial_check.dart';
import 'column_interaction.dart';
import 'wall_engine.dart';
import 'wall_interaction.dart';

/// Where an equation comes from.
///
/// A citation is written only where the clause was actually read. The rest say
/// so on the page instead of leaving the reader to assume the code was checked.
class EquationSource {
  /// Read verbatim from the code: ECP 203, cl. 6-4-7-b, p.6-55.
  static const String steelCeiling = 'ECP 203 cl. 6-4-7-b, p.6-55';

  /// The wall engine carries this citation: Eq 6-56, p.6-61.
  static const String wallAxial = 'ECP 203 Eq 6-56, p.6-61';

  /// The beam guide carries these: Eq 4-29 p.4-19, Eq 4-30 p.4-21.
  static const String concreteShear = 'ECP 203 Eq 4-29 / 4-30, p.4-19 / p.4-21';

  /// Eq 4-27 is the ceiling on the shear stress. Read on page 4-18: the
  /// equation is q_umax = 0.70 sqrt(f_cu / gamma_c) N/mm2, with a cap of
  /// 4.4 N/mm2 and Table (4-4) on the same page giving the values by f_cu.
  /// The engine's `qUmaxMPa` is exactly that, cap included.
  static const String shearCeiling = 'ECP 203 Eq 4-27, p.4-18';

  /// The flexural relation. Read on page 4-4, clause 4-2-1-2-أ, Eq. [4-1]:
  /// M_u = (A_s f_y / gamma_s)(d - a/2) >= M_u(applied), with a = 0.8c under the
  /// equivalent rectangular stress block drawn on the same page.
  static const String flexure = 'ECP 203 Eq 4-1, p.4-4 (cl. 4-2-1-2-أ)';

  /// The material reduction factors. The two divisors were read on p.4-4: the
  /// block is 0.67 f_cu / gamma_c and Eq 4-1 divides the steel by gamma_s. The
  /// values 1.5 and 1.15 are read on page 3-5, clause 3-2-1-2-3, Eq [3-15-a]
  /// and Eq [3-15-b]: gamma_c = 1.50 and gamma_s = 1.15.
  static const String strengths =
      'ECP 203 Eq 3-15-a/b, p.3-5 (gamma_c 1.50, gamma_s 1.15); '
      'the block 0.67 f_cu/gamma_c and f_y/gamma_s on p.4-4';

  /// His sheet, not the code.
  static const String office = 'office rule: his sheet';

  /// The section model the sheet's DG–DL block carries, swept.
  static const String section =
      'office rule: the sheet\'s DG-DL section model, swept';

  /// The axial capacity the design path prints and checks. Read on page 4-11:
  /// P_u = 0.35 f_cu (A_c - A_sc) + 0.67 f_y A_sc >= P_u(applied), the equation
  /// for a section with separated ties, under clause 4-2-1-2-أ. It was labelled
  /// an office rule here only because the page had not been opened.
  static const String axialCapacity =
      'ECP 203 Eq 4-12-a, p.4-11 (cl. 4-2-1-2-أ)';
}

/// One line of the arithmetic: what it is, what it says, this project's numbers
/// in it, and where it comes from.
class EquationRow {
  const EquationRow({
    required this.symbol,
    required this.equation,
    required this.substitution,
    required this.result,
    required this.unit,
    required this.source,
  });

  /// The symbol the result belongs to, e.g. `M_u`.
  final String symbol;

  /// The equation in symbols, e.g. `f_cd b_f x (d - x/2)`.
  final String equation;

  /// The same equation with numbers in it, e.g. `13.40 × 650 × 18.5 × ...`.
  final String substitution;

  /// The number it comes to, already formatted.
  final String result;

  /// `kN·m`, `mm²`, `MPa`, or `-` for a ratio.
  final String unit;

  /// The clause and page, or the word that says it was not checked.
  final String source;

  /// The whole line, for a screen that prints one string per row.
  String get line => '$symbol = $equation = $substitution = $result $unit';

  /// The six columns the sheet exporter takes, in order.
  Map<String, String> toMap() => {
    'symbol': symbol,
    'equation': equation,
    'substitution': substitution,
    'result': result,
    'unit': unit,
    'source': source,
  };

  @override
  String toString() => line;
}

/// The printable table: one map per row, the exporter's six columns in order.
List<Map<String, String>> equationTable(List<EquationRow> rows) => [
  for (final r in rows) r.toMap(),
];

/// The same table as CSV, header first, quoted only where a field needs it.
String equationTableCsv(List<EquationRow> rows) {
  const header = [
    'symbol',
    'equation',
    'substitution',
    'result',
    'unit',
    'source',
  ];
  String cell(String v) =>
      v.contains(',') || v.contains('"') || v.contains('\n')
      ? '"${v.replaceAll('"', '""')}"'
      : v;
  return [
    header.join(','),
    for (final r in rows) r.toMap().values.map(cell).join(','),
  ].join('\n');
}

String _n(double v, [int d = 1]) => v.toStringAsFixed(d);

/// A term with its sign, so a tension term reads `− 1206.2` and never `+ -1206.2`.
String _signed(double v, [int d = 1]) =>
    ' ${v < 0 ? '−' : '+'} ${_n(v.abs(), d)}';

/// The neutral-axis depth whose axial is [nKN], solved by bisection on the
/// section model itself. Clamped at the section's own range, so an axial past
/// what the section can reach comes back at the end of the range rather than
/// as a depth that does not exist.
double _depthForAxial(ColumnSectionResponse r, double depthMm, double nKN) {
  var lo = 1e-6;
  var hi = 8 * depthMm;
  if (r.axialAt(hi) <= nKN) return hi;
  for (var k = 0; k < 80; k++) {
    final mid = (lo + hi) / 2;
    if (r.axialAt(mid) < nKN) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

// ---- the column and the wall ----------------------------------------------

/// The arithmetic of a column's M–N diagram, for the section it is drawn for
/// and the point on it.
///
/// [mKNm] and [nKN] are the demand the verdict is read on: the equivalent
/// moment and the magnified axial, the same pair the row checks.
List<EquationRow> columnDiagramRows({
  required ColumnInteractionCurve curve,
  required double mKNm,
  required double nKN,
}) {
  final s = curve.section;
  final r = s.response;
  final capAtN = curve.momentCapacityAt(nKN);

  final rows = <EquationRow>[
    EquationRow(
      symbol: 'f_cd',
      equation: '0.67 f_cu / 1.5',
      substitution: '0.67 × ${_n(s.fcu, 0)} / 1.5',
      result: _n(r.fcd, 2),
      unit: 'MPa',
      source: EquationSource.strengths,
    ),
    EquationRow(
      symbol: 'f_yd',
      equation: 'f_y / 1.15',
      substitution: '${_n(s.fy, 0)} / 1.15',
      result: _n(r.fyd, 1),
      unit: 'MPa',
      source: EquationSource.strengths,
    ),
    EquationRow(
      symbol: 'A_s',
      equation: 'n · π · d_b² / 4',
      substitution: '${s.barCount} × π × ${_n(s.barDiaMm, 0)}² / 4',
      result: _n(s.steelAreaMm2, 0),
      unit: unitOf('mm²'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'p_cap',
      equation: '0.35 f_cu (A_g − A_s) + 0.67 f_y A_s',
      substitution:
          '0.35 × ${_n(s.fcu, 0)} × (${_n(s.grossAreaMm2, 0)} − ${_n(s.steelAreaMm2, 0)})'
          ' + 0.67 × ${_n(s.fy, 0)} × ${_n(s.steelAreaMm2, 0)}',
      result: _n(s.axialCapacityKN, 1),
      unit: unitOf('kN'),
      source: EquationSource.axialCapacity,
    ),
  ];

  // The depth that carries exactly this axial, solved on the same section
  // model the curve is swept from - the twelve halving steps the cross-check
  // runs are a design aid and land a few kN off, and a row under the diagram
  // that says 2925 where the diagram says 2929 is two numbers for one state.
  final overAxial = nKN > s.axialCapacityKN + 1e-9;
  // The solved depth is the section's own answer and is not clamped to h: past
  // the depth the block is full, and the depth that carries the axial sits a
  // little beyond it. Clamping it would print an axial the section is not at.
  final c = _depthForAxial(r, s.depthMm, nKN);
  final block = math.min(ColumnSectionResponse.blockFactor * c, s.depthMm);
  final concreteN = r.fcd * r.widthMm * block / 1000;
  final steelN = r.axialAt(c) - concreteN;

  // Past the axial capacity there is no depth to solve for and no moment to
  // read: the section is already over on the axial alone, and a moment at a
  // depth outside the section would be a second number for one state.
  if (!overAxial) {
    rows
      ..add(
        EquationRow(
          symbol: 'c',
          equation: 'the depth whose axial is the design axial (solved)',
          substitution: 'N(${_n(c, 1)}) = ${_n(r.axialAt(c), 1)} kN',
          result: _n(c, 1),
          unit: 'mm',
          source: EquationSource.section,
        ),
      )
      ..add(
        EquationRow(
          symbol: 'N(c)',
          equation: 'f_cd · b · 0.8c + Σ A_si σ_si',
          substitution:
              '(${_n(r.fcd, 2)} × ${_n(r.widthMm, 0)} × ${_n(block, 1)}) / 1000'
              '${_signed(steelN, 1)}',
          result: _n(r.axialAt(c), 1),
          unit: unitOf('kN'),
          source: EquationSource.section,
        ),
      );
    // The moment is not printed as a second closed form: the diagram reads it
    // off the sweep, and the terms at the solved depth come to a different last
    // digit than the read does. One state, one number: the row below is the
    // only moment on the page.
  }

  rows.add(
    EquationRow(
      symbol: 'M_cap(N)',
      equation: 'the largest M the diagram reaches at this axial',
      substitution: overAxial
          ? 'the axial alone is over the capacity (${_n(nKN, 1)} kN against '
                '${_n(s.axialCapacityKN, 1)} kN), so there is no moment left to carry'
          : 'the sweep at N = ${_n(nKN, 1)} kN',
      result: _n(capAtN, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.section,
    ),
  );

  // Both measures, printed, so the verdict's number is one of them and the
  // reader can see which one it was.
  rows.add(
    EquationRow(
      symbol: 'u_N',
      equation: 'N / p_cap',
      substitution: '${_n(nKN, 1)} / ${_n(s.axialCapacityKN, 1)}',
      result: _n(s.axialCapacityKN <= 0 ? 0 : nKN / s.axialCapacityKN, 3),
      unit: '',
      source: EquationSource.office,
    ),
  );
  rows.add(
    EquationRow(
      symbol: 'u_M',
      equation: 'M / M_cap(N)',
      substitution: capAtN <= 1e-9
          ? 'the axial alone is over the capacity, so there is no moment left to carry'
          : '${_n(mKNm, 1)} / ${_n(capAtN, 1)}',
      result: capAtN <= 1e-9 ? 'no moment left to carry' : _n(mKNm / capAtN, 3),
      unit: '',
      source: EquationSource.office,
    ),
  );
  return rows;
}

/// The wall's own capacity, Eq 6-56, with the diagram's arithmetic under it.
///
/// The wall is held to Eq 6-56 for the axial, and its moment route is the
/// column section's, so both sets of rows belong on the wall's page.
List<EquationRow> wallDiagramRows({
  required WallInput wall,
  required WallConfig config,
  required WallInteraction interaction,
  required WallDesign design,
}) {
  final t = wall.t ?? 0;
  final lw = wall.length ?? 0;
  final area = t * lw;
  final steel = (wall.rhoPct ?? 0) / 100 * area;
  final k = wall.k;
  final kFactor = (k != null && wall.height != null && t > 0)
      ? 1 - math.pow(k * wall.height! / (32 * t), 2).toDouble()
      : null;

  final rows = <EquationRow>[
    EquationRow(
      symbol: 'A_c',
      equation: 't · l_w',
      substitution: '${_n(t, 0)} × ${_n(lw, 0)}',
      result: _n(area, 0),
      unit: unitOf('mm²'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'A_s',
      equation: 'ρ · A_c',
      substitution: '${_n(wall.rhoPct ?? 0, 2)}% × ${_n(area, 0)}',
      result: _n(steel, 0),
      unit: unitOf('mm²'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'k',
      equation: '1 − (k_r · H / (32 t))²',
      substitution: kFactor == null
          ? 'H or k missing'
          : '1 − (${_n(k ?? 0, 1)} × ${_n(wall.height ?? 0, 0)} / (32 × ${_n(t, 0)}))²',
      result: kFactor == null ? '-' : _n(kFactor, 3),
      unit: '',
      source: EquationSource.wallAxial,
    ),
    EquationRow(
      symbol: 'P_u (6-56)',
      equation: '0.8 × 0.35 f_cu A_c k',
      substitution: kFactor == null
          ? 'H or k missing'
          : '0.8 × 0.35 × ${_n(config.fcu, 0)} × ${_n(area, 0)} × ${_n(kFactor, 3)} / 1000',
      result: design.capacityKn == null ? '-' : _n(design.capacityKn!, 1),
      unit: unitOf('kN'),
      source: EquationSource.wallAxial,
    ),
  ];

  rows.addAll(
    columnDiagramRows(
      curve: interaction.curve,
      mKNm: wall.m2Knm ?? 0,
      nKN: wall.puKn ?? 0,
    ),
  );
  return rows;
}

// ---- the biaxial ----------------------------------------------------------

/// The biaxial check's arithmetic, on the row's own numbers.
List<EquationRow> biaxialRows({
  required BiaxialContour contour,
  required double bMm,
  required double hMm,
  required double fcu,
}) {
  final area = bMm * hMm;
  final r = area <= 0 ? 0.0 : contour.nKN * 1000 / area / fcu;
  final u = contour.utilisation;
  return [
    EquationRow(
      symbol: 'β',
      equation: 'min(0.8, max(0.6, 0.9 − R/2))',
      substitution:
          '0.9 − ${_n(r, 3)} / 2, R = N / (b h f_cu) = '
          '${_n(contour.nKN, 1)} × 1000 / (${_n(bMm, 0)} × ${_n(hMm, 0)} × ${_n(fcu, 0)})',
      result: _n(contour.beta, 3),
      unit: '',
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'M_0x',
      equation: 'the x section at N (sweep)',
      substitution: 'the section bent about x at N = ${_n(contour.nKN, 1)} kN',
      result: _n(contour.m0xKNm, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.section,
    ),
    EquationRow(
      symbol: 'M_0y',
      equation: 'the y section at N (sweep)',
      substitution: 'the section bent about y at N = ${_n(contour.nKN, 1)} kN',
      result: _n(contour.m0yKNm, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.section,
    ),
    EquationRow(
      symbol: 'M_eq,x',
      equation: 'M_x + β (b_x/b_y) M_y',
      substitution: contour.majorX
          ? '${_n(contour.mxKNm, 1)} + ${_n(contour.beta, 3)} × '
                '${_n(contour.depthXMm, 1)} / ${_n(contour.depthYMm, 1)} × ${_n(contour.myKNm, 1)}'
          : '${_n(contour.mxKNm, 1)} (x is the minor axis)',
      result: _n(contour.mEqXKNm, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'M_eq,y',
      equation: 'M_y + β (b_y/b_x) M_x',
      substitution: contour.majorX
          ? '${_n(contour.myKNm, 1)} (y is the minor axis)'
          : '${_n(contour.myKNm, 1)} + ${_n(contour.beta, 3)} × '
                '${_n(contour.depthYMm, 1)} / ${_n(contour.depthXMm, 1)} × ${_n(contour.mxKNm, 1)}',
      result: _n(contour.mEqYKNm, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'u',
      equation: 'max(M_eq,x / M_0x, M_eq,y / M_0y)',
      substitution:
          'max(${_n(contour.m0xKNm <= 1e-9 ? 0 : contour.mEqXKNm / contour.m0xKNm, 3)}, '
          '${_n(contour.m0yKNm <= 1e-9 ? 0 : contour.mEqYKNm / contour.m0yKNm, 3)})',
      result: _n(u, 3),
      unit: '',
      source: EquationSource.office,
    ),
  ];
}

// ---- the beams ------------------------------------------------------------

/// The flexural arithmetic: the block, the moment it carries, and the two steel
/// limits the engine holds the beam to.
List<EquationRow> beamFlexureRows({
  required BeamFlexureCurve curve,
  required BeamPoint point,
}) {
  final x = curve.neutralAxisMm(point.asMm2);
  final mu = curve.momentKNm(point.asMm2);
  return [
    EquationRow(
      symbol: 'f_cd',
      equation: '0.67 f_cu / 1.5',
      substitution: '0.67 × ${_n(curve.fcu, 0)} / 1.5',
      result: _n(curve.fcd, 2),
      unit: 'MPa',
      source: EquationSource.strengths,
    ),
    EquationRow(
      symbol: 'f_yd',
      equation: 'f_y / 1.15',
      substitution: '${_n(curve.fy, 0)} / 1.15',
      result: _n(curve.fyd, 1),
      unit: 'MPa',
      source: EquationSource.strengths,
    ),
    EquationRow(
      symbol: 'x',
      equation: 'A_s f_yd / (f_cd b_f)',
      substitution:
          '${_n(point.asMm2, 0)} × ${_n(curve.fyd, 1)} / '
          '(${_n(curve.fcd, 2)} × ${_n(curve.flangeWidthMm, 0)})',
      result: _n(x, 1),
      unit: 'mm',
      source: EquationSource.flexure,
    ),
    EquationRow(
      symbol: 'M_u',
      equation: 'f_cd b_f x (d − x/2)',
      substitution:
          '${_n(curve.fcd, 2)} × ${_n(curve.flangeWidthMm, 0)} × ${_n(x, 1)} × '
          '(${_n(curve.depthMm, 1)} − ${_n(x / 2, 1)}) / 10⁶',
      result: _n(mu, 1),
      unit: unitOf('kN·m'),
      source: EquationSource.flexure,
    ),
    EquationRow(
      symbol: 'A_s,min',
      equation: 'max(0.225 √f_cu / f_y, 1.1 / f_y) · b · d',
      substitution:
          'max(0.225 × √${_n(curve.fcu, 0)} / ${_n(curve.fy, 0)}, '
          '1.1 / ${_n(curve.fy, 0)}) × ${_n(curve.widthMm, 0)} × ${_n(curve.depthMm, 1)}',
      result: _n(curve.asMinMm2, 0),
      unit: unitOf('mm²'),
      source: EquationSource.flexure,
    ),
    EquationRow(
      symbol: 'A_s,max',
      equation: 'A_s at x = d: the steel the section can use',
      substitution:
          '${_n(curve.fcd, 2)} × ${_n(curve.flangeWidthMm, 0)} × ${_n(curve.depthMm, 1)} / '
          '${_n(curve.fyd, 1)}',
      result: _n(curve.fullSteelMm2, 0),
      unit: unitOf('mm²'),
      source: EquationSource.flexure,
    ),
    EquationRow(
      symbol: 'u_M',
      equation: 'M_demand / M_u',
      substitution: mu <= 1e-9
          ? 'the section carries nothing at this steel'
          : '${_n(point.demandKNm, 1)} / ${_n(mu, 1)}',
      result: mu <= 1e-9 ? '-' : _n(point.demandKNm / mu, 3),
      unit: '',
      source: EquationSource.office,
    ),
  ];
}

/// The shear arithmetic: the concrete alone (the chart's first line), the
/// section's ceiling (its second), and what the stirrups add between them.
List<EquationRow> beamShearRows({
  required BeamShearCurve curve,
  required double demandKN,
  required double spacingMm,
}) {
  final sqFc = math.sqrt(curve.fcu / 1.5);
  // Which of the code's two concrete stresses the engine used, so the equation
  // printed is the one that was applied.
  final cracked = curve.qcuMPa < 0.16 * sqFc - 1e-9;
  final qDemand = curve.widthMm * curve.depthMm <= 0
      ? 0.0
      : demandKN * 1000 / (curve.widthMm * curve.depthMm);
  final capacity = curve.capacityKN(spacingMm);
  return [
    EquationRow(
      symbol: 'q_cu',
      equation: cracked ? '0.12 √(f_cu / 1.5)' : '0.16 √(f_cu / 1.5)',
      substitution:
          '${cracked ? '0.12' : '0.16'} × √(${_n(curve.fcu, 0)} / 1.5) = '
          '${cracked ? '0.12' : '0.16'} × ${_n(sqFc, 3)}',
      result: _n(curve.qcuMPa, 2),
      unit: 'MPa',
      source: EquationSource.concreteShear,
    ),
    EquationRow(
      symbol: 'V_c',
      equation: 'q_cu · b · d',
      substitution:
          '${_n(curve.qcuMPa, 2)} × ${_n(curve.widthMm, 0)} × ${_n(curve.depthMm, 1)} / 1000',
      result: _n(curve.concreteKN, 1),
      unit: unitOf('kN'),
      source: EquationSource.concreteShear,
    ),
    EquationRow(
      symbol: 'q_umax',
      equation: 'min(0.70 √(f_cu / 1.5), 4.4)',
      substitution: 'min(0.70 × ${_n(sqFc, 3)}, 4.4)',
      result: _n(curve.qUmaxMPa, 2),
      unit: 'MPa',
      source: EquationSource.shearCeiling,
    ),
    EquationRow(
      symbol: 'V_umax',
      equation: 'q_umax · b · d',
      substitution:
          '${_n(curve.qUmaxMPa, 2)} × ${_n(curve.widthMm, 0)} × ${_n(curve.depthMm, 1)} / 1000',
      result: _n(curve.ceilingKN, 1),
      unit: unitOf('kN'),
      source: EquationSource.shearCeiling,
    ),
    EquationRow(
      symbol: 'A_sv',
      equation: 'n_legs · π d_s² / 4',
      substitution:
          '${_n(curve.stirrupLegs, 0)} × π × ${_n(curve.stirrupBarMm, 0)}² / 4',
      result: _n(curve.asvMm2, 1),
      unit: unitOf('mm²'),
      source: EquationSource.office,
    ),
    EquationRow(
      symbol: 'V_s',
      equation: 'A_sv f_yds d / s',
      substitution:
          '${_n(curve.asvMm2, 1)} × ${_n(curve.fyds, 1)} × ${_n(curve.depthMm, 1)} / '
          '${_n(spacingMm, 0)} / 1000',
      result: _n(
        capacity - curve.concreteKN < 0 ? 0 : capacity - curve.concreteKN,
        1,
      ),
      unit: unitOf('kN'),
      source: EquationSource.flexure,
    ),
    EquationRow(
      symbol: 'V',
      equation: 'min(V_umax, V_c + V_s)',
      substitution:
          'min(${_n(curve.ceilingKN, 1)}, ${_n(curve.concreteKN, 1)} + '
          '${_n(capacity - curve.concreteKN < 0 ? 0 : capacity - curve.concreteKN, 1)})',
      result: _n(capacity, 1),
      unit: unitOf('kN'),
      source: EquationSource.shearCeiling,
    ),
    EquationRow(
      symbol: 'q_u',
      equation: 'Q / (b d)',
      substitution:
          '${_n(demandKN, 1)} × 1000 / (${_n(curve.widthMm, 0)} × ${_n(curve.depthMm, 1)})',
      result: _n(qDemand, 3),
      unit: 'MPa',
      source: EquationSource.concreteShear,
    ),
  ];
}

/// The steel floor on a column ring, with the verdict on this ring.
EquationRow steelMinimumRow({
  required double steelPct,
  required double minPct,
  required double grossAreaMm2,
}) => EquationRow(
  symbol: 'A_s,min',
  equation:
      'max(0.008 A_req, 0.006 A_act), with A_req taken as A_act: 0.008 A_act',
  substitution:
      '0.008 × ${_n(grossAreaMm2, 0)} = ${_n(0.008 * grossAreaMm2, 0)} mm² '
      '(${_n(minPct, 2)}%)  ·  provided ${_n(steelPct, 2)}% '
      '(${_n(steelPct / 100 * grossAreaMm2, 0)} mm²)',
  result: steelPct < minPct - 1e-9
      ? 'UNDER-MINIMUM'
      : (steelPct > 4.0 ? 'over the ceiling' : 'above the floor'),
  unit: '',
  source: 'ECP 203 cl. 6-4-7(a), p.6-55',
);

/// The steel ceiling on a column ring, for the page that prints it.
EquationRow steelCeilingRow({
  required double steelPct,
  required double maxPct,
}) => EquationRow(
  symbol: 'ρ_max',
  equation: '4% interior, 5% edge, 6% corner of A_g',
  substitution: 'provided ${_n(steelPct, 2)}% against ${_n(maxPct, 2)}%',
  result: _n(maxPct, 2),
  unit: '%',
  source: EquationSource.steelCeiling,
);
