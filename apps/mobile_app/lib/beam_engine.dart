import 'ribbed_solid_part.dart' show kTable44;
import 'slab_engine.dart';
import 'k_limits.dart';
import 'stirrup_detail.dart';
import 'seismic_engine.dart';
import 'torsion_engine.dart';

/// The grades item 1 of p.4-9 steps its waiver at, in MPa: 240 is the mild
/// steel the 0.20 applies to, and 350 and 420 are the two steps the printed
/// table names. Above 420 the item prints no waiver.
const double kFyMildMpa = 240;
const double kFyStep350Mpa = 350;
const double kFyStep420Mpa = 420;

/// Item 5 of p.4-9: the steel a section may hold, as a fraction of `b h`, on
/// the sum of the two faces.
const double kSteelCeiling = 0.04;

// ---- beam flexure and shear, rectangular section (Beams rows 8..93) --------
// Transcribed: AN8 d = t - cov_b - d_bs - d_bb/2;
// AS8 As,min = MAX(bm_k1*sqrt(fcu)/fy, bm_k2/fy)*b*d  (bm_k1 0.225, bm_k2 1.1,
// Tables!C17/C18); AZ8 Mu,lim = K_lim*fcd*b*d_top^2/1e6;
// BL8 Q = MAX(Qu left, Qu right); BM8 qu = Q*1000/(b*d).
// Torsion is designed here now, not deferred: the block in lib/torsion_engine.dart
// carries the stress, the two limits, the closed stirrups and the extra
// longitudinal steel, each number with its source. A beam with no torsion takes
// exactly the path it took before, so no shear number moves.
//
// Boundaries, stated rather than approximated: the T-section flange branch of
// AT8 needs the effective flange width and is not migrated.

// ---- two checks the engine did not make, added because a beam that passes
// flexure and shear can still be laterally unstable or crush the concrete it
// sits on. Both are stated with their clause, and a check whose inputs are not
// held says so instead of passing quietly.

/// The lateral slenderness limit of a beam, cl 6-3-1-7, printed p.6-38.
///
/// The unbraced lateral length may not exceed MIN(40 b_c, 200 b_c^2 / d) for a
/// simply supported or continuous beam, and MIN(20 b_c, 80 b_c^2 / d) for a
/// cantilever, every length in mm. b_c is the web width and d the effective
/// depth. Which of the two terms governs is named, so a card can print the
/// number that decided it rather than a bare verdict.
class LateralSlenderness {
  const LateralSlenderness({
    required this.unbracedMm,
    required this.limitMm,
    required this.term,
    required this.cantilever,
  });

  final double unbracedMm;
  final double limitMm;

  /// '40 b_c' or '200 b_c^2/d' for a span, '20 b_c' or '80 b_c^2/d' for a
  /// cantilever: the term that produced [limitMm].
  final String term;
  final bool cantilever;

  bool get ok => unbracedMm <= limitMm;
  double get ratio => limitMm <= 0 ? double.infinity : unbracedMm / limitMm;
}

LateralSlenderness lateralSlendernessCheck({
  required double webWidthMm,
  required double effectiveDepthMm,
  required double unbracedLengthMm,
  bool cantilever = false,
}) {
  final b = webWidthMm;
  final d = effectiveDepthMm > 0 ? effectiveDepthMm : 0.0;
  // cl. 6-3-1-7, printed p.6-38: MIN(40 b, 200 b^2/d) for a simply supported or
  // continuous beam and MIN(20 b, 80 b^2/d) for a cantilever held against side
  // sway at its support - half the span's limit on both terms, and only for
  // that cantilever. The names carry `limit` so the ledger can see the numbers.
  final limitFirst = cantilever ? 20 * b : 40 * b;
  // b^2/d is unbounded as d goes to zero, so a missing depth leaves the width
  // term as the limit rather than dividing by it.
  const limitBarsSpan = 200;
  const limitBarsCantilever = 80;
  final limitSecond = d > 0
      ? (cantilever
            ? limitBarsCantilever * b * b / d
            : limitBarsSpan * b * b / d)
      : double.infinity;
  final limit = minOf2(limitFirst, limitSecond);
  final term = limit == limitFirst
      ? (cantilever ? '20 b_c' : '40 b_c')
      : (cantilever ? '80 b_c^2/d' : '200 b_c^2/d');
  return LateralSlenderness(
    unbracedMm: unbracedLengthMm,
    limitMm: limit,
    term: term,
    cantilever: cantilever,
  );
}

/// Bearing at a support, cl 4-2-4-1, p.4-49.
///
/// The ultimate bearing is 0.67 A1 (f_cu / gamma_c), multiplied by
/// sqrt(A2/A1) capped at 2 where the resisting area A2 below the loaded area A1
/// is larger, the load spreading at 1 vertical to 2 horizontal (figure 4-3).
/// A2 is only used when the caller holds it: an area nobody measured is not
/// invented, and the factor is 1.00 then, which is the conservative side.
class BearingAtSupport {
  const BearingAtSupport({
    required this.loadedAreaMm2,
    required this.resistingAreaMm2,
    required this.areaFactor,
    required this.capacityKN,
    required this.reactionKN,
  });

  final double loadedAreaMm2;
  final double resistingAreaMm2;
  final double areaFactor;
  final double capacityKN;
  final double reactionKN;

  bool get ok => reactionKN <= capacityKN;
  double get ratio =>
      capacityKN <= 0 ? double.infinity : reactionKN / capacityKN;
}

BearingAtSupport bearingAtSupport({
  required double reactionKN,
  required double fcu,
  required double bearingLengthMm,
  required double beamWidthMm,
  double resistingAreaMm2 = 0,
  double gammaC = 1.5,
}) {
  final a1 = beamWidthMm * bearingLengthMm;
  final factor = resistingAreaMm2 > a1 && a1 > 0
      ? minOf2(sqrtOf(resistingAreaMm2 / a1), 2.0)
      : 1.0;
  final capacityKN = 0.67 * a1 * (fcu / gammaC) * factor / 1000;
  return BearingAtSupport(
    loadedAreaMm2: a1,
    resistingAreaMm2: resistingAreaMm2 > a1 ? resistingAreaMm2 : a1,
    areaFactor: factor,
    capacityKN: capacityKN,
    reactionKN: reactionKN,
  );
}

class BeamResult {
  const BeamResult(
    this.dBottom,
    this.dTop,
    this.asMinTotalMm2,
    this.asPos,
    this.asNegLeft,
    this.asNegRight,
    this.muLimTop,
    this.muLimBottom,
    this.muPos,
    this.muNeg,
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
    this.linkBarLength,
    this.stirrupKg,
    this.qUmax,
    this.tie,
    this.legs, [
    this.torsion,
    this.lateral,
    this.bearing,
    this.review,
    this.flangeConditions = const [],
    this.sideBarsPerFace = 0,
    this.sideBarDiaMm = 0,
    this.flangeSteelLine,
    this.unbracedNote,
    this.seismicStirrups,
    this.asPrimePos = 0,
    this.asPrimeNegLeft = 0,
    this.asPrimeNegRight = 0,
    this.doublyNote = '',
    this.asPrimeFloorPosMm2 = 0,
    this.compressionSteelFloorNote = '',
    this.steelLimitMm2 = 0,
    this.steelProvidedMm2 = 0,
    this.muFlange48Knm = 0,
    // Fail closed. This was `true`, and no caller ever set it, so `flexureOk`
    // accepted any section whose doubly path produced compression steel -
    // including one where the compression steel itself fails its own strain
    // check. A default of true in a verdict is the defect this file has been
    // fixing all night.
    this.doublyOk = false,
  ]);
  final double dBottom, dTop, asMinTotalMm2, asPos, asNegLeft, asNegRight;

  /// The moment the section can take at each face, at the lever arm its own
  /// steel leaves. They are different numbers - the top steel sits lower in the
  /// section than the bottom steel, so dT is larger than dB - and a sagging
  /// moment is carried on the bottom face, a hogging one on the top. Comparing
  /// a sagging moment against [muLimTop] accepted a 350 mm web for a moment its
  /// bottom face could not carry.
  final double muLimTop, muLimBottom, q, qcu;

  /// The moments the section was asked to carry, sagging on the bottom face
  /// and hogging on the top. They are required, not defaulted: [flexureOk] is
  /// read against them, and a result that does not know its own moment cannot
  /// answer whether it carries it. Before this the getter asked only whether a
  /// limit had been computed, so it was true for a section past that limit.
  final double muPos, muNeg;
  final String qBoundary, asBoundary;
  final double sCalc, sMax, asv, stirrupKg;

  /// The stirrup spacing at the support, the shear steel it needs and the
  /// number of links. Null when the section could not be designed. A zero here
  /// reads as a designed section - "0 links at the support" - and a number that
  /// is not a design must not be printable as one.
  final double? sSupport;
  final double? asvReq;
  final double? count;

  /// The developed length of ONE stirrup bar: the perimeter of the link plus
  /// its two hooks, in metres. It is not a development length and it has no
  /// anchorage meaning; it is only ever multiplied by the count and the bar
  /// weight. Named for what it is so nothing downstream can read it as Ld.
  final double linkBarLength;

  /// Eq 4-27: the ceiling on the shear stress a section may carry at all,
  /// MIN(0.70 sqrt(fcu/gamma_c), 4.4) N/mm2. Above it the concrete itself is
  /// the failure and no stirrup spacing saves the section, so the design stops
  /// instead of printing an s under a green tick.
  final double qUmax;

  /// The closed tie as a detail: the same object the column screen draws, and
  /// the same one [linkBarLength] and [stirrupKg] are read off, so the drawing
  /// and the weight cannot disagree.
  final StirrupDetail tie;

  /// How many legs the tie has. The closed tie is the outer two; a four-legged
  /// tie has inner legs whose steel CF8 does not carry, and the detail says so
  /// rather than adding a weight his sheet does not have.
  final double legs;

  /// Why this row has no design, or null when it has one. A review is not a
  /// warning: it says the numbers on the row are not a design and nothing on
  /// it may be used. It exists because the engine used to answer a path it
  /// could not design with zeroes - a beam with torsion whose design came back
  /// empty printed "0 links at the support" as if that were a result.
  final String? review;

  /// The conditions of cl 6-3-1-9 this beam was designed against, each with
  /// its clause and whether it holds. Empty when the beam has no flange.
  final List<FlangeCondition> flangeConditions;

  /// cl 6-3-1-9 (5)/(6): side bars per face on a beam deeper than 600 mm, and
  /// the diameter the clause's own expression gives.
  final int sideBarsPerFace;
  final double sideBarDiaMm;

  /// cl 6-3-1-9 (2): the top steel across the flange, as a schedule line. It is
  /// not part of the beam's longitudinal steel and carries its own mark.
  final String? flangeSteelLine;

