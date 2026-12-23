// Torsion in a reinforced-concrete section: the stress it puts on the
// concrete, the closed stirrups it needs, the extra longitudinal steel, and
// the two limits that decide whether the section can carry it at all.
//
// The arithmetic is his workbook's own torsion calculator, cell for cell:
//   Inputs rows 171..195 (rectangular section) and 330..344 (hollow section),
//   wired the way the Beams sheet wires it (CZ, DA..DI, BO, CH).
// Every number this file returns carries the source it came from, because a
// number without a source is the thing he said he does not want.
//
// Nothing here decides the torsion type. Equilibrium torsion and compatibility
// torsion are different designs, so the caller must name the type; with no
// type the design refuses and says why.

import 'dart:math' as math;

/// Where a number came from. Four kinds, because "I do not know" is useful
/// information only when it says which kind of not-knowing it is:
///
///   codeVerified   - a clause read off the printed code, with its page.
///   codeUnverified - a clause number that comes from his workbook or from an
///                    earlier reading and has not been checked against the
///                    print in this build.
///   workbook       - a value from his file: a formula, a limit, a number. Not
///                    a clause at all, and not dressed as one.
///   engineering    - no clause behind it; this app chose it, and says so.
enum TorsionSourceKind { codeVerified, codeUnverified, workbook, engineering }

class TorsionSource {
  const TorsionSource(
    this.kind,
    this.reference, {
    this.page = '',
    this.note = '',
  });

  const TorsionSource.clause(
    String reference, {
    String page = '',
    String note = '',
  }) : kind = TorsionSourceKind.codeVerified,
       reference = reference,
       page = page,
       note = note;

  /// A clause number that came from the workbook or from an earlier reading
  /// and has not been confirmed against the print.
  const TorsionSource.unverified(
    String reference, {
    String page = '',
    String note = '',
  }) : kind = TorsionSourceKind.codeUnverified,
       reference = reference,
       page = page,
       note = note;

  const TorsionSource.cell(String reference, {String note = ''})
    : kind = TorsionSourceKind.workbook,
      reference = reference,
      page = '',
      note = note;

  const TorsionSource.origin(String reference, {String note = ''})
    : kind = TorsionSourceKind.engineering,
      reference = reference,
      page = '',
      note = note;

  final TorsionSourceKind kind;
  final String reference;
  final String page;
  final String note;

  /// A clause number that has not been read off the printed code is not a code
  /// source, whatever it looks like: it is an origin, and it says so.
  bool get isPrintedCode => kind == TorsionSourceKind.codeVerified;

  /// The short badge the screen prints beside the value: a symbol and a word,
  /// so the four kinds are told apart by shape as well as by colour.
  String get badge {
    switch (kind) {
      case TorsionSourceKind.codeVerified:
        return '● code, verified';
      case TorsionSourceKind.codeUnverified:
        return '◐ code, not verified';
      case TorsionSourceKind.workbook:
        return '○ workbook value';
      case TorsionSourceKind.engineering:
        return '◇ engineering origin';
    }
  }

  String get label {
    switch (kind) {
      case TorsionSourceKind.codeVerified:
        return page.isEmpty
            ? 'ECP 203-2025 $reference'
            : 'ECP 203-2025 $reference, p. $page';
      case TorsionSourceKind.codeUnverified:
        return page.isEmpty
            ? 'ECP 203-2025 $reference (from the workbook, not yet checked against the print)'
            : 'ECP 203-2025 $reference, p. $page (from the workbook, not yet checked against the print)';
      case TorsionSourceKind.workbook:
        return 'Workbook $reference';
      case TorsionSourceKind.engineering:
        return 'Engineering origin: $reference';
    }
  }

  String get labelWithNote => note.isEmpty ? label : '$label ($note)';
}

/// One printed number and the source it came from.
class TorsionQuantity {
  const TorsionQuantity(
    this.name,
    this.value,
    this.unit,
    this.source, {
    this.decimals = 3,
    this.note = '',
  });

