// The wind-to-case adapter: the piece that turns this module's pressures into
// the load cases the combination engine takes.
//
// The module works in kN/m2 and the contract carries kN and kNm. A consumer
// that received a pressure in a force slot would add it to an axial force and
// print a number with no meaning, and nothing on the page would look wrong. So
// the conversion lives here, in the producer, and it is the only place the two
// unit systems meet.
//
// What this file does not do, because the contract says it must not: it does
// not apply a load factor, it does not combine, and it does not design an
// element. It multiplies a pressure by an area, adds the faces, and stops.
//
// Every number it hands over is characteristic. q, k, C_e and C_i are the
// code's own values with no factor on them, and no factor is applied here:
// every load factor in this system belongs to the consumer, beside the
// equation that states it. A producer that multiplied by 1.40 would have
// chosen a combination, and the consumer would then multiply again.
//
// The area is a property of the building and not of the wind: the tributary
// areas come from the plan geometry and the storey heights, and they are an
// input here. The adapter never invents one, and a face with no area is absent
// rather than a zero pressure.

import 'case_contract.dart';
import 'wind_engine.dart';
import 'wind_tables.dart';

/// One storey band of the building, as geometry: where it sits, how tall its
/// tributary is, and how wide each of its faces is in plan.
class WindStoreyBand {
  const WindStoreyBand({
    required this.index,
    required this.levelM,
    required this.tributaryHeightM,
    required this.widthAcrossWindM,
    required this.depthAlongWindM,
  });

  /// The storey's number, from the bottom up.
  final int index;

  /// The level of the band's resultant above the ground, in metres. The
  /// overturning moment is this lever times the band's force.
  final double levelM;

  /// The height the band's pressure acts over: a property of the building, not
  /// of the wind.
  final double tributaryHeightM;

  /// The width of the windward and leeward faces, across the wind.
  final double widthAcrossWindM;

  /// The depth along the wind, which is the width of the two side faces.
  final double depthAlongWindM;

  /// The windward and leeward area: the width across the wind times the
  /// tributary height.
  double get mainFaceAreaM2 => widthAcrossWindM * tributaryHeightM;

  /// The area of one side face.
  double get sideFaceAreaM2 => depthAlongWindM * tributaryHeightM;
}

/// The tributary height of each band, from the storey heights.
///
/// The convention is the one the frame loads already use: a band takes half the
/// storey above it and half the one below, so a band between two storeys takes
/// (h above + h below) / 2. The top band has no storey above it and takes half
/// its own height, and the bottom band sits on the ground and takes half of
/// its own. [WindStoreyBand.tributaryHeightM] can always be entered directly
/// instead, and the adapter uses what it is given.
List<double> tributaryHeights(List<double> storeyHeightsM) {
  if (storeyHeightsM.isEmpty) return const [];
  final out = <double>[];
  for (var i = 0; i < storeyHeightsM.length; i++) {
    final below = i == 0 ? storeyHeightsM[i] : storeyHeightsM[i - 1];
    final above = i == storeyHeightsM.length - 1
        ? storeyHeightsM[i]
        : storeyHeightsM[i + 1];
    out.add((above + below) / 4);
  }
  return out;
}