  /// cl 6-8-2-2-2: the critical-region spacing limits, or null when the engine
  /// was not told the beam is seismic or was not given a dimension they need.
  final SeismicStirrupLimits? seismicStirrups;

  /// The sentence that says the unbraced length was a stand-in, or null when it
  /// was held.
  final String? unbracedNote;

  /// The torsion design for this section, when the beam carries torsion. Null
  /// for a beam with none, and then every number above is the shear-only one.
  final TorsionDesign? torsion;

  /// cl ٤-٢-١-٢-٤-د, printed p.4-8: the compression steel Eq [4-7] asks for at
  /// each face. Zero means the face was not past the singly reinforced limit,
  /// so the clause was not used there.
  final double asPrimePos, asPrimeNegLeft, asPrimeNegRight;

  /// What the doubly reinforced design did at each face, with its clause and
  /// page, and what the five conditions of printed p.4-9 said. Empty when no
  /// face needed compression steel.
  final String doublyNote;

  /// cl ٤-٢-١-٢-٤-د item 5, printed p.4-9: the compression steel at the
  /// sagging face has to be at least 10 per cent of the tension steel, on every
  /// beam. This is the floor in mm2, and [compressionSteelFloorNote] is the row
  /// that compares it with what the design provides.
  final double asPrimeFloorPosMm2;
  final String compressionSteelFloorNote;

  /// Whether every face the doubly reinforced clause was used on met its
  /// conditions (printed p.4-9). False means the steel above does not develop
  /// the moment the clause assumes, so the face is not a design: the clause's
  /// own strain condition is the ceiling, not a number invented here.
  final bool doublyOk;

  /// The ceiling on the steel a section can hold, 4 per cent of b x h, and
  /// what this design asks for across both faces. [steelFits] is whether the
  /// bars fit at all - a section past it is refused, not caveated.
  final double steelLimitMm2, steelProvidedMm2;

  /// Eq [4-8], printed p.4-9: the clause's own capacity for a T or L section,
  /// with the web's compression neglected. Zero for a rectangular section.
  final double muFlange48Knm;
  bool get flange48Ok => muFlange48Knm <= 0 || muFlange48Knm + 1e-9 >= muPos;
  bool get steelFits =>
      steelLimitMm2 <= 0 || steelProvidedMm2 <= steelLimitMm2 + 1e-9;

  /// cl 6-3-1-7, when the caller held the unbraced lateral length. Null means
  /// it was not held, and [lateralLine] then says so rather than passing.
  final LateralSlenderness? lateral;

  /// cl 4-2-4-1, when the caller held the support width. Null means it was not
  /// held, and [bearingLine] says so.
  final BearingAtSupport? bearing;

  /// A section fails in shear only over q_umax, Eq [4-27]: that is where no
  /// spacing exists to design. Concrete that cannot carry the shear alone is a
  /// beam with stirrups, which is the false failure the verification tab was
  /// printing, waiting here for the first caller to show it on a screen.
  bool get shearOk => q <= qUmax;
  bool get sectionOk => q <= qUmax;
  bool get flexureOk =>
      steelFits &&
      flange48Ok &&
      (muLimBottom + 1e-9 >= muPos || (asPrimePos > 0 && doublyOk)) &&
      (muLimTop + 1e-9 >= muNeg ||
          (asPrimeNegLeft > 0 && asPrimeNegRight > 0 && doublyOk));

  /// The flexure check in words, face by face, so a caller that has to say why
  /// a section failed does not have to rebuild the comparison itself.
  String get flexureLine {
    final sag = muLimBottom + 1e-9 >= muPos || (asPrimePos > 0 && doublyOk);
    final hog =
        muLimTop + 1e-9 >= muNeg ||
        (asPrimeNegLeft > 0 && asPrimeNegRight > 0 && doublyOk);
    if (sag && hog) {
      return 'PASS | M+ ${muPos.toStringAsFixed(1)} kN.m against Mu,lim '
          '${muLimBottom.toStringAsFixed(1)} at dB; M- ${muNeg.toStringAsFixed(1)} '
          'against ${muLimTop.toStringAsFixed(1)} at dT';
    }
    final parts = <String>[];
    if (!sag) {
      parts.add(
        'M+ ${muPos.toStringAsFixed(1)} kN.m against Mu,lim '
        '${muLimBottom.toStringAsFixed(1)} at dB',
      );
    }
    if (!hog) {
      parts.add(
        'M- ${muNeg.toStringAsFixed(1)} kN.m against Mu,lim '
        '${muLimTop.toStringAsFixed(1)} at dT',
      );
    }
    return 'FAIL | ${parts.join(', ')}';
  }

  bool get lateralOk => lateral?.ok ?? false;
  bool get bearingOk => bearing?.ok ?? false;

  /// What the lateral slenderness check says, in words, including when it was
  /// not evaluated and why.
  String get lateralLine {
    final l = lateral;
    if (l == null) {
      return 'not checked: the unbraced lateral length is not held '
          '(cl 6-3-1-7, p.6-38)';
    }
    final span = l.cantilever ? 'a cantilever' : 'a span';
    final head = l.ok ? 'PASS' : 'FAIL';
    final tail = l.ok
        ? 'laterally restrained within the clause limit'
        : 'over the clause limit, so the compression zone needs a lateral '
              'support the beam does not have';
    return '$head | unbraced ${l.unbracedMm.toStringAsFixed(0)} mm against '
        '${l.limitMm.toStringAsFixed(0)} mm = ${l.term} for $span '
        '(cl 6-3-1-7, p.6-38): $tail';
  }

  /// What the bearing check says, in words, including when it was not
  /// evaluated and why.
  String get bearingLine {
    final b = bearing;
    if (b == null) {
      return 'not checked: the support width is not held '
          '(cl 4-2-4-1, p.4-49)';
    }
    final head = b.ok ? 'PASS' : 'FAIL';
    final area = b.areaFactor > 1.0
        ? 'area factor ${b.areaFactor.toStringAsFixed(2)} from A2/A1'
        : 'no area increase taken: A2 is not held';
    final tail = b.ok
        ? 'the concrete under the support carries it'
        : 'the concrete under the support is over its bearing capacity';
    return '$head | ${b.reactionKN.toStringAsFixed(1)} kN against '
        '${b.capacityKN.toStringAsFixed(1)} kN = 0.67 x '
        '${b.loadedAreaMm2.toStringAsFixed(0)} mm2 x f_cu/gamma_c '
        '(cl 4-2-4-1, p.4-49), $area: $tail';
  }
}

/// The sentence a row carries when it holds torsion the engine could not
/// design. One copy, read by the engine, the screen and the report: a second
/// copy would be a second source for the same verdict.
String? torsionReviewLine({
  required double torsionKnm,
  TorsionDesign? torsion,
}) {
  if (torsionKnm <= 0 || torsion?.steel != null) return null;
  return 'REVIEW | torsion: the beam carries '
      '${torsionKnm.toStringAsFixed(1)} kNm and no torsion steel was '
      'designed. No stirrup spacing is designed for this section, and the '
      'shear links on this row are not a design (torsion, cl 4-2-3, p.4-43)';
}

String? _firstUnmet(List<FlangeCondition> c, {bool skipThinFlange = false}) {
  for (final x in c) {
    if (x.met == true) continue;
    // A flange under half the web is not a condition left unmet: the design
    // has already fallen back to the rectangle, and a rectangle is a design.
    if (skipThinFlange && x.clause.endsWith('(4)')) continue;
    return 'REVIEW | ${x.clause}: ${x.text}';
  }
  return null;
}

/// One of the conditions cl 6-3-1-9 puts on a T or L beam before the flange
/// may be counted on. [met] is true when the condition holds, false when it
/// does not, and null when the engine was not given what it needs to say -
/// which is not the same as holding.
class FlangeCondition {
  const FlangeCondition({
    required this.clause,
    required this.met,
    required this.text,
  });
  final String clause;
  final bool? met;
  final String text;
}

/// cl 6-8-2-2-2, printed p.6-84: in a seismic beam the first link sits 50 mm
/// from the face of the support, and the links in the critical region are no
/// further apart than the least of h/4, 8 × the smallest longitudinal bar, 24 ×
/// the link diameter and 200 mm; over the rest of the span, no more than the
/// lesser of h/2 and 200 mm.
///
/// A null here is a number the engine does not have - a dimension it was not
/// given, or a beam whose frame nobody stated. A zero would read as "no links
/// needed", which is the opposite of what the clause asks, and a guessed
/// dimension is a spacing nobody can check.
/// One line of the seismic stirrup table: what the clause asks, the number for
/// this beam, and the clause and page it is printed on. The source is a field,
/// not a comment, because a table without one turns into an opinion.
class SeismicStirrupRow {
  const SeismicStirrupRow({
    required this.requirement,
    required this.value,
    required this.source,
  });

  final String requirement;

  /// The number with its unit, or 'not applicable' with the reason.
  final String value;

  /// The clause and the printed page, e.g. 'cl 6-8-2-2-2 (د), p.6-84'.
  final String source;
}

class SeismicStirrupLimits {
  const SeismicStirrupLimits({
    required this.endMm,
    required this.midMm,
    required this.governing,
    required this.note,
    this.table = const [],
  });

  /// The first link's distance from the face of the support, mm. The clause
  /// prints it as a number, not as a limit: 50 mm.
  static const double firstFromFaceMm = 50;

  final double? endMm;
  final double? midMm;

  /// Which of the four terms set [endMm], by the clause's own names.
  final String? governing;

  /// One row per requirement the clause sets, each with the clause and page it
  /// is printed on. A requirement that does not apply to this grade carries
  /// 'not applicable' rather than a number, so a reader can see the difference
  /// between a rule that is met and a rule that does not exist here.
  final List<SeismicStirrupRow> table;

  /// Why the numbers are absent, or what they are. Never empty.
  final String note;

  bool get computed => endMm != null && midMm != null;
}

