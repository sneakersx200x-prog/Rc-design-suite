// The seismic inputs the project holds.
//
// The page keeps its own state while it is open, and writes the whole input
// into the project on every change, as one blob. Two things follow from that:
// the page opens again on the numbers the engineer left it with, and the
// report set can print the seismic sheet without the page being open - a design
// that only exists on the screen cannot leave the phone.
//
// A blob, not twenty keys: the input is one object, and a reader of the project
// file should see it as one. Nothing here computes; it encodes and decodes.

import 'dart:convert';

import 'seismic_engine.dart';

/// The module name in the project file.
const String kSeismicModule = 'seismic';

/// The one key the input is stored under.
const String kSeismicInputKey = 'input';

T? _enumOf<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) return null;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

double? _d(Object? v) => v is num ? v.toDouble() : null;
bool? _b(Object? v) => v is bool ? v : null;
String? _s(Object? v) => v is String && v.isNotEmpty ? v : null;

/// The input as the project stores it.
String encodeSeismicInput(SeismicInput i) => jsonEncode({
  'place': i.place,
  'ag': i.agG,
  'type': i.spectralType?.name,
  'coast': i.nearMediterraneanCoast,
  'safaga': i.southOfSafagaWithin40Km,
  'soil': i.soil?.name,
  'importance': i.importance?.name,
  'use': i.use?.name,
  'system': i.system?.name,
  'ductility': i.ductility?.name,
  'flatSlab': i.flatSlabInSystem,
  'storeys': [
    for (final s in i.storeys) [s.heightM, s.deadKN, s.liveKN, s.elasticDriftM],
  ],
  'planL': i.planLengthM,
  'planB': i.planWidthM,
  'regularPlan': i.regularInPlan,
  'regularElevation': i.regularInElevation,
  'periodSource': i.periodSource.name,
  'analysisPeriod': i.analysisPeriodS,
  'massRatio': i.participatingMassRatio,
  'baseIsolated': i.baseIsolated,
  'friction': i.frictionCoefficient,
  'reqOverturning': i.requiredOverturningFactor,
  'reqSliding': i.requiredSlidingFactor,
  'driftFixed': i.driftLimitFixedElements,
});

/// The input back, or null when the project holds none - or holds one whose
/// period source was never chosen, because then there is no T1 to print and a
/// sheet without T1 is not a seismic design.
SeismicInput? decodeSeismicInput(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  Map<String, dynamic> m;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    m = Map<String, dynamic>.from(decoded);
  } catch (_) {
    return null;
  }
  final period = _enumOf(PeriodSource.values, m['periodSource']);
  if (period == null) return null;
  return SeismicInput(
    place: _s(m['place']),
    agG: _d(m['ag']),
    spectralType: _enumOf(SpectralType.values, m['type']),
    nearMediterraneanCoast: _b(m['coast']) ?? false,
    southOfSafagaWithin40Km: _b(m['safaga']) ?? false,
    soil: _enumOf(SoilClass.values, m['soil']),
    importance: _enumOf(ImportanceGroup.values, m['importance']),
    use: _enumOf(BuildingUse.values, m['use']),
    system: _enumOf(StructuralSystem.values, m['system']),
    ductility: _enumOf(DuctilityLevel.values, m['ductility']),
    flatSlabInSystem: _b(m['flatSlab']) ?? false,
    storeys: [
      for (final row in (m['storeys'] as List? ?? const []))
        if (row is List && row.length >= 3)
          SeismicStorey(
            heightM: _d(row[0]) ?? 0,
            deadKN: _d(row[1]) ?? 0,
            liveKN: _d(row[2]) ?? 0,
            elasticDriftM: row.length > 3 ? _d(row[3]) : null,
          ),
    ],
    planLengthM: _d(m['planL']),
    planWidthM: _d(m['planB']),
    regularInPlan: _b(m['regularPlan']),
    regularInElevation: _b(m['regularElevation']),
    periodSource: period,
    analysisPeriodS: _d(m['analysisPeriod']),
    participatingMassRatio: _d(m['massRatio']),
    baseIsolated: _b(m['baseIsolated']) ?? false,
    frictionCoefficient: _d(m['friction']),
    requiredOverturningFactor: _d(m['reqOverturning']),
    requiredSlidingFactor: _d(m['reqSliding']),
    driftLimitFixedElements: _b(m['driftFixed']) ?? false,
  );
}
