import 'dart:math' as math;

import 'slab_deflection.dart' show fctrNmm2;

// Crack width, ECP 203-2025 cl. 4-3-2 «حالات حدود التشريخ» (p.4-66 to p.4-70).
// The equations sit under 2-3-4-2-3 «أسس اختيار العوامل التي تؤثر على التحكم
// في التشريخ»; there is no heading «حساب اتساع الشروخ» on these pages.
//
//   [4-83] p.4-67  w_k   = beta * s_rm * eps_sm
//   [4-84] p.4-67  s_rm  = 50 + 0.25 k1 k2 (phi / rho_r)
//   [4-85] p.4-67  eps_srm = (sigma_s/Es)(1 - beta1 beta2 (f_sr/f_s)^2)
//                   as printed; the code's ratio is the moment form, which is
//                   a question for the owner and not a citation change.
//   [4-71-a] p.4-61 M_cr = f_ctr I_g / y_t, f_ctr = 0.6 sqrt(fcu) for fy <= 500
//   Table 4-11 p.4-68: four exposure sections
//   Table 4-12 p.4-69: w_kmax = 0.30 / 0.20 / 0.15 / 0.10 mm for sections 1..4
//                   (the table's own name is w_kmax; w_k shall not exceed it)
//
// Two things the scan does not settle, and this file does not invent either:
//   1. On p.4-67 the lower part of the page is blank in the scan. sigma_s is
//      printed after the bracket of [4-85] and the surrounding text is not
//      legible, so multiplying the whole bracket by sigma_s is read from the
//      shape of the equation, not from a sentence. Every result says so.
//   2. The same page says f_s shall not exceed "the value given in Table
//      4-11", but Table 4-11 is the exposure classification, not a stress
//      table. No stress cap is applied on that sentence; the result carries it
//      as an open note.
//
// Nothing here picks a default: the exposure section is an argument, and a
// caller that has not set one cannot get a number.

/// The four sections of Table 4-11, p.4-68, with the w_kmax of Table 4-12,
/// p.4-69.
///
/// This is not the app's ExposureClass, and the two cannot be one type. The
/// cover class of Tables 2-1 to 2-3 (lib/cover_inputs.dart) sorts a member by
/// what attacks it -- carbonation, chlorides, sea water, sulphates -- because
/// that is how those tables print their cover ranges. Table 4-11 sorts a member
/// by how exposed its tension face is, in four sections of increasing severity,
/// and prints no cross-reference to the cover families: its fourth section
/// names sea water and sewers, which is a condition, not one of the cover
/// families. Reading a cover class across to a section here would be a guess
/// dressed as a conversion, so the crack check takes the section on its own and
/// refuses when nobody has set one.
///
/// The section texts below are the table's own conditions, in English:
enum ExposureSection {
  /// Section 1, w_kmax 0.30 mm: protected tension faces -- all protected
  /// internal members of ordinary structures; members permanently submerged in
  /// water with no harmful material, or permanently dry; final roofs well
  /// insulated against damp and rain.
  first(1, 0.30),

  /// Section 2, w_kmax 0.20 mm: unprotected tension faces -- all structures in
  /// the open air such as bridges and roofs that are not well insulated;
  /// members of the first section next to shores; members exposed to damp that
  /// cannot be kept away, such as open halls and garages.
  second(2, 0.20),

  /// Section 3, w_kmax 0.15 mm: tension faces exposed to harmful factors -- high
  /// relative humidity; repeated wetting and drying; water tanks; structures
  /// exposed to vapours and gases and to chemicals that are not severely
  /// aggressive.
  third(3, 0.15),

  /// Section 4, w_kmax 0.10 mm: tension faces exposed to factors whose effect is
  /// certain and damaging through rust of the steel, including the last item of
  /// section 3; other tanks, sewers, and structures exposed to sea water.
  fourth(4, 0.10);

  const ExposureSection(this.number, this.wMaxMm);
  final int number;

  /// w_kmax from Table 4-12, p.4-69.
  final double wMaxMm;
}