SeismicStirrupLimits seismicStirrupLimits({
  required bool? seismic,
  required DuctilityLevel? ductility,
  required double fyMpa,
  required double depthMm,
  required double smallestLongitudinalMm,
  required double stirrupMm,
}) {
  if (seismic == null) {
    return const SeismicStirrupLimits(
      endMm: null,
      midMm: null,
      governing: null,
      note:
          'cl 6-8-2-2-2: the beam is not stated as part of a seismic frame, so '
          'the critical-region spacing is not claimed. Stating it is what '
          'brings the check in.',
    );
  }
  if (!seismic) {
    return const SeismicStirrupLimits(
      endMm: null,
      midMm: null,
      governing: null,
      note:
          'cl 6-8-2-2-2: not a seismic beam, so the critical-region spacing '
          'does not apply. The ordinary shear spacing is the one on the row.',
    );
  }
  if (depthMm <= 0 || smallestLongitudinalMm <= 0 || stirrupMm <= 0) {
    final missing = <String>[
      if (depthMm <= 0) 'h',
      if (smallestLongitudinalMm <= 0) 'smallest longitudinal diameter',
      if (stirrupMm <= 0) 'link diameter',
    ].join(', ');
    return SeismicStirrupLimits(
      endMm: null,
      midMm: null,
      governing: null,
      note:
          'cl 6-8-2-2-2: needs $missing, which the section did not hold. No '
          'spacing is printed rather than a spacing with a guessed term in it.',
    );
  }
  if (ductility == null) {
    return const SeismicStirrupLimits(
      endMm: null,
      midMm: null,
      governing: null,
      note:
          'the beam is stated as seismic, but the frame ductility grade is not '
          'stated: cl 6-8-2-2-2 (limited) caps the critical region at 200 mm '
          'and cl 6-8-2-3-1 (adequate) at 150 mm, and the engine will not pick '
          'one of two clauses for the reader.',
    );
  }
  if (ductility == DuctilityLevel.belowLimited) {
    return const SeismicStirrupLimits(
      endMm: null,
      midMm: null,
      governing: null,
      note:
          'the frame is detailed below limited ductility, so neither beam '
          'clause applies: cl 6-8-2-2-2 is written for limited ductility '
          'frames and cl 6-8-2-3-1 for adequate ones. The ordinary shear '
          'spacing is the one on the row.',
    );
  }

  // The two grades differ in four places, and only one of them is a cap:
  //
  //   limited, cl 6-8-2-2-2 (د), p.6-84: h/4, 8 d_b, 24 d_s, 200 mm
  //   adequate, cl 6-8-2-3-1 (ه), p.6-86: h/4, 8 d_b at f_y 420 or 6 d_b at
  //                                         f_y 500, 24 d_s, 150 mm
  //
  // The f_y split is the one that runs the other way: at f_y 500 the adequate
  // clause allows 6 d_b where the limited clause keeps 8 d_b, so adequate is
  // the wider rule there while it is the tighter one on the cap. A table that
  // says 'adequate is always stricter' is wrong at 500.
  final adequate = ductility == DuctilityLevel.adequate;
  final quarter = depthMm / 4;
  final barTerm = adequate && fyMpa >= 500
      ? 6 * smallestLongitudinalMm
      : 8 * smallestLongitudinalMm;
  final barTermName = adequate && fyMpa >= 500 ? '6 d_b' : '8 d_b';
  final twentyFourLinks = 24 * stirrupMm;
  final cap = adequate ? 150.0 : 200.0;
  final terms = <String, double>{
    'h/4': quarter,
    barTermName: barTerm,
    '24 d_s': twentyFourLinks,
    '${cap.toStringAsFixed(0)} mm': cap,
  };
  var governing = 'h/4';
  var end = quarter;
  for (final e in terms.entries) {
    if (e.value < end) {
      end = e.value;
      governing = e.key;
    }
  }
  final mid = depthMm / 2 < 200.0 ? depthMm / 2 : 200.0;
  final clause = adequate ? '6-8-2-3-1' : '6-8-2-2-2';
  final page = adequate ? '6-86' : '6-84';
  return SeismicStirrupLimits(
    endMm: end,
    midMm: mid,
    governing: governing,
    note:
        'cl $clause, p.$page: first link 50 mm from the face of the support; '
        'critical region <= ${end.toStringAsFixed(0)} mm (set by $governing, '
        'the least of h/4, $barTermName, 24 d_s and ${cap.toStringAsFixed(0)}); '
        'rest of the span <= ${mid.toStringAsFixed(0)} mm (the lesser of h/2 '
        'and 200).',
    table: [
      SeismicStirrupRow(
        requirement: 'first link from the face of the support',
        value: '${SeismicStirrupLimits.firstFromFaceMm.toStringAsFixed(0)} mm',
        source: 'cl $clause ${adequate ? '(ه)' : '(د)'}, p.$page',
      ),
      SeismicStirrupRow(
        requirement: 'critical-region link spacing, the least of',
        value:
            'h/4 = ${quarter.toStringAsFixed(0)}, $barTermName = '
            '${barTerm.toStringAsFixed(0)}, 24 d_s = '
            '${twentyFourLinks.toStringAsFixed(0)}, cap '
            '${cap.toStringAsFixed(0)} -> ${end.toStringAsFixed(0)} mm',
        source: 'cl $clause ${adequate ? '(ه)' : '(د)'}, p.$page',
      ),
      SeismicStirrupRow(
        requirement: 'link spacing over the rest of the span',
        value: 'the lesser of h/2 and 200 -> ${mid.toStringAsFixed(0)} mm',
        source: 'cl $clause ${adequate ? '(و)' : '(ه)'}, p.$page',
      ),
      SeismicStirrupRow(
        requirement: 'concrete shear resistance in the critical region',
        value: adequate
            ? 'neglected: the shear is carried by the links alone'
            : 'counted, as the ordinary shear check does',
        source: adequate
            ? 'cl 6-8-2-3-1 (د), p.6-86'
            : 'cl 6-8-2-2-2 has no such item; the shear check stands',
      ),
      SeismicStirrupRow(
        requirement: 'beam width and depth',
        value: adequate
            ? 'b >= 300 mm, h >= 250 mm'
            : 'not applicable: the clause sets no minimum section',
        source: adequate ? 'cl 6-8-2-3-1 (أ), p.6-86' : 'cl 6-8-2-2-2, p.6-84',
      ),
      SeismicStirrupRow(
        requirement: 'laps',
        value: adequate
            ? 'all laps on a tension basis; links in the lap at the lesser of '
                  'h/4 and 100 mm; no lap inside the beam-column connection or '
                  'the critical regions'
            : 'not applicable: the clause sets no lap rule',
        source: adequate ? 'cl 6-8-2-3-1 (ج), p.6-86' : 'cl 6-8-2-2-2, p.6-84',
      ),
      // The line below is the one that keeps getting reapplied to beams. It is
      // a column rule: cl 6-8-2-2-3 (أ), p.6-84 takes s0 from half the smallest
      // section dimension, and no beam clause does. It is printed here, as a
      // row that says it does not apply, so that the next reader sees the
      // difference instead of re-deriving the confusion.
      SeismicStirrupRow(
        requirement: 'half the smallest section dimension',
        value:
            'not applicable: this is a column rule, cl 6-8-2-2-3(a), '
            'p.6-84; it does not apply to beams',
        source: 'cl 6-8-2-2-3 (أ), p.6-84',
      ),
    ],
  );
}

/// cl 4-2-1-2-4-ج, ص.4-10: the percentage floor on the actual concrete
/// section. The clause gives it per steel: 0.25 percent for mild steel, and for
/// deformed steel 0.15 percent at f_cu <= 30 N/mm2, 0.18 percent at f_cu >= 40,
/// and a straight line between the two.
///
/// mildSteel null is the caller not having said which steel this beam is. The
/// clause has no third percentage for an unknown steel, so the mild figure is
/// taken: it is the larger of the two, and the note says it is a stand-in
/// rather than an answer (a beam designed as mild is heavier, never lighter).
double beamMinSteelPercent(double fcu, {bool? mildSteel}) {
  if (mildSteel == null || mildSteel) return 0.25;
  if (fcu <= 30) return 0.15;
  if (fcu >= 40) return 0.18;
  return 0.15 + (fcu - 30) / 10 * (0.18 - 0.15);
}

/// The actual concrete area A_c the percentage floor is taken on. It is the
/// rectangle b x h plus the slab overhang when the flange is held and wider
/// than the web. This is the correction: the engine took b·d, which is the
/// area the steel acts on, not the area the concrete has.
double beamConcreteAreaMm2({
  required double widthMm,
  required double depthMm,
  double flangeWidthMm = 0,
  double flangeThicknessMm = 0,
}) {
  final web = widthMm * depthMm;
  if (flangeWidthMm <= widthMm || flangeThicknessMm <= 0) return web;
  return web + (flangeWidthMm - widthMm) * flangeThicknessMm;
}

/// The minimum steel of cl 4-2-1-2-4-ج, all three parts of it, kept separate
/// so that a test can say which part it is checking:
///
///  1. mu_min = max(0.225 sqrt(f_cu) / f_y, 1.1 / f_y), on b·d. The root is
///     over f_cu alone, not over the ratio.
///  2. where the computed ratio mu = As/(b·d) is below mu_min, the ratio taken
///     is mu + 0.30 percent, and that result does not exceed mu_min itself.
///  3. the percentage floor of [beamMinSteelPercent], on A_c, not on b·d.
///
/// Part 2 is a cap, and it is written as the print writes it. At every f_cu and
/// f_y the app designs for, 0.30 percent is larger than mu_min (mu_min is 0.281
/// percent at f_cu 25 / f_y 400 and 0.225 percent at f_cu 25 / f_y 500), so the
/// cap binds and the ratio floor is mu_min·b·d. The test says so in the open
/// instead of leaving a term nobody can see working.
class BeamMinSteel {
  const BeamMinSteel({
    required this.mm2,
    required this.ratioFloorMm2,
    required this.percentFloorMm2,
    required this.muMin,
    required this.mu,
    required this.percent,
    required this.acMm2,
    required this.governing,
    required this.note,
  });

  final double mm2, ratioFloorMm2, percentFloorMm2, muMin, mu, percent, acMm2;
  final String governing;
  final String note;
}

