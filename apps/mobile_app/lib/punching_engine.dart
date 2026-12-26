// Punching shear, ported cell by cell from his Inputs sheet, rows 270 to 295:
// the concentric block that Eq 4-46 and Fig 4-13 give (C275 to C284), the
// simplified method of Eq 6-25 (C287 to C294), and the exact method of 6-2-5-6,
// Eqs 6-20 to 6-23 (M286 to M295), which his sheet lights up for an interior
// column only.
//
// Two things are quoted rather than re-derived, because they are his words
// about his own numbers: the verdict sentences in M294 and the note under the
// exact block in L295. They are printed exactly as the sheet prints them.

import 'dart:math' as math;

/// The state a verdict is in, as a value.
///
/// It used to be a mark in front of the sentence - U+26A0 fail, U+2713 pass,
/// U+2139 review - and none of the three is in Manrope or in either Plex
/// static, so on a report page each printed as an empty box. A state is not
/// text: the word for it is printed by the layer that knows the reader's
/// language (l10n.dart, punchStateWord), and this engine stays pure Dart.
enum PunchState { pass, fail, review, notComputed }

/// The verdict sentences, verbatim from M294.
const String punchInteriorOnly = 'داخلي فقط | interior only';
const String punchMNotHeld = 'M not held';
const String punchQOk = 'q ≤ qcup';
const String punchQOver = 'q > qcup';

/// The refusal, when the grade the block divides by is not the project's.
///
/// Capacity goes with sqrt(fcu), so the number this block prints is not a
/// property of punching shear - it is a property of punching shear in a
/// concrete of a given grade. 30 MPa was the app's own, and the screen had no
/// way to say so.
const String punchNoFcu =
    'مش مدخلة: رتبة الخرسانة f_cu | the concrete grade is not entered';

/// His note under the exact block, verbatim from L295.
const String punchExactNote =
    'Eq 6-23 term 1 as printed: d[(c1+d)/6]^3, about 1% of Jcy; the numerator '
    'reading raises Jcy 35% and drops q 26%. Built as printed. C_CD is defined '
    'in neither print (2020 p 6-33, 2025 p 6-30): both define only C_AB, Eq '
    '6-24-b, so C_CD follows by swapping c1 and c2.';

/// The constants the block reads from the rest of the sheet: fcu and gam_c for
/// Eq 4-46, and the three beta values Eq 6-25 names for the column types.
class PunchConfig {
  const PunchConfig({
    // No default, and the reason is a formula: q_cup goes with
    // sqrt(fcu / gamma_c), so a 30 MPa block beside a C40 project prints a
    // capacity 13 % below the concrete it is describing, and nothing on the
    // sheet would say which concrete it used.
    this.fcu,
    this.gammaC = 1.5,
    this.betaInterior = 1.15,
    this.betaEdge = 1.30,
    this.betaCorner = 1.50,
  });

  /// The concrete grade, from the project. Null when the project has not
  /// entered one, and then there is no design.
  final double? fcu;

  /// gamma_c, and the three beta values of Eq 6-25. These are the code's, not
  /// the project's: 1.5 is the partial factor and 1.15/1.30/1.50 are the
  /// factors the clause names for interior, edge and corner. They stay here as
  /// constants.
  final double gammaC;
  final double betaInterior;
  final double betaEdge;
  final double betaCorner;

  /// What the block is missing, named one at a time.
  List<String> get missing => [if (fcu == null) 'the concrete grade f_cu'];

  double betaFor(int columnType) => switch (columnType) {
    1 => betaInterior,
    2 => betaEdge,
    _ => betaCorner,
  };
}

/// The inputs the sheet asks for: C270 to C274, and C287 with M287 for the
/// exact method. M is nullable because his own sheet leaves it blank, and a
/// blank M is the state the sheet refuses to pass.
class PunchInput {
  const PunchInput({
    required this.columnType,
    required this.aMm,
    required this.bMm,
    required this.dMm,
    required this.qupKn,
    this.qKn,
    this.momentKnm,
  });

  /// 1 interior, 2 edge, 3 corner (C270).
  final int columnType;

  /// a, the column dimension, perpendicular to the edge on an edge column
  /// (C271).
  final double aMm;

  /// b, the column dimension, parallel to the edge on an edge column (C272).
  final double bMm;

  /// The effective slab depth d (C273).
  final double dMm;

  /// The factored punching force, concentric (C274).
  final double qupKn;

  /// The design shear at the column for the transfer methods (C287).
  final double? qKn;

  /// The unbalanced moment M (M287). Blank in his own sheet.
  final double? momentKnm;

  /// The design, or null when `config` is missing the grade.
  PunchDesign? design(PunchConfig config) => designPunching(this, config);
}

class PunchDesign {
  const PunchDesign({
    required this.input,
    required this.boMm,
    required this.alpha,
    required this.lambdaS,
    required this.qcupA,
    required this.qcupB,
    required this.qcupC,
    required this.qcupUsed,
    required this.qupConcentric,
    required this.ratioConcentric,
    required this.capacityKn,
    required this.beta,
    required this.qSimplified,
    required this.ratioSimplified,
    required this.maxQKn,
    required this.exactActive,
    required this.b1Mm,
    required this.b2Mm,
    required this.gammaF,
    required this.gammaV,
    required this.jcyMm4,
    required this.termOneMm4,
    required this.qExact,
    required this.verdict,
    required this.state,
  });

  final PunchInput input;

  // C275 to C284.
  final double boMm;
  final double alpha;
  final double lambdaS;
  final double qcupA;
  final double qcupB;
  final double qcupC;
  final double qcupUsed;
  final double qupConcentric;
  final double ratioConcentric;
  final double capacityKn;

