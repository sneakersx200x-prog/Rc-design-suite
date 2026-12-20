import 'beam_engine.dart';
import 'continuous_beam.dart';

// The beam design pass: the section is chosen by the app from the moments the
// continuous solve produces, using his workbook's own flexure and shear
// formulas (lib/beam_engine.dart, transcribed cell by cell from Beams AN8 to
// CF8 and checked against them). Nothing here is a remembered table.
//
// The depth search takes the shallowest section, in 50 mm steps, whose
// Mu,lim (his AZ8) is at least the design moment. That is his own limit
// criterion; no other limit is applied and none is invented.

class BeamDesignInputs {
  const BeamDesignInputs({
    this.widthMm = 250,
    this.fcu = 30,
    this.fy = 400,
    this.coverMm = 25,
    this.bottomBarMm = 16,
    this.topBarMm = 16,
    this.stirrupMm = 8,
    this.flangeWidthMm = 0,
    this.firePeriodHours,
  });

  final double widthMm, fcu, fy, coverMm, bottomBarMm, topBarMm, stirrupMm;
  final double flangeWidthMm;

  /// The fire period. No default: when it is unset the fire check is not
  /// evaluated and the screen says so instead of deciding for him.
  final double? firePeriodHours;
}

class BeamDesign {
  BeamDesign({
    required this.depthMm,
    required this.asPosMm2,
    required this.asNegMm2,
    required this.asMinMm2,
    required this.muLimKNm,
    required this.muKNm,
    required this.qMPa,
    required this.qcuMPa,
    required this.stirrupSpacingMm,
    required this.fireLine,
    required this.assumptions,
  });

  final double depthMm;
  final double asPosMm2, asNegMm2, asMinMm2;
  final double muLimKNm, muKNm;
  final double qMPa, qcuMPa;
  final double stirrupSpacingMm;

  /// What the fire check says, in words, including when it was not evaluated.
  final String fireLine;

  /// Everything the design rests on that is not the code: stated, not implied.
  final List<String> assumptions;

  bool get shearOk => qMPa <= qcuMPa;
  bool get flexureOk => muLimKNm >= muKNm;
  double get asGoverningMm2 => asPosMm2 > asNegMm2 ? asPosMm2 : asNegMm2;
}

BeamDesign designBeamLine(ContinuousBeamResult result, BeamDesignInputs inp) {
  final mu = result.designMoment;
  final q = result.designShear;
  final asNeg = result.maxHogging.abs();
  final asNegLeft = result.supportMoments.first;
  final asNegRight = result.supportMoments.last;
  BeamResult? best;
  var depth = 300.0;
  while (depth <= 1400.0) {
    final r = designBeam(
      width: inp.widthMm,
      depth: depth,
      fcu: inp.fcu,
      fy: inp.fy,
      cover: inp.coverMm,
      bottomBar: inp.bottomBarMm,
      topBar: inp.topBarMm,
      stirrup: inp.stirrupMm,
      muPos: result.maxSagging,
      muNegLeft: asNegLeft.abs(),
      muNegRight: asNegRight.abs(),
      qSupport: q,
      flangeWidth: inp.flangeWidthMm,
    );
    if (r.muLimTop >= mu) {
      best = r;
      break;
    }
    depth += 50;
  }
  // No depth in the range carries the moment: the section is not sized and the
  // screen must say that rather than showing the last one tried.
  if (best == null) {
    return BeamDesign(
      depthMm: 0,
      asPosMm2: 0,
      asNegMm2: 0,
      asMinMm2: 0,
      muLimKNm: 0,
      muKNm: mu,
      qMPa: 0,
      qcuMPa: 0,
      stirrupSpacingMm: 0,
      fireLine: _fireLine(inp.firePeriodHours),
      assumptions: const [
        'No depth between 300 and 1400 mm has a Mu,lim that reaches this moment at this width. '
            'The section is not sized, and nothing is shown as if it were.',
      ],
    );
  }
  final stirrup = best.sSupport > 0 ? best.sSupport : best.sMax;
  return BeamDesign(
    depthMm: depth,
    asPosMm2: best.asPos,
    asNegMm2: asNeg,
    asMinMm2: best.asMin,
    muLimKNm: best.muLimTop,
    muKNm: mu,
    qMPa: best.q,
    qcuMPa: best.qcu,
    stirrupSpacingMm: stirrup,
    fireLine: _fireLine(inp.firePeriodHours),
    assumptions: [
      'Section width is fixed at ${inp.widthMm.toStringAsFixed(0)} mm; the depth is the one chosen here.',
      'Flexure and shear are his workbook\'s formulas (Beams AN8 to CF8), checked against his cells.',
      'Deflection, torsion and the T-beam flange branch are not in this design yet and are not claimed.',
    ],
  );
}

String _fireLine(double? hours) {
  if (hours == null) {
    return 'not evaluated: no fire period set, and none assumed';
  }
  if (hours == 2) {
    return '2 h: cover required 30 mm (Table 2-26, p 2-39)';
  }
  return '${hours.toStringAsFixed(0)} h: REVIEW, not a pass. The ${hours.toStringAsFixed(0)} hour row of '
      'Table 2-26 is not transcribed yet, so no cover can be checked against it';
}