  final String name;
  final double value;
  final String unit;
  final TorsionSource source;
  final int decimals;
  final String note;

  String get valueText {
    if (value.isNaN) return 'not computed';
    if (value.isInfinite) return 'no limit';
    return value.toStringAsFixed(decimals);
  }

  /// The line the screen prints: the number, its unit, and where it came from.
  String get line => note.isEmpty
      ? '$name = $valueText $unit  ·  ${source.labelWithNote}'
      : '$name = $valueText $unit  ·  ${source.labelWithNote}  ·  $note';
}

/// Which member the section belongs to. The code's torsion clauses are written
/// for beams; a slab or a wall is the same section arithmetic applied to a
/// different element, and that is stated rather than hidden.
enum TorsionMember { beam, slab, wall }

/// Equilibrium or compatibility. There is no default: an unnamed type is not
/// a type.
enum TorsionType {
  /// The torsion the structure needs for equilibrium. All of it is designed
  /// for; none may be reduced.
  equilibrium,

  /// The torsion that follows from compatibility of deformations. The section
  /// may be designed for less than the elastic value, down to the torsion that
  /// cracks it, and the design says how much that saved.
  compatibility,
}

class TorsionInputs {
  const TorsionInputs({
    required this.widthMm,
    required this.depthMm,
    required this.effectiveDepthMm,
    required this.coverMm,
    required this.stirrupMm,
    required this.fcu,
    required this.fy,
    required this.fys,
    required this.torsionKNm,
    required this.shearStressMpa,
    required this.shearConcreteMpa,
    this.type,
    this.member = TorsionMember.beam,
    this.hollowWallThicknessMm = 0,
    this.longBarMm = 16,
    this.stirrupBarMm = 8,
    this.gammaC = 1.5,
    this.gammaS = 1.15,
    this.perimeterBarSpacingLimitMm = 300,
  });

  final double widthMm, depthMm, effectiveDepthMm, coverMm, stirrupMm;
  final double fcu, fy, fys;

  /// The torsion the member is designed for, kN.m, as entered or as the
  /// analysis gives it.
  final double torsionKNm;

  /// q_u, the shear stress the beam engine computed for this same section,
  /// N/mm2. Taken from the engine rather than recomputed, so the number the
  /// torsion check combines is the number the shear check printed.
  final double shearStressMpa;

  /// q_cu for shear, N/mm2, from the beam engine (Beams CN8): 0.12 sqrt on the
  /// cracked branch, 0.16 sqrt on the uncracked one.
  final double shearConcreteMpa;

  final TorsionType? type;
  final TorsionMember member;

  /// Zero for a solid section. For a hollow (box) section, the real wall
  /// thickness; the design uses the lesser of it and A_oh/p_h.
  final double hollowWallThicknessMm;

  final double longBarMm, stirrupBarMm;
  final double gammaC, gammaS;

  /// The limit on spacing of the longitudinal torsion bars around the
  /// perimeter, mm.
  final double perimeterBarSpacingLimitMm;

  bool get isHollow => hollowWallThicknessMm > 0;
}

/// The steel a torsion design asks for, and the steel the detailing gives.
class TorsionSteel {
  const TorsionSteel({
    required this.astrPerSpacingMm2PerMm,
    required this.asvTotalMm2PerMm,
    required this.aslMm2,
    required this.stirrupBarMm,
    required this.legs,
    required this.spacingMm,
    required this.spacingMaxMm,
    required this.providedAstrMm2PerMm,
    required this.longBarMm,
    required this.longBarCount,
    required this.providedAslMm2,
    required this.perimeterSpacingMm,
  });

  final double astrPerSpacingMm2PerMm;
  final double asvTotalMm2PerMm;
  final double aslMm2;
  final double stirrupBarMm;
  final double legs;
  final double spacingMm;
  final double spacingMaxMm;
  final double providedAstrMm2PerMm;
  final double longBarMm;
  final double longBarCount;
  final double providedAslMm2;
  final double perimeterSpacingMm;

