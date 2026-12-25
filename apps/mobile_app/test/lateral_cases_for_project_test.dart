import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/lateral_cases_for_project.dart';
import 'package:astruct/seismic_engine.dart';

// The join between the seismic module and the space frame.
//
// What it must never do is invent a force: a project with no seismic input, or
// one the module refused, comes back as a named gap. A gap is what stops a
// column being designed on gravity while the project says seismic - a case of
// zeros would enter the envelope as a real seismic action of nothing.
SeismicInput _cairo({double? agG}) => SeismicInput(
  place: 'القاهرة',
  agG: agG,
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: DuctilityLevel.limited,
  storeys: [
    for (var k = 0; k < 6; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: true,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

void main() {
  test('no input is a named gap, not a case of zeros', () {
    final r = seismicLateralCases(null);
    expect(r.cases, isEmpty);
    expect(r.missing, contains('no input saved'));
  });

  test('a complete input gives a case in each direction', () {
    final r = seismicLateralCases(_cairo());
    expect(r.missing, isNull);
    expect(r.cases.length, 2);
    expect(r.cases.map((c) => c.axis), containsAll(['x', 'y']));
    for (final c in r.cases) {
      expect(c.isSeismic, isTrue);
      expect(c.storeyForcesKN.length, 6);
      expect(c.storeyForcesKN.every((f) => f > 0), isTrue);
      // The top storey's force is the largest: the code distributes by z.
      expect(c.storeyForcesKN.last, greaterThan(c.storeyForcesKN.first));
    }
    // The two directions carry the same forces: seismic acts along either, and
    // a column checked in one direction only is a column whose weak axis
    // nobody looked at.
    expect(r.cases[0].storeyForcesKN, r.cases[1].storeyForcesKN);
  });
}