/// What the crack check was given. Every field is required: there is no
/// default exposure and no assumed steel stress.
class CrackWidthInput {
  const CrackWidthInput({
    required this.section,
    required this.fcu,
    required this.fy,
    required this.bMm,
    required this.hMm,
    required this.coverMm,
    required this.barDiaMm,
    required this.barCount,
    required this.serviceMomentKnm,
    required this.igMm4,
    required this.ytMm,
    required this.crackingMomentKnm,
    required this.steelStressMpa,
    this.plainBars = false,
    this.sustainedLoad = false,
    this.axialTension = false,
  });
  final ExposureSection section;
  final double fcu, fy;
  final double bMm, hMm, coverMm;
  final double barDiaMm;
  final int barCount;

  /// The service moment the section is checked at, kN.m.
  final double serviceMomentKnm;

  /// Gross second moment of area, mm^4, and the distance from the centroid to
  /// the tension face, mm, for [4-71-a].
  final double igMm4, ytMm;

  /// M_cr from [4-71-a], kN.m, computed by the caller from the section it owns.
  final double crackingMomentKnm;

  /// sigma_s: steel stress at the service load on a cracked section, MPa,
  /// computed by the caller from the section it owns.
  final double steelStressMpa;

  final bool plainBars, sustainedLoad, axialTension;
}

class CrackWidthResult {
  const CrackWidthResult({
    required this.wkMm,
    required this.wMaxMm,
    required this.sRmMm,
    required this.epsSm,
    required this.rhoR,
    required this.rhoRho,
    required this.beta,
    required this.k1,
    required this.k2,
    required this.notes,
    required this.assumedFromScan,
  });
  final double wkMm, wMaxMm, sRmMm, epsSm, rhoR, rhoRho, beta, k1, k2;
  final List<String> notes;

  /// True when a value in this result rests on a reading the scan does not
  /// settle. It travels with the number so the row can say it.
  final bool assumedFromScan;

  bool get passes => wkMm <= wMaxMm;
}

/// Crack width of a section in bending, cl. 4-3-2.
CrackWidthResult crackWidth(CrackWidthInput i) {
  final notes = <String>[];
  final as = i.barCount * 3.141592653589793 * i.barDiaMm * i.barDiaMm / 4;

  // t_ef: 2.5 x the distance from the tension face to the centroid of the
  // tension steel, and in slabs not more than (t - c)/3. The slab cap needs
  // the neutral axis depth at the cracking stage, which this unit does not
  // compute, so the cap is not applied here and is reported instead.
  final dPrime = i.coverMm + i.barDiaMm / 2;
  final tef = 2.5 * dPrime;
  notes.add(
    't_ef = 2.5 x ${dPrime.toStringAsFixed(0)} = ${tef.toStringAsFixed(0)} mm; '
    'the slab cap (t - c)/3 of p.4-70 is not applied here because c at the '
    'cracking stage is not computed in this unit',
  );
  final acef = i.bMm * tef;
  final rhoR = as / acef;

  // k1 and beta1: 0.80 deformed, 1.60 / 0.50 plain (p.4-69, p.4-70).
  final k1 = i.plainBars ? 1.60 : 0.80;
  final beta1 = i.plainBars ? 0.50 : 0.80;
  // beta2: 1.00 short-term, 0.50 sustained (p.4-69).
  final beta2 = i.sustainedLoad ? 0.50 : 1.00;
  // k2: 0.5 in bending, 1.0 in axial tension (p.4-70).
  final k2 = i.axialTension ? 1.0 : 0.5;
  // beta: 1.70 for load-induced cracks (p.4-69).
  const beta = 1.70;

  final sRm = 50 + 0.25 * k1 * k2 * (i.barDiaMm / rhoR);
  final mCrRatio = i.serviceMomentKnm <= 0
      ? 0.0
      : i.crackingMomentKnm / i.serviceMomentKnm;
  final bracket = 1 - beta1 * beta2 * mCrRatio * mCrRatio;
  final epsSm = bracket * i.steelStressMpa / 200000;
  if (bracket <= 0) {
    notes.add(
      'M_cr/M >= 1: the section is at or below its cracking moment, so '
      'no crack is computed and the width below is an upper bound',
    );
  }
  final wk = beta * sRm * (epsSm < 0 ? 0 : epsSm);

  notes.add(
    'f_s cap: p.4-70 refers to "the value in Table 4-11", which is the '
    'exposure table and not a stress table. No stress cap is applied here; '
    'the reference is carried as an open question, not as a limit',
  );
  notes.add(
    'sigma_s enters [4-85] as a multiplier of the whole bracket, which '
    'is read from the printed shape: the lower half of p.4-67 is blank in '
    'the scan',
  );

  return CrackWidthResult(
    wkMm: wk,
    wMaxMm: i.section.wMaxMm,
    sRmMm: sRm,
    epsSm: epsSm,
    rhoR: rhoR,
    rhoRho: rhoR,
    beta: beta,
    k1: k1,
    k2: k2,
    notes: notes,
    assumedFromScan: true,
  );
}