  /// The provided area per millimetre is the whole closed stirrup, both legs,
  /// so it is compared with the total the section asks for (torsion plus
  /// shear), not with the torsion part alone.
  bool get stirrupsOk => providedAstrMm2PerMm + 1e-12 >= asvTotalMm2PerMm;
  bool get longitudinalOk => providedAslMm2 + 1e-9 >= aslMm2;
}

class TorsionDesign {
  const TorsionDesign({
    required this.verdict,
    required this.reason,
    required this.quantities,
    required this.refused,
    required this.ignored,
    this.steel,
    this.torsionDesignKNm = 0,
    this.torsionAppliedKNm = 0,
    this.crackingKNm = 0,
    this.typeEffect = '',
  });

  /// PASS, FAIL or REVIEW, the way the rest of the app words a verdict.
  final String verdict;

  /// The sentence under the verdict: why it says what it says.
  final String reason;

  /// Every number this design printed, in the order it was computed.
  final List<TorsionQuantity> quantities;

  /// True when the design stopped instead of printing steel.
  final bool refused;

  /// True when the torsion is below the limit at which the code lets it be
  /// left out; then no torsion steel is required and none is printed.
  final bool ignored;

  final TorsionSteel? steel;

  /// The torsion the analysis gave, and the torsion actually designed for.
  /// They differ only for compatibility torsion, and the difference is printed.
  final double torsionDesignKNm;
  final double torsionAppliedKNm;
  final double crackingKNm;

  /// How the chosen type changed the design, in numbers. Empty when the type
  /// did not change anything. The two types are not a label: equilibrium
  /// carries all of it, compatibility is designed at the cracking moment, and
  /// the stirrups fall while the longitudinal minimum can rise, because
  /// Eq. 4-63-b is a floor the torsion contribution is subtracted from.
  final String typeEffect;

  bool get ok =>
      !refused &&
      (ignored ||
          (steel?.stirrupsOk ?? false) && (steel?.longitudinalOk ?? false));
}

/// The tension development length, mm: his workbook's `ld_tens` lookup, which
/// is Table 4-9 (p. 4-53) in multiples of the bar diameter. fcu is taken at the
/// first tabulated strength at or below the concrete's, floored at 20.
double tensionDevelopmentLength({
  required double fcu,
  required double fy,
  required double barMm,
}) {
  const strengths = [20.0, 25.0, 30.0, 35.0, 40.0, 45.0];
  const mild = [38.0, 36.0, 35.0, 35.0, 35.0, 35.0];
  const high = [60.0, 55.0, 50.0, 45.0, 42.0, 40.0];
  final f = fcu < 20 ? 20.0 : fcu;
  var idx = 0;
  for (var k = 0; k < strengths.length; k++) {
    if (strengths[k] <= f) idx = k;
  }
  final table = fy <= 280 ? mild : high;
  return table[idx] * barMm;
}