BeamMinSteel beamAsMinMm2({
  required double widthMm,
  required double effectiveDepthMm,
  required double depthMm,
  required double fcu,
  required double fy,
  required double asFlexMm2,
  double flangeWidthMm = 0,
  double flangeThicknessMm = 0,
  bool? mildSteel,
}) {
  final bd = widthMm * effectiveDepthMm;
  final muMin = maxOf2(0.225 * sqrtOf(fcu) / fy, 1.1 / fy);
  final mu = bd <= 0 ? 0.0 : asFlexMm2 / bd;
  // Part 2, as the print writes it: where the computed ratio is below mu_min
  // the ratio taken is the computed increased by 30 per cent OF ITSELF, and the
  // result does not pass mu_min. It is relative, not an addition of 0.30
  // percentage points: 0.30 points is above mu_min at every f_cu and f_y the
  // app designs for, so the cap would bind on every beam and the floor would be
  // mu_min b d everywhere - more steel than the clause asks on every lightly
  // reinforced beam, in a number that looks like a minimum. Above mu_min the clause's floor is mu_min·b·d and the
  // flexure is already larger, so this floor stays the clause's number and is
  // not restated as the flexural steel.
  final ratio = mu < muMin ? minOf2(1.30 * mu, muMin) : muMin;
  final ratioFloorMm2 = ratio * bd;
  final acMm2 = beamConcreteAreaMm2(
    widthMm: widthMm,
    depthMm: depthMm,
    flangeWidthMm: flangeWidthMm,
    flangeThicknessMm: flangeThicknessMm,
  );
  final percent = beamMinSteelPercent(fcu, mildSteel: mildSteel);
  final percentFloorMm2 = percent / 100 * acMm2;
  final ratioGoverns = ratioFloorMm2 >= percentFloorMm2;
  final mm2 = ratioGoverns ? ratioFloorMm2 : percentFloorMm2;
  final steelWord = mildSteel == null
      ? 'steel not said, so the mild 0.25 percent stands in for it'
      : mildSteel
      ? 'mild steel, 0.25 percent'
      : 'deformed steel, $percent percent at f_cu $fcu';
  return BeamMinSteel(
    mm2: mm2,
    ratioFloorMm2: ratioFloorMm2,
    percentFloorMm2: percentFloorMm2,
    muMin: muMin,
    mu: mu,
    percent: percent,
    acMm2: acMm2,
    governing: ratioGoverns ? 'mu_min b d' : 'percentage of A_c',
    note:
        'cl ٤-٢-١-٢-٤-ج: ${mm2.toStringAsFixed(0)} mm2, set by '
        '${ratioGoverns ? "mu_min b·d" : "the percentage floor"}: '
        'mu_min ${(muMin * 100).toStringAsFixed(3)} percent of b·d '
        '(${ratioFloorMm2.toStringAsFixed(0)} mm2) against $steelWord of A_c '
        '${acMm2.toStringAsFixed(0)} mm2 (${percentFloorMm2.toStringAsFixed(0)} mm2)',
  );
}

// ---- cl ٤-٢-١-٢-٤-د, printed p.4-8: the rectangular section with steel in
// tension and in compression --------------------------------------------------
//
// Read on the page, 26 Dec, from the scan at 1200 dpi (the scan has no text
// layer): the heading «٤-٢-١-٢-٤-د القطاعات المستطيلة المعرضة لعزوم انحناء ذات
// تسليح في الشد وفي الضغط», the opening «يمكن زيادة مقاومة القطاعات على الحدود
// القصوى المذكورة في البند السابق (٤-٢-١-٢-٤-ج) وذلك باستخدام حديد في ناحية
// الضغط ... مع وضع قيمة مناظرة له تماما في ناحية الشد», and then
//
//   Mu = Rmax (f_cu/γ_c) b d² + (f_y/γ_s) A's (d − d')  ≥ Mu(applied)  [4-6]
//   A_s (f_y/γ_s) = 0.67 a_max b f_cu/γ_c + A's f_y/γ_s                 [4-7]
//
// where Mu(applied) is «أقصى العزم المؤثر على القطاع والمحسوب وفقا لحالات
// التحميل القصوى المعطاة في الباب الثالث». The five conditions of printed
// p.4-9 are applied as the page states them, and each one says on the result
// what it did (see [DoublyReinforcedResult]).
//
// Two of those conditions pull against each other as printed: item 4 prefers
// A's not above 4 per cent of As, item 5 requires A's at least 10 per cent of
// As. Both are carried and both are named, because choosing between them is not
// this engine's to do: the floor governs the steel, the preference is reported
// and says why it cannot hold alongside the floor.

/// Whether a beam past the singly reinforced limit is designed with compression
/// steel (cl ٤-٢-١-٢-٤-د) or refused. It was a constant false while the
/// clause's method was not implemented. The method is now in
/// [designDoublyReinforced], so it is true. The switch stays because the
/// refusal is still the honest answer where the clause's equations do not
/// reach: they are written for a rectangle, and a flanged section past its
/// limit keeps the refusal.
const bool kDoublyReinforcedSection = true;

/// One row of the printed flexure limit tables: the steel grade, the limit
/// c/d, and the resistance coefficient Rmax.
class FlexureLimitRow {
  const FlexureLimitRow(this.fy, this.cmaxOverD, this.rmax);

  /// Steel grade, N/mm2.
  final double fy;

  /// The limit on c/d printed in the table for this grade.
  final double cmaxOverD;

  /// Rmax as Eq [4-6] uses it: the first term of the equation is
  /// Rmax (f_cu/γ_c) b d². The same statement on the f_cd basis is
  /// kKlim f_cd b d², with kKlim = Rmax / 0.67, because f_cd = 0.67 f_cu/γ_c.
  final double rmax;

  /// a_max/d at the limit: the 0.8 block over the limit c/d.
  double get blockOverD => 0.8 * cmaxOverD;
}

/// Table 4-1, printed p.4-6: «الحد الأقصى للعزم ... ونسبة صلب التسليح القصوى
/// ومساحة العمق», the limit with no redistribution. c/d and Rmax are the
/// table's own columns, read off the page; the third column (a coefficient of
/// f_cu) is not carried because nothing in this engine uses it.
///
/// The design uses kKlimFor, which is this same c/d through k_a = 0.8: at f_y
/// 420 it gives 0.14556 against the print's rounded 0.146, and the difference
/// is the print's rounding, not a second limit.
const List<FlexureLimitRow> kTable41 = [
  FlexureLimitRow(240, 0.50, 0.214),
  FlexureLimitRow(350, 0.45, 0.196),
  FlexureLimitRow(400, 0.42, 0.189),
  FlexureLimitRow(420, 0.41, 0.186),
  FlexureLimitRow(500, 0.39, 0.176),
  FlexureLimitRow(600, 0.36, 0.165),
  FlexureLimitRow(700, 0.33, 0.155),
];

/// Table 4-2, printed p.4-7: the limit with redistribution, k_a = 0.8. This is
/// the state the app designs in, and the state kKlimFor defaults to.
///
/// The same seven rows are printed again as table (4-4) and are already in this
/// repo at [kTable44] (lib/ribbed_solid_part.dart), so they are projected from
/// there rather than written out a second time: two copies of one limit drift.
///
/// `c/d` and `Rmax` are two different quantities and neither may stand in for
/// the other. Eq [4-4] on printed p.4-4 is `Mu,max = Rmax (f_cu/γ_c) b d²`, so
/// the number that goes into the moment equation is Rmax (0.146 at f_y 420),
/// never the c/d ratio (0.31). The coefficient this engine uses on the f_cd
/// basis is kKlim = 0.8(c/d)(1 − 0.4(c/d)) = 0.217248 at 420, which is
/// Rmax/0.67 = 0.146/0.67 = 0.2179 to the print's rounding, and the three
/// routes (c/d, Rmax, and the μmax column of table 4-2) agree on 0.217.
final List<FlexureLimitRow> kTable42 = [
  for (final row in kTable44)
    FlexureLimitRow(row.grade, row.cMaxOverD, row.rMax),
];

/// The table row for a grade, interpolated between the printed grades the way
/// the table is read between its own rows.
FlexureLimitRow rMaxRowFor(double fy, {bool redistribution = true}) {
  final table = redistribution ? kTable42 : kTable41;
  final f = fy.clamp(table.first.fy, table.last.fy);
  for (var i = 0; i < table.length - 1; i++) {
    if (f <= table[i + 1].fy) {
      final t = (f - table[i].fy) / (table[i + 1].fy - table[i].fy);
      return FlexureLimitRow(
        f,
        table[i].cmaxOverD + t * (table[i + 1].cmaxOverD - table[i].cmaxOverD),
        table[i].rmax + t * (table[i + 1].rmax - table[i].rmax),
      );
    }
  }
  return table.last;
}

/// a_max, the block depth at the singly reinforced limit, from the table's own
/// c/d: a_max = 0.8 (c/d)_lim d.
///
/// It is the same number as d (1 − √(1 − 2 kKlim)): kKlim is (a/d)(1 − a/2d)
/// by construction, so 1 − 2 kKlim is (1 − 0.8 c/d)² and the root gives back
/// 0.8 c/d. The engine used to read kKlim itself as a depth, which is 0.217 at
/// f_y 420 against a_max/d of 0.248: the block was capped 12 per cent early and
/// the row printed a Mu,lim that the steel below it did not belong to.
double blockDepthAtLimitMm(double d, double fy, {bool redistribution = true}) =>
    0.8 * rMaxRowFor(fy, redistribution: redistribution).cmaxOverD * d;

/// Whether a moment takes the concrete block past a_max at this face, on the
/// section's own width and depth.
bool pastSinglyLimitMm({
  required double muKnm,
  required double d,
  required double b,
  required double fcu,
  required double fy,
}) {
  if (muKnm <= 0 || d <= 0 || b <= 0) return false;
  final fcd = 0.67 * fcu / 1.5;
  final disc = d * d - 2 * muKnm * 1e6 / (fcd * b);
  if (disc <= 0) return true;
  return d - sqrtOf(disc) > blockDepthAtLimitMm(d, fy) + 1e-9;
}

/// The doubly reinforced design of cl ٤-٢-١-٢-٤-د: the steel Eq [4-7] asks for
/// on both faces, and what the five conditions of p.4-9 say about it.
class DoublyReinforcedResult {
  const DoublyReinforcedResult({
    required this.muKnm,
    required this.doublyReinforced,
    required this.muMax,
    required this.aMax,
    required this.xMax,
    required this.dPrime,
    required this.asConcrete,
    required this.asPrime,
    required this.as,
    required this.fsPrime,
    required this.leverArm,
    required this.asPrimeOverAs,
    required this.asPrimeFloor,
    required this.asPrimeFloorMet,
    required this.strainCheckRequired,
    required this.strainOk,
    required this.asPrimeAbovePreferred,
    required this.asPrimeBelowFloor,
    required this.ok,
    required this.notes,
  });

  /// The moment designed for, kN.m.
  final double muKnm;

  /// Whether the moment was past the singly reinforced limit, so the clause's
  /// compression steel is what carries the excess. False is the singly
  /// reinforced answer, returned unchanged.
  final bool doublyReinforced;

  /// Eq [4-6] first term: Rmax (f_cu/γ_c) b d², kN.m.
  final double muMax;

  /// a_max, the block depth at the limit, mm. Eq [4-7] uses it as 0.67 a_max b.
  final double aMax;

  /// x_max = a_max / 0.8, the neutral axis depth the strain check is taken at.
  final double xMax;

  /// d', the depth of the compression steel from the compression face, mm.
  final double dPrime;

  /// The concrete's share of the tension steel, Eq [4-7] first term, mm2.
  final double asConcrete;

  /// A's, the compression steel, mm2. This is Eq [4-6]'s second term solved,
  /// raised to item 5's floor when the equation asks for less.
  final double asPrime;