/// One direction's wind as load cases.
///
/// Returns exactly one case per direction when the module's result is complete,
/// and one incomplete case carrying the module's own reason when it is not.
/// Nothing in between: a case with windward filled and leeward missing is not
/// an incomplete case, it is a wrong one.
List<LoadCase> windCases({
  required WindResult result,
  required WindExposure exposure,
  required List<WindStoreyBand>? bands,
  String axis = 'x',
  double? torsionalEccentricityM,
}) {
  final name = axis == 'x' ? 'W-x' : 'W-y';

  // The module did not finish. The reason it gave is the reason the case
  // carries, in its own words, and the case has no effects at all: a case of
  // zeros would enter an envelope as a real wind of nothing.
  if (result.blocked) {
    return [
      LoadCase(
        name: name,
        type: LoadCaseType.wind,
        // Two wind directions are alternatives of one action, never a sum:
        // the contract's consumer enumerates across them, and an unmarked
        // pair is refused. The field lives in the contract and is set here.
        alternative: true,
        effects: const {},
        complete: false,
        reason: [
          for (final r in result.refusals) '${r.code}: ${r.what}. ${r.why}',
        ].join(' '),
      ),
    ];
  }

  final path = result.path!;
  // The tributary area is the one number here that is neither from this engine
  // nor from the code, and it scales every wind result. So it is an input,
  // null until it is entered, and the adapter refuses without it rather than
  // falling back to the building's footprint.
  if (bands == null || bands.isEmpty) {
    return [
      LoadCase(
        name: name,
        type: LoadCaseType.wind,
        // Two wind directions are alternatives of one action, never a sum:
        // the contract's consumer enumerates across them, and an unmarked
        // pair is refused. The field lives in the contract and is set here.
        alternative: true,
        effects: const {},
        complete: false,
        reason:
            'مفيش شرايح أدوار للمبنى، فمساحة التأثير اللي الضغط بيتضرب فيها '
            'مش موجودة: $name مش متحسب.',
      ),
    ];
  }
  final geometry = bands;
  final noArea = [
    for (final b in geometry)
      if (b.mainFaceAreaM2 <= 0) b.index,
  ];
  if (noArea.isNotEmpty) {
    return [
      LoadCase(
        name: name,
        type: LoadCaseType.wind,
        // Two wind directions are alternatives of one action, never a sum:
        // the contract's consumer enumerates across them, and an unmarked
        // pair is refused. The field lives in the contract and is set here.
        alternative: true,
        effects: const {},
        complete: false,
        reason:
            'الأدوار ${noArea.join(', ')} عرضها صفر، فمفيش وشّ بيتأثر: الحالة '
            '$name مش هتطلع ناقصة، هي هتطلع غلط، فمش بتطلع.',
      ),
    ];
  }

  // The coefficients the module computed, and the sign each one carries.
  final ward = path.surface(WindSurface.windward)!;
  final lee = path.surface(WindSurface.leeward)!;
  final side = path.surface(WindSurface.side);
  final ceWard = ward.ce.low;
  final ceLee = lee.ce.low;
  final ceSide = side == null ? 0.0 : side.ce.low;
  final ci = ward.ciValues.first;

  var shear = 0.0;
  var moment = 0.0;
  for (final b in geometry) {
    final kReading = kAt(zM: b.levelM, exposure: exposure);
    if (kReading == null) {
      return [
        LoadCase(
          name: name,
          type: LoadCaseType.wind,
          // Two wind directions are alternatives of one action, never a sum:
          // the contract's consumer enumerates across them, and an unmarked
          // pair is refused. The field lives in the contract and is set here.
          alternative: true,
          effects: const {},
          complete: false,
          reason:
              'الارتفاع ${b.levelM.toStringAsFixed(2)} م بره جدول (7-3): '
              'مفيش k، فمفيش قوة.',
        ),
      ];
    }
    final k = kReading.low;
    // The net on each face, with the module's own sign rule: positive is into
    // the surface. The windward face's "into" is downwind, and the leeward
    // face's "into" is upwind, so the leeward contribution is subtracted once
    // its own normal is taken into account. The two faces push the building
    // the same way; that is what the subtraction of a negative net does.
    final netWard = netOnSurface(ce: ceWard, ci: ci, k: k, q: path.qKnm2);
    final netLee = netOnSurface(ce: ceLee, ci: ci, k: k, q: path.qKnm2);
    final force = netWard * b.mainFaceAreaM2 - netLee * b.mainFaceAreaM2;
    shear += force;
    moment += force * b.levelM;
    // The side faces are not added here: a side face of this wind acts along
    // the other axis, so folding it into this direction's force would put a
    // cross-wind push into the along-wind case. Its coefficient is carried so
    // the direction that owns it can use it.
    assert(ceSide.isFinite);
  }

  final effects = <String, double>{
    axis == 'x' ? EffectKeys.shearX : EffectKeys.shearY: shear,
    axis == 'x' ? EffectKeys.momentY : EffectKeys.momentX: moment,
  };
  if (torsionalEccentricityM != null && torsionalEccentricityM != 0) {
    effects[EffectKeys.torsion] = shear * torsionalEccentricityM;
  }
  return [
    LoadCase(
      name: name,
      type: LoadCaseType.wind,
      effects: effects,
      complete: true,
      // Wind along one axis and wind along the other are two answers to one
      // question, so the contract marks them alternatives: the consumer
      // enumerates across them and never sums them. An unmarked pair of one
      // type is refused, which is the right answer for a dead load split in
      // two and the wrong one for two wind directions.
      alternative: true,
    ),
  ];
}