/// The sentence a row prints: the value, the limit, the clause, and whether a
/// reading in it is unsettled.
String crackLine(CrackWidthResult r) {
  final verdict = r.passes ? 'PASS' : 'FAIL';
  final scan = r.assumedFromScan
      ? ' [reading of p.4-67 assumed from the scan]'
      : '';
  return '$verdict | crack width ${r.wkMm.toStringAsFixed(3)} mm against '
      '${r.wMaxMm.toStringAsFixed(2)} mm (cl. 4-3-2, eq [4-83], Table 4-12 w_kmax p.4-69)$scan';
}

/// The modulus of the concrete, N/mm2, for the cracked-section steel stress.
///
/// Required, and it throws rather than defaulting: the app has no single
/// source for Ec yet, and a default of 4400 sqrt(fcu) would be a number nobody
/// chose. The call site is unresolved on purpose, so the missing piece is a
/// failure someone has to fix rather than a silent assumption.
double concreteModulusOrThrow({required double? ecMpa}) {
  if (ecMpa == null || ecMpa <= 0) {
    throw StateError(
      'Ec (N/mm2) is required for the cracked-section steel '
      'stress of cl. 4-3-2; the app has no source for it yet, so it is not '
      'defaulted here',
    );
  }
  return ecMpa;
}

/// The crack check of a rectangular beam or slab, from its service moment.
///
/// The section properties are computed here from the geometry the caller
/// already has, so the check runs on the same section the ultimate design
/// chose: I_g = b h^3 / 12, y_t = h / 2, M_cr = f_ctr I_g / y_t with
/// f_ctr = 0.6 sqrt(fcu) (eq [4-71-b], p.4-61, through fctrNmm2), and the
/// steel stress on a cracked section with n = Es/Ec.
CrackWidthResult crackCheckForRectangularSection({
  required ExposureSection section,
  required double bMm,
  required double hMm,
  required double coverMm,
  required double barDiaMm,
  required int barCount,
  required double fcu,
  required double fy,
  required double serviceMomentKnm,
  required double ecMpa,
  double esMpa = 200000,
  bool sustainedLoad = false,
  bool plainBars = false,
  bool axialTension = false,
}) {
  final ec = concreteModulusOrThrow(ecMpa: ecMpa);
  final as = barCount * 3.141592653589793 * barDiaMm * barDiaMm / 4;
  final ig = bMm * hMm * hMm * hMm / 12;
  final yt = hMm / 2;
  // f_ctr from Eq 4-71-b and 4-71-c on p.4-61, read on the page: 0.6 sqrt(fcu)
  // up to fy 500 and 0.37 sqrt(fcu) above it, through the one function the
  // code keeps for the equation.
  final fctr = fctrNmm2(fcu: fcu, fy: fy);
  final mcr = fctr * ig / yt / 1e6;

  // Cracked section: neutral axis depth ratio k from n and the steel ratio.
  final d = hMm - coverMm - barDiaMm / 2;
  final n = esMpa / ec;
  final rho = as / (bMm * d);
  final k = math.sqrt(2 * rho * n + (rho * n) * (rho * n)) - rho * n;
  final z = d * (1 - k / 3);
  final sigmaS = as <= 0 || z <= 0 ? 0.0 : serviceMomentKnm * 1e6 / (as * z);

  return crackWidth(
    CrackWidthInput(
      section: section,
      fcu: fcu,
      fy: fy,
      bMm: bMm,
      hMm: hMm,
      coverMm: coverMm,
      barDiaMm: barDiaMm,
      barCount: barCount,
      serviceMomentKnm: serviceMomentKnm,
      igMm4: ig,
      ytMm: yt,
      crackingMomentKnm: mcr,
      steelStressMpa: sigmaS,
      plainBars: plainBars,
      sustainedLoad: sustainedLoad,
      axialTension: axialTension,
    ),
  );
}