  /// As, the total tension steel, Eq [4-7], mm2.
  final double as;

  /// f_s' = ε_s' E_s at x_max, N/mm2, not capped at f_y/γ_s: the check is
  /// whether the strain delivers f_y/γ_s, so the number reported is what the
  /// strain delivers.
  final double fsPrime;

  /// d − a_max/2, the lever arm of the concrete's share, mm.
  final double leverArm;

  /// A's / As, as a fraction.
  final double asPrimeOverAs;

  /// Item 5's floor: 10 per cent of As, mm2.
  final double asPrimeFloor;

  /// Whether the compression steel the equation asks for reaches item 5's
  /// floor. False means the floor governs what is drawn, not the strength.
  final bool asPrimeFloorMet;

  /// Whether item 1's strain check has to be made: it is waived under the
  /// d'/d the item prints for the grade, and required otherwise.
  final bool strainCheckRequired;

  /// Whether f_s' reaches f_y/γ_s.
  final bool strainOk;

  /// Item 4: A's above 4 per cent of As. A preference, not a limit.
  final bool asPrimeAbovePreferred;

  /// Item 5: the equation asked for less than 10 per cent of As, so the floor
  /// set the compression steel.
  final bool asPrimeBelowFloor;

  /// The clause's conditions hold, so the steel above develops the moment.
  final bool ok;

  /// What each condition did, one line each, with its clause and page.
  final List<String> notes;

  String get note => notes.join(' | ');
}

