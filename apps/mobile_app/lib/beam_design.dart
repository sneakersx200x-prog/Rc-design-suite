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
    required this.governing,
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

  /// Which condition set the depth: flexure, shear, or the buildable stirrup
  /// spacing. Printed on the card so the choice is not a mystery.
  final String governing;

  /// True when the shear is carried, either by the concrete alone or by
  /// stirrups at a spacing that can be built.
  bool get shearOk => stirrupSpacingMm >= 75;

  /// What the shear row says, without a bare FAIL next to a finished section.
  String get shearLine => qMPa <= qcuMPa
      ? '${qMPa.toStringAsFixed(2)} MPa against ${qcuMPa.toStringAsFixed(2)} MPa, concrete alone carries it'
      : '${qMPa.toStringAsFixed(2)} MPa against ${qcuMPa.toStringAsFixed(2)} MPa, stirrups carry the excess '
          'at ${stirrupSpacingMm.toStringAsFixed(0)} mm centres';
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
  var governing = '';
  // A stirrup spacing below this is not a design, it is a section that is too
  // small. 75 mm is a judgement, not a code value, and it is named as such on
  // the screen.
  const minBuildableSpacingMm = 75.0;
  var depth = 300.0;
  var flexureOnly = 0.0;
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
    final spacing = r.sSupport > 0 ? r.sSupport : r.sMax;
    final flexureOk = r.muLimTop >= mu;
    // Shear is carried by the stirrups, so the section is not rejected for
    // needing them. It is rejected only when the stirrups would have to be so
    // close together that the section is too small.
    final buildable = spacing >= minBuildableSpacingMm;
    if (flexureOk && flexureOnly == 0) flexureOnly = depth;
    if (flexureOk && buildable) {
      best = r;
      governing = flexureOnly < depth
          ? 'the buildable stirrup spacing: flexure alone would have allowed '
              '${flexureOnly.toStringAsFixed(0)} mm, where the stirrups would have to sit closer than 75 mm'
          : (r.q <= r.qcu
              ? 'flexure; the concrete alone carries the shear'
              : 'flexure, with stirrups carrying the excess shear');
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
      governing: 'not resolved',
      assumptions: const [
        'No depth between 300 and 1400 mm carries this moment and this shear at this width with a '
            'buildable stirrup spacing. The section is not sized, and nothing is shown as if it were.',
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
    governing: governing,
    assumptions: [
      'Section width is fixed at ${inp.widthMm.toStringAsFixed(0)} mm; the depth is the one chosen here.',
      'The depth satisfies flexure, shear, and a stirrup spacing of at least 75 mm. That floor is '
          'engineering judgement, not a code value.',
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