/// The torsion design for one section.
///
/// Sources: the clause numbers recorded while reading the code and while
/// building the workbook's calculator. Where the workbook carries a formula
/// but no clause number, the source is the workbook cell and the number is
/// marked as needing the clause, not dressed in one.
TorsionDesign designTorsion(TorsionInputs i) {
  final q = <TorsionQuantity>[];
  final sqFc = math.sqrt(i.fcu / i.gammaC);

  // Geometry: the stirrup centreline, which is what the workbook uses
  // (Beams DA8: b - 2(cov + phi/2)).
  final x1 = i.widthMm - 2 * (i.coverMm + i.stirrupMm / 2);
  final y1 = i.depthMm - 2 * (i.coverMm + i.stirrupMm / 2);
  final aoh = x1 * y1;
  final ph = 2 * (x1 + y1);
  final teWall = aoh / ph;
  final te = i.isHollow ? math.min(teWall, i.hollowWallThicknessMm) : teWall;

  q.add(
    TorsionQuantity(
      'x1',
      x1,
      'mm',
      const TorsionSource.cell('Beams!DA8 (stirrup centreline)'),
      decimals: 1,
      note: 'b - 2(cover + phi_st/2)',
    ),
  );
  q.add(
    TorsionQuantity(
      'y1',
      y1,
      'mm',
      const TorsionSource.cell('Beams!DA8 (stirrup centreline)'),
      decimals: 1,
      note: 'h - 2(cover + phi_st/2)',
    ),
  );
  q.add(
    TorsionQuantity(
      'A_oh',
      aoh,
      'mm2',
      const TorsionSource.cell('Beams!DA8'),
      decimals: 0,
      note: 'area enclosed by the stirrup centreline',
    ),
  );
  q.add(
    TorsionQuantity(
      'p_h',
      ph,
      'mm',
      const TorsionSource.cell('Beams!DB8'),
      decimals: 0,
      note: 'perimeter of the stirrup centreline',
    ),
  );
  q.add(
    TorsionQuantity(
      't_e',
      te,
      'mm',
      const TorsionSource.cell('Beams!DC8'),
      decimals: 2,
      note: i.isHollow
          ? 'min(A_oh/p_h, wall thickness): the wall thickness is the lesser of the two'
          : 'A_oh/p_h, the equivalent wall of a solid section',
    ),
  );

  // Torsional shear stress. Solid: Beams!DD8 (2 x 0.85 A_oh t_e). Hollow: the
  // same expression with the real wall, Inputs!C341.
  final qtu = i.torsionKNm * 1e6 / (2 * 0.85 * aoh * te);
  q.add(
    TorsionQuantity(
      'q_tu',
      qtu,
      'N/mm2',
      i.isHollow
          ? const TorsionSource.cell(
              'Inputs!C341',
              note: 'hollow-section stress, same form as the solid one',
            )
          : const TorsionSource.cell('Beams!DD8'),
      note: 'T x 10^6 / (2 x 0.85 A_oh t_e); the clause number for this form is not recorded in the workbook, so it is not printed as one',
    ),
  );

  q.add(
    TorsionQuantity(
      'q_u',
      i.shearStressMpa,
      'N/mm2',
      const TorsionSource.cell('Beams!BM8, read from the shear engine'),
      note: 'the same number the shear row prints',
    ),
  );

  final qumax = math.min(0.7 * sqFc, 4.4);
  q.add(
    TorsionQuantity(
      'q_u,max',
      qumax,
      'N/mm2',
      const TorsionSource.clause('Eq. 4-27, Table 4-3', page: '4-19'),
      note: 'MIN(0.7 sqrt(fcu/gamma_c), 4.4), Inputs!C185',
    ),
  );

  // The combined stress: root-sum-square for a solid section (Eq. 4-58), the
  // arithmetic sum for a hollow one (Eq. 4-59). The two rules differ and both
  // are the workbook's.
  final combined = i.isHollow
      ? (i.shearStressMpa + qtu)
      : math.sqrt(i.shearStressMpa * i.shearStressMpa + qtu * qtu);
  q.add(
    TorsionQuantity(
      i.isHollow ? 'q_u + q_tu' : 'root(q_u^2 + q_tu^2)',
      combined,
      'N/mm2',
      i.isHollow
          ? const TorsionSource.clause(
              'Eq. 4-59',
              note: 'hollow section: the stresses add, they do not combine as a root',
            )
          : const TorsionSource.clause('Eq. 4-58'),
    ),
  );

  final qcuTorsion = math.min(i.shearConcreteMpa / 2, 0.12 * sqFc);
  q.add(
    TorsionQuantity(
      'q_cu (torsion)',
      qcuTorsion,
      'N/mm2',
      i.isHollow
          ? const TorsionSource.clause(
              'Eq. 4-29',
              page: '4-19',
              note: 'hollow sections use the uncracked 0.16 sqrt; the workbook marks this reading REVIEW',
            )
          : const TorsionSource.clause('Eq. 4-30', page: '4-21'),
      note: i.isHollow
          ? '0.16 sqrt(fcu/gamma_c)'
          : 'MIN(q_cu/2, 0.12 sqrt(fcu/gamma_c))',
    ),
  );

  final threshold = 0.06 * sqFc;
  q.add(
    TorsionQuantity(
      'q_t,ignore',
      threshold,
      'N/mm2',
      const TorsionSource.unverified(
        'Eq. 4-28',
        note: 'the number is the workbook\'s (Inputs!C188) and the workbook says its wording was never checked; it decides whether torsion steel is required at all',
      ),
      note: '0.06 sqrt(fcu/gamma_c)',
    ),
  );

  // Torsion at which the section cracks: the same stress limit, expressed as a
  // moment. This is the value compatibility torsion may be reduced to.
  final crackingKNm = threshold * 2 * 0.85 * aoh * te / 1e6;
  q.add(
    TorsionQuantity(
      'T_cr',
      crackingKNm,
      'kN.m',
      const TorsionSource.origin(
        'the torsion that reaches the 0.06 sqrt(fcu/gamma_c) limit: the same threshold read as a moment',
      ),
      note:
          'used only for compatibility torsion, and only when the type says so',
    ),
  );

  // ---- the two limits that decide whether the section works at all --------
  if (combined > qumax) {
    return TorsionDesign(
      verdict: 'FAIL',
      reason:
          'the section is too small for this torsion: ${combined.toStringAsFixed(3)} N/mm2 of '
          'combined stress against a limit of ${qumax.toStringAsFixed(3)} (${i.isHollow ? 'Eq. 4-59' : 'Eq. 4-58'}). '
          'No steel is printed: a bigger section is the answer, not more bars',
      quantities: q,
      refused: true,
      ignored: false,
      torsionDesignKNm: i.torsionKNm,
      torsionAppliedKNm: i.torsionKNm,
      crackingKNm: crackingKNm,
    );
  }

  // The type is the engineer's, never this file's.
  if (i.type == null) {
    return TorsionDesign(
      verdict: 'REVIEW',
      reason:
          'the torsion type is not chosen. Equilibrium torsion is carried in full; compatibility '
          'torsion may be designed for less, down to ${crackingKNm.toStringAsFixed(2)} kN.m. The two give '
          'different steel, so no steel is printed until the type is named',
      quantities: q,
      refused: true,
      ignored: false,
      torsionDesignKNm: i.torsionKNm,
      torsionAppliedKNm: i.torsionKNm,
      crackingKNm: crackingKNm,
    );
  }

  final type = i.type!;
  final applied = type == TorsionType.compatibility
      ? math.min(i.torsionKNm, math.max(crackingKNm, 0.0))
      : i.torsionKNm;

  // Strictly below the limit: at the limit itself the section is designed, and
  // that is exactly where compatibility torsion lands when it is reduced to
  // T_cr.
  if (applied <= 0 || qtu < threshold - 1e-9) {
    final qtuApplied = applied * 1e6 / (2 * 0.85 * aoh * te);
    return TorsionDesign(
      verdict: type == TorsionType.compatibility ? 'PASS' : 'PASS',
      reason: type == TorsionType.compatibility
          ? 'compatibility torsion reduced to ${applied.toStringAsFixed(2)} kN.m '
                '(q_tu = ${qtuApplied.toStringAsFixed(3)} N/mm2) is below the '
                '${threshold.toStringAsFixed(3)} N/mm2 limit, so no torsion steel is required'
          : 'q_tu = ${qtu.toStringAsFixed(3)} N/mm2 is below the ${threshold.toStringAsFixed(3)} N/mm2 limit, '
                'so no torsion steel is required',
      quantities: q,
      refused: false,
      ignored: true,
      torsionDesignKNm: i.torsionKNm,
      torsionAppliedKNm: applied,
      crackingKNm: crackingKNm,
    );
  }

  // ---- required steel -----------------------------------------------------
  final qtuApplied = applied * 1e6 / (2 * 0.85 * aoh * te);
  if (applied != i.torsionKNm) {
    q.add(
      TorsionQuantity(
        'q_tu,design',
        qtuApplied,
        'N/mm2',
        const TorsionSource.origin(
          'compatibility torsion designed at the reduced moment, not the elastic one',
        ),
        note: 'the number the steel below is sized from',
      ),
    );
  }

  final fysd = math.min(i.fys, 420.0);
  final astrS = applied * 1e6 / (1.7 * x1 * y1 * fysd / i.gammaS);
  q.add(
    TorsionQuantity(
      'A_str/s',
      astrS,
      'mm2/mm',
      const TorsionSource.cell('Inputs!C189'),
      note: 'T x 10^6 / (1.7 x1 y1 f_yst/gamma_s)',
    ),
  );

  final astrSMin = i.widthMm / (6 * fysd);
  q.add(
    TorsionQuantity(
      'A_str/s,min',
      astrSMin,
      'mm2/mm',
      const TorsionSource.cell('Inputs!K189'),
      note: 'b / (6 f_yst)',
    ),
  );

  final shearExcess = i.shearStressMpa > qcuTorsion
      ? (i.shearStressMpa - qcuTorsion) * i.widthMm / (i.fys / i.gammaS)
      : 0.0;
  q.add(
    TorsionQuantity(
      'A_sv/s (shear)',
      shearExcess,
      'mm2/mm',
      const TorsionSource.cell('Inputs!C190'),
      note: '(q_u - q_cu) b / (f_ys/gamma_s)',
    ),
  );

  final asvSMin = 0.4 * i.widthMm / fysd;
  final asvTotal = math.max(2 * astrS + shearExcess, asvSMin);
  q.add(
    TorsionQuantity(
      'A_sv/s (total)',
      asvTotal,
      'mm2/mm',
      const TorsionSource.clause('Eq. 4-61, with the floor of Eq. 4-62'),
      note: 'MAX(2 A_str/s + shear, 0.4 b / f_yst); a closed stirrup carries the torsion on both legs',
    ),
  );

  final sMax = math.min(ph / 8, 200.0);
  q.add(
    TorsionQuantity(
      's_max',
      sMax,
      'mm',
      const TorsionSource.clause('Eq. 4-61'),
      note: 'MIN(p_h/8, 200)',
    ),
  );

  final aslA = astrS * ph * fysd / i.fy;
  final aslB = math.max(
    0.0,
    0.4 * sqFc * i.widthMm * i.depthMm / (i.fy / i.gammaS) -
        astrS * ph * fysd / i.fy,
  );
  final asl = math.max(aslA, aslB);
  q.add(
    TorsionQuantity(
      'A_sl (Eq. 4-63-a)',
      aslA,
      'mm2',
      const TorsionSource.clause('Eq. 4-63-a'),
      note: 'A_str/s x p_h x f_yst / f_y',
    ),
  );
  q.add(
    TorsionQuantity(
      'A_sl (Eq. 4-63-b)',
      aslB,
      'mm2',
      const TorsionSource.clause('Eq. 4-63-b', page: '4-47'),
      note: '0.4 sqrt(fcu/gamma_c) b h / (f_y/gamma_s) - the first term; matches the scan',
    ),
  );
  q.add(
    TorsionQuantity(
      'A_sl',
      asl,
      'mm2',
      const TorsionSource.clause('Eq. 4-63, the greater of the two'),
      note: 'additional longitudinal steel, added to the bending steel, not instead of it',
    ),
  );

  // ---- what the detailing actually provides ------------------------------
  final barArea = math.pi * i.stirrupBarMm * i.stirrupBarMm / 4;
  final legs = 2.0; // a closed stirrup has two legs in a rectangular section
  final sFromSteel = legs * barArea / asvTotal;
  var spacing = math.min(sFromSteel, sMax);
  spacing = (spacing / 25).floorToDouble() * 25;
  if (spacing < 75) {
    return TorsionDesign(
      verdict: 'FAIL',
      reason:
          'the section is too small for torsion stirrups: T${i.stirrupBarMm.toStringAsFixed(0)} closed '
          'at ${sFromSteel.toStringAsFixed(0)} mm would be needed, and anything under 75 mm is not '
          'buildable. A bigger section is the answer',
      quantities: q,
      refused: true,
      ignored: false,
      torsionDesignKNm: i.torsionKNm,
      torsionAppliedKNm: applied,
      crackingKNm: crackingKNm,
    );
  }
  final providedAstrS = legs * barArea / spacing;
  q.add(
    TorsionQuantity(
      'A_str/s provided',
      providedAstrS,
      'mm2/mm',
      TorsionSource.origin(
        'the bar and spacing chosen above: ${legs.toStringAsFixed(0)} legs of T${i.stirrupBarMm.toStringAsFixed(0)} at $spacing mm',
      ),
      note: 'compared with the required value, not assumed to pass',
    ),
  );

  // Longitudinal bars: at least four, one per corner, at a spacing around the
  // perimeter no wider than the limit.
  final longArea = math.pi * i.longBarMm * i.longBarMm / 4;
  var count = (asl / longArea).ceilToDouble();
  if (count < 4) count = 4;
  final perimeterSpacing = ph / count;
  if (perimeterSpacing > i.perimeterBarSpacingLimitMm) {
    count = (ph / i.perimeterBarSpacingLimitMm).ceilToDouble();
    if (count < 4) count = 4;
  }
  final providedAsl = count * longArea;
  q.add(
    TorsionQuantity(
      'A_sl provided',
      providedAsl,
      'mm2',
      TorsionSource.origin(
        '$count x T${i.longBarMm.toStringAsFixed(0)} placed around the perimeter, one in each corner at least',
      ),
      note:
          'perimeter spacing ${(ph / count).toStringAsFixed(0)} mm, limit ${i.perimeterBarSpacingLimitMm.toStringAsFixed(0)} mm',
    ),
  );
  q.add(
    TorsionQuantity(
      'perimeter spacing',
      ph / count,
      'mm',
      const TorsionSource.cell('Inputs!C723'),
      note: '300 mm in the workbook; the clause behind it was not recorded, so it is printed as the workbook value',
    ),
  );

  // Where the longitudinal torsion bars have to reach: past the section where
  // torsion is required by at least the effective depth, and then anchored for
  // the development length.
  q.add(
    TorsionQuantity(
      'extension beyond the torsion region',
      i.effectiveDepthMm,
      'mm',
      const TorsionSource.origin(
        'the bars run at least the effective depth past the section where torsion stops being required',
      ),
      decimals: 0,
    ),
  );

  final ld = tensionDevelopmentLength(fcu: i.fcu, fy: i.fy, barMm: i.longBarMm);
  q.add(
    TorsionQuantity(
      'Ld',
      ld,
      'mm',
      const TorsionSource.unverified(
        'Table 4-9',
        page: '4-53',
        note: 'his workbook\'s own lookup (ld_tens): 38..35 phi for fy <= 280, 60..40 phi above it, by fcu',
      ),
      decimals: 0,
      note: 'anchorage of the longitudinal torsion bar beyond the section that needs it',
    ),
  );
  q.add(
    TorsionQuantity(
      'bar run past the torsion region',
      i.effectiveDepthMm + ld,
      'mm',
      const TorsionSource.origin(
        'the effective depth plus the development length',
      ),
      decimals: 0,
    ),
  );

  final steel = TorsionSteel(
    astrPerSpacingMm2PerMm: astrS,
    asvTotalMm2PerMm: asvTotal,
    aslMm2: asl,
    stirrupBarMm: i.stirrupBarMm,
    legs: legs,
    spacingMm: spacing,
    spacingMaxMm: sMax,
    providedAstrMm2PerMm: providedAstrS,
    longBarMm: i.longBarMm,
    longBarCount: count,
    providedAslMm2: providedAsl,
    perimeterSpacingMm: ph / count,
  );

  final memberNote = i.member == TorsionMember.beam
      ? ''
      : ' The code writes these clauses for beams; a ${i.member == TorsionMember.slab ? 'slab' : 'wall'} '
            'section is the same arithmetic on a different element, and that is an engineering extension, '
            'not a clause.';

  final verdict = steel.stirrupsOk && steel.longitudinalOk ? 'PASS' : 'FAIL';
  final reducedPrefix = applied != i.torsionKNm
      ? 'compatibility: reduced to ${applied.toStringAsFixed(2)} kN.m from '
            '${i.torsionKNm.toStringAsFixed(2)}. '
      : '';
  final reason = verdict == 'PASS'
      ? '$reducedPrefix'
            'torsion carried: closed T${i.stirrupBarMm.toStringAsFixed(0)} at $spacing mm '
            '(${providedAstrS.toStringAsFixed(3)} mm2/mm against ${asvTotal.toStringAsFixed(3)} required) and '
            '$count T${i.longBarMm.toStringAsFixed(0)} longitudinal '
            '(${providedAsl.toStringAsFixed(0)} mm2 against ${asl.toStringAsFixed(0)} required)$memberNote'
      : '$reducedPrefix'
            'the detailing does not meet the requirement: '
            '${steel.stirrupsOk ? '' : 'stirrups short, '}'
            '${steel.longitudinalOk ? '' : 'longitudinal short'}$memberNote';

  // What the type did, in numbers: the same section designed both ways, so the
  // screen can say what the choice cost or saved rather than only that it was
  // made.
  var typeEffect = '';
  if (type == TorsionType.compatibility && applied < i.torsionKNm) {
    final full = designTorsion(
      TorsionInputs(
        widthMm: i.widthMm,
        depthMm: i.depthMm,
        effectiveDepthMm: i.effectiveDepthMm,
        coverMm: i.coverMm,
        stirrupMm: i.stirrupMm,
        fcu: i.fcu,
        fy: i.fy,
        fys: i.fys,
        torsionKNm: i.torsionKNm,
        shearStressMpa: i.shearStressMpa,
        shearConcreteMpa: i.shearConcreteMpa,
        type: TorsionType.equilibrium,
        member: i.member,
        hollowWallThicknessMm: i.hollowWallThicknessMm,
        longBarMm: i.longBarMm,
        stirrupBarMm: i.stirrupBarMm,
        gammaC: i.gammaC,
        gammaS: i.gammaS,
        perimeterBarSpacingLimitMm: i.perimeterBarSpacingLimitMm,
      ),
    );
    final fs = full.steel;
    typeEffect =
        'compatibility: T reduced from ${i.torsionKNm.toStringAsFixed(2)} to '
        '${applied.toStringAsFixed(2)} kN.m. A_str/s ${astrS.toStringAsFixed(4)} against '
        '${fs == null ? 'n/a' : fs.astrPerSpacingMm2PerMm.toStringAsFixed(4)} at equilibrium, and A_sl '
        '${asl.toStringAsFixed(0)} against ${fs == null ? 'n/a' : fs.aslMm2.toStringAsFixed(0)} mm2: '
        'Eq. 4-63-b is a floor that the torsion term is subtracted from, so a smaller torsion lowers the '
        'stirrups and can raise the longitudinal minimum. Equilibrium torsion has no such reduction.';
  }

  return TorsionDesign(
    verdict: verdict,
    reason: reason,
    quantities: q,
    refused: false,
    ignored: false,
    steel: steel,
    torsionDesignKNm: i.torsionKNm,
    torsionAppliedKNm: applied,
    crackingKNm: crackingKNm,
    typeEffect: typeEffect,
  );
}
