// The a_g field is an input, not a decoration.
//
// A page that offers a_g, accepts a number and then computes from the city
// table is worse than one with no field: the engineer sees his number on the
// screen and the answer under it is somebody else's. These tests hold the
// engine to the typed value, and to saying out loud where it disagrees with
// the table.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/seismic_engine.dart';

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
  test('the table value is used when nobody typed one', () {
    final r = SeismicActions.run(_cairo());
    expect(r.values, isNotNull);
    expect(r.values!.agG, closeTo(0.15, 1e-9));
  });

  test('a typed a_g wins over the city table', () {
    final r = SeismicActions.run(_cairo(agG: 0.60));
    expect(r.values, isNotNull);
    expect(r.values!.agG, closeTo(0.60, 1e-9));
  });

  test('and the base shear follows it, so the number is not decorative', () {
    final table = SeismicActions.run(_cairo()).values!.baseShearKN;
    final typed = SeismicActions.run(_cairo(agG: 0.60)).values!.baseShearKN;
    expect(typed, greaterThan(table));
  });

  test('a typed value that disagrees with the table says both', () {
    final r = SeismicActions.run(_cairo(agG: 0.60));
    final note = r.notes.join('\n');
    // The sentence is English in the engine with its Arabic in the dictionary,
    // and both numbers ride on their own line, each with the source it came
    // from. Neither statement was dropped to get the sentence out of the engine.
    final sentence = r.notes.firstWhere(
      (n) => n.contains('prints a different value'),
      orElse: () => '',
    );
    expect(sentence, isNotEmpty, reason: note);
    expect(docArabicOf(sentence), contains('a_g المكتوبة'));
    expect(note, contains('a_g typed = 0.6000 g'));
    expect(note, contains('table (8-2-a) p.116 = 0.1500 g'));
    expect(note, contains('القاهرة'));
  });
}