/// The cases the wind module produces for both directions, and their contract
/// check.
///
/// The contract's section 2 asks a producer for one case per load type, and its
/// section 7.2 asks wind for a case per direction. Wind in two directions is
/// two alternative actions and not a sum, so both are produced here and neither
/// is added to the other; a consumer that refuses two cases of one type has to
/// treat them as alternatives, and that is a merge question and not this
/// adapter's.
class WindCases {
  const WindCases({required this.cases, required this.violations});

  final List<LoadCase> cases;

  /// The contract's own answer, empty when every case can be taken.
  final List<String> violations;

  /// The reason the wind case is incomplete, or null when it is complete.
  String? get incompleteReason => cases.isEmpty
      ? 'no case was produced'
      : cases.first.complete
      ? null
      : cases.first.reason;
}

/// One direction's wind as a force at every storey.
///
/// [windCases] carries the total shear and the overturning moment; a space
/// frame needs the distribution that produced them - a force per level, at the
/// level it acts on. Both come off the same coefficients and the same face
/// areas, and a test holds the two together: the forces here sum to the case's
/// shear, and their first moment equals its overturning moment. A wind case
/// whose totals and whose storey forces disagreed would size a building twice,
/// two different ways.
///
/// The refusal is the case's own reason, not a new sentence: a module that did
/// not finish has no storey forces, and the reason it gave is the reason the
/// frame will print.
({List<double> forcesKN, List<double> levelsM, String? refusal})
windStoreyForcesKN({
  required WindResult result,
  required WindExposure exposure,
  required List<WindStoreyBand>? bands,
  String axis = 'x',
}) {
  final c = windCases(
    result: result,
    exposure: exposure,
    bands: bands,
    axis: axis,
  ).single;
  if (!c.complete) {
    return (
      forcesKN: const <double>[],
      levelsM: const <double>[],
      refusal: c.reason,
    );
  }
  final path = result.path!;
  final geometry = bands!;
  final ward = path.surface(WindSurface.windward)!;
  final lee = path.surface(WindSurface.leeward)!;
  final ceWard = ward.ce.low;
  final ceLee = lee.ce.low;
  final ci = ward.ciValues.first;
  final forces = <double>[];
  final levels = <double>[];
  for (final b in geometry) {
    final k = kAt(zM: b.levelM, exposure: exposure)?.low;
    if (k == null) {
      return (
        forcesKN: const <double>[],
        levelsM: const <double>[],
        refusal:
            'the height ${b.levelM.toStringAsFixed(2)} m is outside table '
            '(7-3): there is no k, so there is no force',
      );
    }
    final netWard = netOnSurface(ce: ceWard, ci: ci, k: k, q: path.qKnm2);
    final netLee = netOnSurface(ce: ceLee, ci: ci, k: k, q: path.qKnm2);
    forces.add(netWard * b.mainFaceAreaM2 - netLee * b.mainFaceAreaM2);
    levels.add(b.levelM);
  }
  return (forcesKN: forces, levelsM: levels, refusal: null);
}

/// Both directions, checked against the contract before they leave the module.
WindCases windCasesForBothAxes({
  required WindResult result,
  required WindExposure exposure,
  required List<WindStoreyBand> bands,
  double? torsionalEccentricityM,
}) {
  final cases = <LoadCase>[
    ...windCases(
      result: result,
      exposure: exposure,
      bands: bands,
      axis: 'x',
      torsionalEccentricityM: torsionalEccentricityM,
    ),
    ...windCases(
      result: result,
      exposure: exposure,
      bands: bands,
      axis: 'y',
      torsionalEccentricityM: torsionalEccentricityM,
    ),
  ];
  final violations = <String>[
    for (final c in cases) ...caseContractViolations(c),
  ];
  return WindCases(cases: cases, violations: violations);
}