  // C287 to C294, the simplified method of Eq 6-25.
  final double beta;
  final double? qSimplified;
  final double? ratioSimplified;
  final double? maxQKn;

  /// True only on an interior column, which is the gate his sheet puts on the
  /// exact block (M288 to M293 are all IF($C$270=1, ..., "")).
  final bool exactActive;

  // M288 to M293.
  final double? b1Mm;
  final double? b2Mm;
  final double? gammaF;
  final double? gammaV;
  final double? jcyMm4;
  final double? termOneMm4;
  final double? qExact;

  /// M294, the sheet's own sentence.
  final String verdict;

  /// The verdict's state, so a screen colours it and prints its word without
  /// testing the sentence for a character.
  final PunchState state;

  /// Term 1 as a share of Jcy, from the numbers this design prints, so the
  /// ratio on the screen divides from the figures beside it.
  double? get termOneShare =>
      (jcyMm4 == null || termOneMm4 == null || jcyMm4 == 0)
      ? null
      : termOneMm4! / jcyMm4!;
}

/// The block, exactly as the sheet computes it.
/// The block, or null when the project has not given the grade it divides by.
///
/// Null rather than a zero-filled design: a design that could not be computed
/// does not exist, and a `PunchDesign` full of zeroes says the opposite - it
/// prints, it sorts, it exports, and it is wrong.
PunchDesign? designPunching(PunchInput i, PunchConfig config) {
  if (config.missing.isNotEmpty) return null;
  // C275, Fig 4-13.
  final bo = switch (i.columnType) {
    1 => 2 * (i.aMm + i.bMm + 2 * i.dMm),
    2 => 2 * i.aMm + i.bMm + 2 * i.dMm,
    _ => i.aMm + i.bMm + i.dMm,
  };
  // C276.
  final alpha = switch (i.columnType) {
    1 => 4.0,
    2 => 3.0,
    _ => 2.0,
  };
  // C277.
  final lambdaS = math.min(1.0, math.pow(1000 / i.dMm, 0.25).toDouble());
  final root = math.sqrt(config.fcu! / config.gammaC);
  // C278 to C280.
  final qa = 0.8 * lambdaS * (alpha * i.dMm / bo + 0.2) * root;
  final qb =
      0.316 *
      lambdaS *
      (0.5 + math.min(i.aMm, i.bMm) / math.max(i.aMm, i.bMm)) *
      root;
  final qc = 0.316 * lambdaS * root;
  // C281, the 1.70 cap.
  final qcup = math.min(math.min(qa, qb), math.min(qc, 1.70));
  // C282.
  final qup = (bo <= 0 || i.dMm <= 0) ? 0.0 : i.qupKn * 1000 / (bo * i.dMm);
  // C284.
  final capacity = qcup * bo * i.dMm / 1000;

  // C287 to C294, Eq 6-25.
  final beta = config.betaFor(i.columnType);
  final qSimplified = (bo <= 0 || i.dMm <= 0 || i.qKn == null)
      ? null
      : i.qKn! * beta * 1000 / (bo * i.dMm);
  final ratioSimplified = qSimplified == null ? null : qSimplified / qcup;
  final maxQ = qcup * bo * i.dMm / beta / 1000;

  // M288 to M293, gated exactly where the sheet gates them.
  final active = i.columnType == 1;
  double? b1, b2, gf, gv, jcy, termOne, qExact;
  if (active) {
    b1 = i.aMm + i.dMm; // M288 = c1 + d
    b2 = i.bMm + i.dMm; // M289 = c2 + d
    gf = 1 / (1 + (2 / 3) * math.sqrt(b1 / b2)); // M290, Eq 6-20
    gv = 1 - gf; // M291, Eq 6-21
    // M292, Eq 6-23. Term 1 is built as printed, d((c1+d)/6)^3, not the
    // numerator reading: the cube sits outside the division in the sheet's own
    // formula and normalising it here would be the silent correction his note
    // forbids.
    termOne = i.dMm * math.pow((i.aMm + i.dMm) / 6, 3).toDouble();
    jcy =
        termOne +
        math.pow(i.dMm, 3) * ((i.aMm + i.dMm) / 6) +
        i.dMm * (math.pow(i.aMm + i.dMm, 2) * (i.bMm + i.dMm)) / 2;
    // M293. The sheet requires M to be a number before it computes anything.
    if (i.momentKnm != null && i.qKn != null) {
      qExact =
          i.qKn! * 1000 / (bo * i.dMm) +
          i.momentKnm! * 1000000 * gv * ((i.aMm + i.dMm) / 2) / jcy;
    }
  }

  // M294, branch for branch.
  final verdict = i.columnType != 1
      ? punchInteriorOnly
      : (i.momentKnm == null
            ? punchMNotHeld
            : (qExact != null && qExact <= qcup ? punchQOk : punchQOver));
  final state = i.columnType != 1
      ? PunchState.review
      : (i.momentKnm == null
            ? PunchState.notComputed
            : (qExact != null && qExact <= qcup
                  ? PunchState.pass
                  : PunchState.fail));

  return PunchDesign(
    input: i,
    boMm: bo,
    alpha: alpha,
    lambdaS: lambdaS,
    qcupA: qa,
    qcupB: qb,
    qcupC: qc,
    qcupUsed: qcup,
    qupConcentric: qup,
    ratioConcentric: qup / qcup,
    capacityKn: capacity,
    beta: beta,
    qSimplified: qSimplified,
    ratioSimplified: ratioSimplified,
    maxQKn: maxQ,
    exactActive: active,
    b1Mm: b1,
    b2Mm: b2,
    gammaF: gf,
    gammaV: gv,
    jcyMm4: jcy,
    termOneMm4: termOne,
    qExact: qExact,
    verdict: verdict,
    state: state,
  );
}