/// The doubly reinforced section of cl ٤-٢-١-٢-٤-د, printed p.4-8, for a
/// rectangular section. d is the effective depth to the tension steel and d'
/// the depth of the compression steel from the compression face, so the caller
/// passes the face it is designing: d = dB with d' from the top for a sagging
/// moment, d = dT with d' from the bottom for a hogging one.
DoublyReinforcedResult designDoublyReinforced({
  required double width,
  required double d,
  required double dPrime,
  required double fcu,
  required double fy,
  required double muKnm,
  double gammaC = 1.5,
  double gammaS = 1.15,
  bool redistribution = true,
  double compressionBarDiameter = 0,
  double stirrupSpacing = 0,
}) {
  final fcd = 0.67 * fcu / gammaC;
  final fyd = fy / gammaS;
  final row = rMaxRowFor(fy, redistribution: redistribution);
  final k = kKlimFor(fy, redistribution: redistribution);
  final aMax = blockDepthAtLimitMm(d, fy, redistribution: redistribution);
  final xMax = aMax / 0.8;
  final muMax = k * fcd * width * d * d / 1e6;
  final notes = <String>[];

  // Item 1's waivers, as printed on p.4-9: d'/d under 0.20 for mild steel,
  // 0.15 at 350, 0.10 at 400 and 420. Above 420 the item prints no waiver, and
  // then the strain is always checked.
  final double? waiver = fy <= kFyMildMpa
      ? 0.20
      : fy <= kFyStep350Mpa
      ? 0.15
      : fy <= kFyStep420Mpa
      ? 0.10
      : null;
  final double dPrimeOverD = d <= 0 ? 0 : dPrime / d;
  final bool strainCheckRequired =
      waiver == null || dPrimeOverD >= waiver - 1e-12;
  final double strain = xMax <= 0 ? 0 : 0.003 * (xMax - dPrime) / xMax;
  final double fsPrime = strain * 200000;

  // Under the limit the section is the singly reinforced one and this clause
  // does not apply: the block is solved for the moment asked for, and A's is
  // zero. Returning the block at a_max here would have sized every light beam
  // for the limit moment.
  if (muKnm <= muMax + 1e-9) {
    final disc = d * d - 2 * muKnm * 1e6 / (fcd * width);
    final a = disc <= 0 ? aMax : d - sqrtOf(disc);
    final asSingly = fcd * width * a / fyd;
    return DoublyReinforcedResult(
      muKnm: muKnm,
      doublyReinforced: false,
      muMax: muMax,
      aMax: a,
      xMax: a / 0.8,
      dPrime: dPrime,
      asConcrete: asSingly,
      asPrime: 0,
      as: asSingly,
      fsPrime: 0,
      leverArm: d - a / 2,
      asPrimeOverAs: 0,
      asPrimeFloor: 0,
      asPrimeFloorMet: true,
      strainCheckRequired: false,
      strainOk: true,
      asPrimeAbovePreferred: false,
      asPrimeBelowFloor: false,
      ok: true,
      notes: [
        'p.4-8: the moment ${muKnm.toStringAsFixed(2)} kN.m is under the singly '
            'reinforced limit ${muMax.toStringAsFixed(2)} kN.m, so the section '
            'is the singly reinforced one (Eq [4-2]) and cl ٤-٢-١-٢-٤-د is not '
            'used',
      ],
    );
  }

  // Eq [4-6] solved for A's, then Eq [4-7] for As.
  final double denom = d - dPrime;
  final double asPrimeEq = denom <= 0
      ? double.infinity
      : (muKnm - muMax) * 1e6 / (fyd * denom);
  final double asConcrete = fcd * width * aMax / fyd;
  double asPrime = asPrimeEq < 0 ? 0 : asPrimeEq;
  double as = asConcrete + asPrime;

  // Item 5, p.4-9, «في جميع الأحوال»: the compression steel provided is at
  // least 10 per cent of the tension steel. It is a detailing floor on what is
  // drawn, not a term in the strength equation: Eq [4-6] decides the strength,
  // and this says what has to be there whatever the strength asked for. The
  // two numbers are reported side by side rather than one overwriting the
  // other, because a floor folded into the equation stops being visible and
  // stops being a separate requirement.
  const double floorFraction = 0.10;
  final double asPrimeFloor = floorFraction * as;
  final bool belowFloor = asPrime < asPrimeFloor - 1e-9;

  // Item 4, p.4-9: the print prefers A's not above 4 per cent of As.
  const double preferredFraction = 0.04;
  final double asPrimeOverAs = as <= 0 ? 0 : asPrime / as;
  final bool abovePreferred = asPrimeOverAs > preferredFraction + 1e-9;

  final bool strainOk = fsPrime >= fyd - 1e-9;
  final bool ok = (!strainCheckRequired || strainOk) && denom > 0;
  final double leverArm = d - aMax / 2;

  notes.add(
    'p.4-8 [4-6], doubly reinforced (cl ٤-٢-١-٢-٤-د): Mu,max = Rmax (f_cu/γ_c) b d² = ${muMax.toStringAsFixed(2)} '
    'kN.m, carried on a_max ${aMax.toStringAsFixed(1)} mm (c/d '
    '${row.cmaxOverD.toStringAsFixed(2)}, kKlim ${k.toStringAsFixed(6)}'
    '${redistribution ? ', Table 4-2 p.4-7 with redistribution' : ', Table 4-1 p.4-6'})',
  );
  notes.add(
    'p.4-8 [4-7]: As = ${asConcrete.toStringAsFixed(1)} mm2 in the concrete '
    '(0.67 a_max b f_cu/γ_c) + A\'s ${asPrime.toStringAsFixed(1)} mm2 = '
    '${as.toStringAsFixed(1)} mm2; lever arm d − a_max/2 = '
    '${leverArm.toStringAsFixed(1)} mm',
  );
  notes.add(
    strainCheckRequired
        ? '${strainOk ? '' : 'FAIL | '}p.4-9 item 1: d\'/d '
              '${dPrimeOverD.toStringAsFixed(3)} is not under the '
              '${waiver?.toStringAsFixed(2) ?? 'printed'} waiver for f_y '
              '${fy.toStringAsFixed(0)}, so the strain is checked at x_max '
              '${xMax.toStringAsFixed(1)} mm: strain '
              '${strain.toStringAsFixed(5)}, f_s\' '
              '${fsPrime.toStringAsFixed(1)} N/mm2 against f_y/γ_s '
              '${fyd.toStringAsFixed(1)}, which '
              '${strainOk ? 'holds' : 'fails: the compression steel does not reach f_y/γ_s at the limit, so the moment Eq [4-6] assumes is not developed'}'
        : 'p.4-9 item 1 waived: d\'/d ${dPrimeOverD.toStringAsFixed(3)} is '
              'under ${waiver.toStringAsFixed(2)} for f_y '
              '${fy.toStringAsFixed(0)}, so the compression steel is taken to '
              'yield',
  );
  if (compressionBarDiameter > 0) {
    final sItem2 = 15 * compressionBarDiameter;
    notes.add(
      stirrupSpacing > 0
          ? '${stirrupSpacing <= sItem2 + 1e-9 ? '' : 'FAIL | '}p.4-9 item 2: '
                '15 d_b of the compression bar = ${sItem2.toStringAsFixed(0)} mm '
                'against the spacing ${stirrupSpacing.toStringAsFixed(0)} mm'
          : 'p.4-9 item 2: 15 d_b of the compression bar = '
                '${sItem2.toStringAsFixed(0)} mm; the spacing was not given, so '
                'it is not compared',
    );
  } else {
    notes.add(
      'p.4-9 item 2: the compression bar diameter was not given, so the 15 d_b '
      'limit is not computed',
    );
  }
  notes.add(
    'p.4-9 item 3: the forming and buckling of the compression bars is a '
    'detail this engine does not evaluate, and a check that did not run is not '
    'a pass',
  );
  if (abovePreferred) {
    notes.add(
      'p.4-9 item 4 (preference, «يُفضل», not a limit): the compression steel '
      'added to resist the moment is ${asPrime.toStringAsFixed(1)} mm2, '
      '${(asPrimeOverAs * 100).toStringAsFixed(1)} per cent of As, above the 4 '
      'per cent the page prefers. What the item prefers is a section that does '
      'not lean on compression steel for strength: enlarge the section rather '
      'than add more top steel. The design stands as computed',
    );
  }
  notes.add(
    belowFloor
        ? 'p.4-9 item 5: the compression steel provided is at least 10 per cent '
              'of the tension steel = ${asPrimeFloor.toStringAsFixed(1)} mm2, '
              'and Eq [4-6] asks for ${asPrime.toStringAsFixed(1)} mm2 '
              '(${(asPrimeOverAs * 100).toStringAsFixed(1)} per cent), so the '
              'floor governs what is drawn and the strength is unchanged'
        : 'p.4-9 item 5: the compression steel provided is at least 10 per cent '
              'of the tension steel = ${asPrimeFloor.toStringAsFixed(1)} mm2; '
              'Eq [4-6] asks for ${asPrime.toStringAsFixed(1)} mm2 and governs',
  );

  return DoublyReinforcedResult(
    muKnm: muKnm,
    doublyReinforced: asPrime > 0,
    muMax: muMax,
    aMax: aMax,
    xMax: xMax,
    dPrime: dPrime,
    asConcrete: asConcrete,
    asPrime: asPrime,
    as: as,
    fsPrime: fsPrime,
    leverArm: leverArm,
    asPrimeOverAs: asPrimeOverAs,
    asPrimeFloor: asPrimeFloor,
    asPrimeFloorMet: !belowFloor,
    strainCheckRequired: strainCheckRequired,
    strainOk: strainOk,
    asPrimeAbovePreferred: abovePreferred,
    asPrimeBelowFloor: belowFloor,
    ok: ok,
    notes: notes,
  );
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

  /// The effective flange width cl 6-3-1-8/6-3-1-9 allows for this line, from
  /// lib/flange_width.dart. Zero means the limit was not computed, and then a
  /// width entered by hand is not used: a flange the engine cannot bound is
  /// not a flange it will design on.
  double flangeLimitMm = 0,

  /// The frame's ductility grade, from the seismic project. Null means it was
  /// not stated, and then a beam stated as seismic gets no critical-region
  /// spacing rather than the limited grade's: cl 6-8-2-2-2 and cl 6-8-2-3-1
  /// ask for different numbers, and the engine does not choose between two
  /// clauses on the reader's behalf.
  DuctilityLevel? ductility,

  /// The flange (slab) thickness over this beam, mm. 0 means it was not held,
  /// and then the conditions of cl 6-3-1-9 that need it are not claimed.
  double flangeThicknessMm = 0,
  double torsionKnm = 0,
  TorsionType? torsionType,
  double torsionStirrupBar = 0,
  double torsionLongBarMm = 16,
  double hollowWallMm = 0,
  double stirrupLegs = 2,
  double stirrupBar = 8,
  double fys = 240,
  double clearSpanM = 0,
  // cl 6-3-1-7: the lateral distance between the points that restrain the
  // compression zone. 0 means the caller did not hold it, and the verdict says
  // so instead of passing. The slab a beam carries is NOT credited here: the
  // caller passes what it can defend.
  double unbracedLengthMm = 0,

  /// True when the caller could not hold the unbraced length and passed the
  /// longest span instead. The check still runs - a longer length is the safe
  /// direction - but the row says it is a stand-in, because a beam braced at
  /// mid-span is designed heavier than it needs to be and the reader is
  /// entitled to know why.
  bool unbracedAssumed = false,
  bool cantilever = false,
  // cl 4-2-4-1: the length of the support the beam bears on, and the force it
  // delivers. 0 for either means not held. resistingAreaMm2 is A2 below the
  // loaded area A1; 0 leaves the area factor at 1.00.
  double supportWidthMm = 0,
  double bearingReactionKN = 0,
  double resistingAreaMm2 = 0,

  /// cl 6-8-2-2-2: whether this beam is part of a seismic frame. Null is the
  /// caller not having said, and then the critical-region spacing is not
  /// claimed - the clause's limits are not applied to a beam nobody said was
  /// seismic, and not hidden from one that is.
  bool? seismicBeam,

  /// cl 4-2-1-2-4-ج: which steel the beam is, because the percentage floor is
  /// 0.25 percent for mild and 0.15 / 0.18 percent for deformed. Null is the
  /// caller not having said, and then the mild figure stands in and the note
  /// says so.
  bool? mildSteel,

  /// The effective depths the laid-out bars give, when the caller has laid
  /// them out. Null keeps the assumption below, which is what a caller with no
  /// layout has to work with.
  double? dBottomOverride,
  double? dTopOverride,
}) {
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  // Read off the bars when the caller laid them out. The assumption it falls
  // back to is one row at the bottom and two at the top, and neither is what
  // the drawing shows: see beamLayerDepthMm in bar_schedule.dart.
  final dB = dBottomOverride ?? depth - cover - stirrup - bottomBar / 2;
  final dT =
      dTopOverride ??
      depth -
          cover -
          stirrup -
          (topBar > stirrup ? topBar : stirrup) -
          (25 > topBar ? 25 : topBar) / 2;
  // cl 6-3-1-9 (4), printed p.6-39: a flange thinner than half the web does not
  // make the beam a T beam, and a thickness of zero is a flange nobody stated.
  // With a limit the smaller of the two governs; without one the entered width
  // is used as before.
  //
  // It is decided once, here, because two readers use it: the flexure and the
  // minimum steel. The minimum steel's concrete area is the section's, so it
  // has to be the width the design actually uses - read off the entered width
  // it was a flange the design had already refused, and the row printed a
  // minimum steel for a section that was not the one designed.
  final bool flangeThin =
      flangeThicknessMm <= 0 || flangeThicknessMm < width / 2;
  final bool flanged = flangeWidth > 0 && !flangeThin;
  // cl ٤-٢-١-٢-٤-هـ, printed p.4-9: «وتؤخذ قيمة العرض الفعال للشفة B من الباب
  // السادس في هذا الكود طبقاً للبند (٦-٣-١-٨)». The clause names the width's
  // source, so the design uses that width and not the sheet's AQ8 rule; the
  // sheet's number is reported beside it rather than designed on.
  final double bf = !flanged
      ? width
      : flangeLimitMm > 0
      ? flangeLimitMm
      : flangeWidth;

  // cl 4-2-1-2-4-ج, all three parts of it. asMinFor is the floor for a given
  // flexural requirement, because part 2 of the clause is stated against the
  // computed ratio: the floor is not a constant of the section.
  BeamMinSteel asMinFor(double asFlexMm2) => beamAsMinMm2(
    widthMm: width,
    effectiveDepthMm: dB,
    depthMm: depth,
    fcu: fcu,
    fy: fy,
    asFlexMm2: asFlexMm2,
    flangeWidthMm: bf,
    flangeThicknessMm: flangeThicknessMm,
    mildSteel: mildSteel,
  );
  final q = qSupport * 1000 / (width * dB);
  final sqFc = sqrtOf(fcu / 1.5);
  // Eq 4-29, p.4-19 and Eq 4-30, p.4-21 both carry gamma_c, and it is the 1.5
  // under the root above. Nothing downstream applies it again: this value is
  // the finished q_cu. The branch is the clause's own: above 0.16 sqrt(fcu/gamma_c)
  // the section is cracked and the resistance drops to 0.12 sqrt(fcu/gamma_c).
  final qcu = q > 0.16 * sqFc ? 0.12 * sqFc : 0.16 * sqFc;
  // Positive steel: AT8. The section is treated as an L/T beam with the
  // effective flange width AQ8 when the neutral axis falls inside the flange,
  // and as a T-section otherwise. bf is an office rule, not a code clause.
  // The entered width is bounded by the clause's limit, and both numbers are
  // named when they disagree. Before this the entered width was used as given,
  // so a flange wider than the clause allows designed the beam on a moment the
  // slab does not deliver.
  final String? flangeReview = flangeWidth <= 0
      ? null
      : flangeThicknessMm <= 0
      ? 'REVIEW | flange: a width of ${flangeWidth.toStringAsFixed(0)} mm was '
            'entered and the flange thickness was not, so the section is '
            'designed as a rectangle of the web width (cl 6-3-1-9 (4), '
            'printed p.6-39: a flange thinner than half the web is not a '
            'T beam, and an unstated thickness is not a stated one)'
      : flangeLimitMm <= 0
      ? 'REVIEW | flange: a width of ${flangeWidth.toStringAsFixed(0)} mm was '
            'entered and the clause limit was not computed for this line, so the '
            'design does not use it (cl 6-3-1-8 / 6-3-1-9)'
      : flangeWidth > flangeLimitMm + 1e-9
      ? 'REVIEW | flange: the width entered is '
            '${flangeWidth.toStringAsFixed(0)} mm against the clause limit of '
            '${flangeLimitMm.toStringAsFixed(0)} mm (cl 6-3-1-8 / 6-3-1-9); the '
            'design uses ${flangeLimitMm.toStringAsFixed(0)} mm'
      : null;

  // cl 6-3-1-9, printed p.6-39: the general conditions a T or L beam has to
  // meet before the flange is counted on. The engine designs the beam on the
  // flange, so a condition it cannot show is a condition the design leans on
  // without saying so. Each is named with its clause and either holds, fails,
  // or is not held - and "not held" is not "holds".
  // cl 6-3-1-9 (4): a flange thinner than half the web does not make the beam
  // a T beam. The design then falls back to the rectangle, which is a design,
  // not a refusal: counting the flange anyway would be the error.
  // A thickness of zero is not a thin flange: it is a flange whose thickness
  // nobody stated, and cl 6-3-1-9 (4) only lets the flange be counted when it
  // is at least half the web. Reading "zero" as "not thin" counted a flange
  // that was never stated and designed the beam on a slab depth that does not
  // exist in the project.

  // cl 6-3-1-9 (2): top bars across the web at 0.30 per cent of the slab
  // section, 200 mm apart or closer. The section is the flange: its width
  // times the slab thickness, not the web's.
  final double flangeSteelRequiredMm2PerM = flangeWidth > 0
      ? 0.003 * 1000 * (flangeThicknessMm > 0 ? flangeThicknessMm : 0)
      : 0;
  double flangeSteelDiaMm = 0;
  if (flangeSteelRequiredMm2PerM > 0) {
    for (final d in const [10.0, 12.0, 16.0]) {
      final perM = 1000 / 200 * (3.141592653589793 * d * d / 4);
      if (perM >= flangeSteelRequiredMm2PerM) {
        flangeSteelDiaMm = d;
        break;
      }
    }
    if (flangeSteelDiaMm == 0) flangeSteelDiaMm = 16;
  }
  final String? flangeSteelLine = flangeSteelDiaMm == 0
      ? null
      : 'T${flangeSteelDiaMm.toStringAsFixed(0)} at 200 mm, transverse to the '
            'web, top of the flange, '
            '${(1000 / 200 * (3.141592653589793 * flangeSteelDiaMm * flangeSteelDiaMm / 4)).toStringAsFixed(0)} mm2/m '
            'against ${flangeSteelRequiredMm2PerM.toStringAsFixed(0)} mm2/m '
            'required (cl 6-3-1-9 (2), 0.30 per cent of the slab section)';

  final List<FlangeCondition> flangeConditions = flangeWidth <= 0
      ? const []
      : [
          FlangeCondition(
            clause: 'cl 6-3-1-9 (2)',
            met: flangeSteelDiaMm > 0,
            text: flangeSteelDiaMm > 0
                ? 'top bars across the web: $flangeSteelLine. One direction: '
                      'the clause asks for the steel at right angles to the web, '
                      'and a full mesh would be a design choice of the office, '
                      'not a requirement of the clause'
                : 'the flange needs top bars at right angles to the web, not '
                      'less than 0.30 per cent of the slab section and not more '
                      'than 200 mm apart. The slab thickness was not given, so '
                      'the steel cannot be sized and the T action is not held',
          ),
          FlangeCondition(
            clause: 'cl 6-3-1-9 (3)',
            met: flangeThicknessMm > 0 ? true : null,
            text: flangeThicknessMm > 0
                ? 'the link is taken into the flange: '
                      '${(flangeThicknessMm - cover).toStringAsFixed(0)} mm '
                      'above the beam soffit'
                : 'the link length is the beam perimeter alone. The clause '
                      'carries the links into the flange, and the flange '
                      'thickness was not given, so the length and the weight are '
                      'short by the flange depth',
          ),
          FlangeCondition(
            clause: 'cl 6-3-1-9 (4)',
            met: flangeThicknessMm <= 0 ? null : flangeThicknessMm >= width / 2,
            text: flangeThicknessMm <= 0
                ? 'the flange thickness was not given, so it is not compared '
                      'with half the web width (${(width / 2).toStringAsFixed(0)} mm)'
                : flangeThin
                ? 'flange ${flangeThicknessMm.toStringAsFixed(0)} mm is under '
                      'half the web ${(width / 2).toStringAsFixed(0)} mm, so this '
                      'is not a T beam: the design is the rectangle'
                : 'flange ${flangeThicknessMm.toStringAsFixed(0)} mm against '
                      'half the web ${(width / 2).toStringAsFixed(0)} mm',
          ),
        ];

  // cl 6-3-1-9 (5) and (6): side bars on a deep beam, at 300 mm or closer,
  // with a diameter of at least sqrt(S_b b / f_y).
  final bool needsSideBars = depth > 600;
  final double sideBarSpacingMm = 300;
  final double sideBarDiaMm = sqrtOf(sideBarSpacingMm * width / fy)
      .ceilToDouble();
  final int sideBarsPerFace = needsSideBars
      ? (((depth - 2 * cover) / sideBarSpacingMm).ceil() - 1).clamp(0, 99)
      : 0;
  // The depth of the concrete block for the moment asked for, against the block
  // depth at the singly reinforced limit, a_max = 0.8 (c/d)_lim d.
  final xRectRaw =
      dB - sqrtOf(maxOf2(0, dB * dB - 2 * muPos * 1e6 / (fcd * bf)));
  final aLimit = blockDepthAtLimitMm(dB, fy);
  final pastLimit = xRectRaw > aLimit + 1e-9;
  // cl ٤-٢-١-٢-٤-د, printed p.4-8: past the limit the section is designed with
  // compression steel instead of refused. The clause's equations are written
  // for a rectangle, so a flanged section past its limit keeps the refusal.
  final bool doublyEligible = kDoublyReinforcedSection && bf <= width + 1e-9;
  final DoublyReinforcedResult? doublyPos = pastLimit && doublyEligible
      ? designDoublyReinforced(
          width: width,
          d: dB,
          dPrime: cover + stirrup + topBar / 2,
          fcu: fcu,
          fy: fy,
          muKnm: muPos,
        )
      : null;
  final xRect = pastLimit && doublyPos == null ? aLimit : xRectRaw;
  final String? pastLimitReview = pastLimit && doublyPos == null
      ? 'the moment is past the singly reinforced limit at this face: a/d '
            '${(xRectRaw / dB).toStringAsFixed(3)} against the limit '
            '${(aLimit / dB).toStringAsFixed(3)} (kKlim '
            '${kKlimFor(fy).toStringAsFixed(6)}), so the concrete block cannot '
            'develop it. The section needs compression steel, and '
            '${doublyEligible ? 'the compression steel was not designed' : 'cl ٤-٢-١-٢-٤-د is written for a rectangle, so a flanged section is not designed by it'}; '
            'the steel below is the limit steel, not a design for this moment'
      : null;
  double asPosFlex;
  if (doublyPos != null) {
    asPosFlex = doublyPos.as;
  } else if (!flanged || xRect <= flangeThicknessMm) {
    asPosFlex = fcd * bf * xRect / fyd;
  } else {
    // The flange's contribution is its own thickness, not the beam's: the
    // overall depth here was a lever arm no T beam has, on the face that
    // carries the most moment. The branch is taken when the block is deeper
    // than the flange, which is the condition the T section is written for.
    final tf = flangeThicknessMm;
    final web =
        (muPos * 1e6 - fcd * (bf - width) * tf * (dB - tf / 2)) / (fcd * width);
    final xRaw = dB - sqrtOf(maxOf2(0, dB * dB - 2 * web));
    final x = xRaw > aLimit ? aLimit : xRaw;
    asPosFlex = (fcd * (bf - width) * tf + fcd * width * x) / fyd;
  }
  final asMin = asMinFor(asPosFlex);
  final asMinTotalMm2 = asMin.mm2;
  // The hogging faces take the same clause with the compression steel at the
  // bottom: for a hogging moment the compression face is the bottom, so d' is
  // measured from it and the effective depth is dT.
  DoublyReinforcedResult? doublyFace(double muKnm) =>
      kDoublyReinforcedSection &&
          muKnm > 0 &&
          pastSinglyLimitMm(muKnm: muKnm, d: dT, b: width, fcu: fcu, fy: fy)
      ? designDoublyReinforced(
          width: width,
          d: dT,
          dPrime: cover + stirrup + bottomBar / 2,
          fcu: fcu,
          fy: fy,
          muKnm: muKnm,
        )
      : null;
  final doublyNegLeft = doublyFace(muNegLeft);
  final doublyNegRight = doublyFace(muNegRight);
  final List<String> doublyParts = [
    if (doublyPos != null) doublyPos.note,
    if (doublyNegLeft != null) 'hogging left face: ${doublyNegLeft.note}',
    if (doublyNegRight != null) 'hogging right face: ${doublyNegRight.note}',
  ];
  final String doublyNote = doublyParts.join(' | ');
  final double asPosProvided = asPosFlex > asMinTotalMm2
      ? asPosFlex
      : asMinTotalMm2;
  // cl ٤-٢-١-٢-٤-د item 5, printed p.4-9, «في جميع الأحوال»: the compression
  // steel provided at the sagging face is at least 10 per cent of the tension
  // steel. Every beam, not only a doubly reinforced one - the clause gives the
  // reason as long-term deflection, which does not depend on why the steel is
  // there - and it is a floor on what is drawn, so it is reported on its own
  // and does not enter the flexure. The top bars of a beam are the compression
  // steel of its sagging face, which is where the drawings carry the tenth.
  final double asPrimeFloorPosMm2 = 0.10 * asPosProvided;
  final double asPrimeProvidedPos = doublyPos?.asPrime ?? 0;
  final bool asPrimeFloorMet = asPrimeProvidedPos >= asPrimeFloorPosMm2 - 1e-9;
  // The ceiling on how much steel a section can hold. It is not a strength
  // check: it is whether the bars fit. 4 per cent of the gross section is the
  // most a beam can be reinforced and still be built and poured, and past it
  // the answer is a bigger section, not more steel. A row that returns 5253
  // mm2 for a 250x300 is not a design with a caveat, it is an impossible
  // section printed as a design.
  // Eq [4-8], printed p.4-9: the clause's own approximate capacity for a T or
  // L section, which neglects the web's compression and takes the whole
  // compression in the flange at its full thickness:
  //   Mu = 0.67 (f_cu/γ_c) B t_f (d − t_f/2)
  // The engine's block model counts the web past the flange and therefore
  // gives more; the clause permits strain compatibility as the general route,
  // but [4-8] is the check a reviewer can make by hand from the page, so it is
  // printed beside the block model and the lesser of the two governs.
  final double muFlange48Knm = flanged
      ? 0.67 *
            (fcu / 1.5) *
            bf *
            flangeThicknessMm *
            (dB - flangeThicknessMm / 2) /
            1e6
      : 0;
  final String? flange48Review = flanged && muFlange48Knm + 1e-9 < muPos
      ? 'REVIEW | cl ٤-٢-١-٢-٤-هـ Eq [4-8] (printed p.4-9) does not carry the '
            'moment: ${muFlange48Knm.toStringAsFixed(1)} kN.m from the flange '
            'alone (B ${bf.toStringAsFixed(0)} mm, t_f '
            '${flangeThicknessMm.toStringAsFixed(0)} mm, d ${dB.toStringAsFixed(0)} '
            'mm) against M+ ${muPos.toStringAsFixed(1)} kN.m. The block model '
            'carries it by counting the web, and the clause prints [4-8] with '
            'the web neglected, so [4-8] governs: enlarge the section'
      : null;
  // Item 5 of p.4-9: four per cent of the section, on the sum of both faces.
  final double steelLimitMm2 = kSteelCeiling * width * depth;
  final double topFaceMm2 = maxOf2(
    maxOf2(doublyNegLeft?.as ?? 0, doublyNegRight?.as ?? 0),
    doublyPos?.asPrime ?? 0,
  );
  final double bottomFaceMm2 = maxOf2(
    asPosProvided,
    maxOf2(doublyNegLeft?.asPrime ?? 0, doublyNegRight?.asPrime ?? 0),
  );
  final double steelProvidedMm2 = topFaceMm2 + bottomFaceMm2;
  final bool steelFits = steelProvidedMm2 <= steelLimitMm2 + 1e-9;
  final String? steelCeilingReview = steelFits
      ? null
      : 'REVIEW | the section cannot be reinforced: '
            '${steelProvidedMm2.toStringAsFixed(0)} mm2 of steel against '
            '${steelLimitMm2.toStringAsFixed(0)} mm2, the 4 per cent of '
            '${width.toStringAsFixed(0)} x ${depth.toStringAsFixed(0)} mm a '
            'beam can hold. Enlarge the section; more steel is not a design';
  final bool doublyOk =
      (doublyPos?.ok ?? true) &&
      (doublyNegLeft?.ok ?? true) &&
      (doublyNegRight?.ok ?? true);
  final String compressionSteelFloorNote =
      'cl ٤-٢-١-٢-٤-د item 5 (printed p.4-9, in all cases): the compression '
      'steel at the sagging face is at least 10 per cent of the tension steel '
      '= ${asPrimeFloorPosMm2.toStringAsFixed(0)} mm2 against As '
      '${asPosProvided.toStringAsFixed(0)} mm2; provided '
      '${asPrimeProvidedPos.toStringAsFixed(0)} mm2'
      '${doublyPos == null ? ' (this face was not past the singly reinforced limit, so no compression steel was designed for strength)' : ' (Eq [4-6] asked for ${doublyPos.asPrime.toStringAsFixed(0)} mm2)'}'
      ' - ${asPrimeFloorMet ? 'holds' : 'NOT MET, ${(asPrimeFloorPosMm2 - asPrimeProvidedPos).toStringAsFixed(0)} mm2 short'}';
  // Eq 4-27, p.4-21, and the same cell the sheet uses: Inputs!C185 =
  // MIN(0.7*SQRT(fcu/gam_c),4.4), gam_c = 1.5, which gives 3.130 at fcu 30.
  final qUmax = minOf2(0.70 * sqrtOf(fcu / 1.5), 4.4);
  // The two checks that are not shear: lateral slenderness and bearing. They
  // depend on the section and the support, not on the shear path, so they are
  // computed here and carried on every result, including the refusal below.
  final String? unbracedNote = unbracedAssumed && unbracedLengthMm > 0
      ? 'assumed: the unbraced length was not held, so the longest span '
            '(${unbracedLengthMm.toStringAsFixed(0)} mm) stands in for it. A '
            'beam braced between its ends is designed for a length it does not '
            'have (cl 6-3-1-7)'
      : null;
  final lateral = unbracedLengthMm > 0
      ? lateralSlendernessCheck(
          webWidthMm: width,
          effectiveDepthMm: dB,
          unbracedLengthMm: unbracedLengthMm,
          cantilever: cantilever,
        )
      : null;
  // cl 4-2-4-1: the bearing pressure at a support is checked against
  // 0.67 A1 f_cu / gamma_c with the sqrt(A2/A1) factor. It needs the length
  // the beam actually bears on. Without that length the check cannot run, and
  // a check that cannot run is said out loud, not skipped: before this the row
  // simply had no bearing line and nothing said why.
  final String? bearingReview = supportWidthMm <= 0
      ? 'REVIEW | bearing: cl 4-2-4-1 needs the length the beam bears on, and '
            'it was not given, so the bearing pressure is not checked. The column '
            'width is not a substitute: a 300 x 600 column carrying a beam on its '
            '300 face bears on 300'
      : null;
  final bearing = supportWidthMm > 0
      ? bearingAtSupport(
          reactionKN: bearingReactionKN > 0 ? bearingReactionKN : qSupport,
          fcu: fcu,
          bearingLengthMm: supportWidthMm,
          beamWidthMm: width,
          resistingAreaMm2: resistingAreaMm2,
        )
      : null;
  if (q > qUmax) {
    // The section is too small in shear. Everything downstream of this point
    // assumes the concrete can carry what is left of the stress, so none of it
    // is computed: no s, no count, no weight, no PASS.
    return BeamResult(
      dB,
      dT,
      asMinTotalMm2,
      asPosProvided,
      doublyNegLeft?.as ?? flexureAs(muNegLeft, dT, fcd, fyd, b: width),
      doublyNegRight?.as ?? flexureAs(muNegRight, dT, fcd, fyd, b: width),
      kKlimFor(fy) * fcd * width * dT * dT / 1e6,
      kKlimFor(fy) * fcd * width * dB * dB / 1e6,
      muPos,
      muNegLeft,
      q,
      qcu,
      'FAIL | qu ${q.toStringAsFixed(2)} > q_umax ${qUmax.toStringAsFixed(2)} N/mm2 '
          '(ratio ${(q / qUmax).toStringAsFixed(2)}, Eq 4-27): the section is too small in shear',
      'no s: stirrups cannot carry a stress over q_umax, so no spacing is given',
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      qUmax,
      // No tie is cut for a section that cannot be designed: the count is zero
      // and the drawing has nothing to show. The legs are still carried.
      StirrupDetail.of(
        bMm: width,
        hMm: depth,
        coverMm: cover,
        diaMm: stirrupBar,
        barDiaMm: bottomBar,
        spacingMidMm: 0,
        spacingEndMm: 0,
        count: 0,
        innerTieCount: 0,
      ),
      stirrupLegs,
      // No torsion is designed for a section that cannot be: the refusal is the
      // whole result.
      null,
      lateral,
      bearing,
    );
  }
  final asv = stirrupLegs * 3.141592653589793 * stirrupBar * stirrupBar / 4;
  final fyds = fys / 1.15;
  // BO8, long-span branch: the denominator is MAX(0.001, 0.4/MIN(fys,420),
  // stir_min/MIN(fys,420)); the third term cannot govern for any stir_min the
  // workbook carries, so it is named here and left out of the arithmetic.
  final den = maxOf2(0.001, 0.4 / (fys < 420 ? fys : 420));
  // The sheet's BO8 is MIN(200, s_max, IF(DH>0,DB/8,9999), n_leg*BN/(T*...)),
  // where s_max is the named range جداول Tables!C32 = 200. The two 200s are
  // the clause limit and the table value, not a copy-paste: named here so they
  // cannot drift apart the way two bare 200s would.
  const sMaxClause = 200.0;
  const sMaxTable = 200.0; // جداول Tables!C32, s_max
  final sMax = minOf4(sMaxClause, sMaxTable, asv / (width * den), 9999);
  final sReq = q > qcu ? asv * fyds / ((q - qcu) * width) : 9999.0;
  final shearSpacing = maxOf2(50, sReq < sMax ? sReq : sMax);
  // Torsion, when the beam has any. The type is the caller's: an unnamed type
  // comes back as a refusal, never as a default.
  final torsion = torsionKnm > 0 || torsionType != null
      ? designTorsion(
          TorsionInputs(
            widthMm: width,
            depthMm: depth,
            effectiveDepthMm: dB,
            coverMm: cover,
            stirrupMm: stirrup,
            fcu: fcu,
            fy: fy,
            fys: fys,
            torsionKNm: torsionKnm,
            shearStressMpa: q,
            shearConcreteMpa: qcu,
            type: torsionType,
            hollowWallThicknessMm: hollowWallMm,
            longBarMm: torsionLongBarMm,
            stirrupBarMm: torsionStirrupBar > 0
                ? torsionStirrupBar
                : stirrupBar,
            // The torsion steel is counted over the span the row was given, so
            // the row carries a count and a weight, not only an area.
            regionLengthM: clearSpanM,
          ),
        )
      : null;
  // The stirrup spacing has to satisfy the shear and the torsion together, so
  // it is the closer of the two, and the number printed is that one.
  final torsionSpacing = torsion?.steel?.spacingMm ?? double.infinity;
  // Torsion with no steel designed is not a spacing of zero: it is a section
  // the engine could not design. The row says so, and nothing on it reads as a
  // result.
  final torsionReview = torsionReviewLine(
    torsionKnm: torsionKnm,
    torsion: torsion,
  );
  // A torsion design with no steel is a section this engine could not design,
  // so the spacing is null and not zero: a zero is a number a person reads as
  // "no links needed here", which is the opposite of the truth.
  final double? sSupport = torsionKnm > 0
      ? (torsion?.steel == null
            ? null
            : maxOf2(
                50,
                shearSpacing < torsionSpacing ? shearSpacing : torsionSpacing,
              ))
      : shearSpacing;
  final double? asvReq = (sSupport ?? 0) > 0
      ? (q - qcu) * width * sSupport! / fyds
      : (sSupport == null ? null : 0.0);
  // BU8/BV8/CF8: count, link bar length, weight. BT8's shear-driven term needs
  // BQ8, which is not migrated; for the span here BT = MIN(M/2, 2t/1000), which
  // is what the workbook resolves to at this row.
  final bt = clearSpanM > 0 ? minOf2(clearSpanM / 2, 2 * depth / 1000) : 0.0;
  final double? count = sSupport == null
      ? null
      : clearSpanM > 0 && sSupport > 0
      ? (2 * (bt * 1000 / sSupport).ceil() +
                ((clearSpanM - 2 * bt) * 1000 / sMax).ceil() +
                1)
            .toDouble()
      : 0.0;
  // The tie is built once here: the closed tie around the section, hooked at
  // 135 degrees with a 10 dia return, cut length measured on its outside face.
  // BV8 and CF8 are read off it, so the drawing the screen shows and the weight
  // the schedule prints cannot disagree.
  final tie = StirrupDetail.of(
    bMm: width,
    hMm: depth,
    coverMm: cover,
    diaMm: stirrupBar,
    barDiaMm: bottomBar,
    spacingMidMm: sMax,
    spacingEndMm: sSupport ?? 0,
    count: (count ?? 0).round(),
    innerTieCount: 0,
  );
  final linkBarLength = tie.cutLengthM;
  final stirrupKg = tie.outerKg;
  return BeamResult(
    dB,
    dT,
    asMinTotalMm2,
    asPosProvided,
    doublyNegLeft?.as ?? flexureAs(muNegLeft, dT, fcd, fyd, b: width),
    doublyNegRight?.as ?? flexureAs(muNegRight, dT, fcd, fyd, b: width),
    kKlimFor(fy) * fcd * width * dT * dT / 1e6,
    kKlimFor(fy) * fcd * width * dB * dB / 1e6,
    muPos,
    muNegLeft,
    q,
    qcu,
    q <= qcu
        ? 'q_u ≤ q_cu (Eq 4-29): the concrete alone carries the shear'
        : 'q_u > q_cu (Eq 4-29): the concrete is cracked, and the stirrups '
              'carry the excess, q_su = q_u − q_cu (Eq 4-33)',
    torsionKnm > 0
        ? '${torsion!.verdict} | torsion ${torsion.torsionAppliedKNm.toStringAsFixed(2)} kN.m: '
              '${torsion.reason}'
        : 's عند الركيزة | s at support '
              '${(sSupport ?? 0).toStringAsFixed(0)} mm, '
              'max ${sMax.toStringAsFixed(0)} mm, shear only (DH = 0, no torsion)',
    sSupport,
    sReq,
    sMax,
    asv,
    asvReq,
    count,
    linkBarLength,
    stirrupKg,
    qUmax,
    tie,
    stirrupLegs,
    torsion,
    lateral,
    bearing,
    steelCeilingReview ??
        flange48Review ??
        (doublyNote.isEmpty ? null : doublyNote) ??
        pastLimitReview ??
        torsionReview ??
        flangeReview ??
        _firstUnmet(flangeConditions, skipThinFlange: flangeThin) ??
        bearingReview,
    flangeConditions,
    sideBarsPerFace,
    sideBarDiaMm,
    flangeSteelLine,
    unbracedNote,
    seismicStirrupLimits(
      seismic: seismicBeam,
      ductility: ductility,
      fyMpa: fy,
      depthMm: depth,
      smallestLongitudinalMm: bottomBar < topBar ? bottomBar : topBar,
      stirrupMm: stirrupBar,
    ),
    doublyPos?.asPrime ?? 0,
    doublyNegLeft?.asPrime ?? 0,
    doublyNegRight?.asPrime ?? 0,
    doublyNote,
    asPrimeFloorPosMm2,
    compressionSteelFloorNote,
    doublyOk,
    steelLimitMm2,
    steelProvidedMm2,
    muFlange48Knm,
  );
}
