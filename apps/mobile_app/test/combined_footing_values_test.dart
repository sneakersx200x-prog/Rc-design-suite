// The combined footing is sized on the soil report's pressure and designed in
// the project's grades.
//
// q_all was 200 kN/m² in the input's own defaults and no construction site
// passed a project value, so every combined footing the app has drawn was a
// footing on 200 kPa. It is a drawn element: an assumed capacity there is an
// assumption a man builds from.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/combined_footing_engine.dart';

void main() {
  group('the footing has no soil and no grades of its own', () {
    test('the default input carries none of the three', () {
      const i = CombinedFootingInput();
      expect(i.qAllKnm2, isNull);
      expect(i.fcu, isNull);
      expect(i.fy, isNull);
      expect(i.missing, hasLength(3));
    });

    test('no pressure means no design object at all', () {
      expect(
        CombinedFootingDesign.tryFrom(const CombinedFootingInput()),
        isNull,
      );
      expect(
        CombinedFootingDesign.tryFrom(
          const CombinedFootingInput(fcu: 30, fy: 400),
        ),
        isNull,
        reason: 'the grades alone do not size a footing',
      );
    });

    test('the pressure it is given is the pressure it is sized on', () {
      final at200 = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      )!;
      final at150 = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 150, fcu: 30, fy: 400),
      )!;
      // A lower allowable needs a bigger base for the same load.
      expect(at150.requiredLengthMm, greaterThan(at200.requiredLengthMm));
      // Both are sized until the pressure fits, so both land just under 1.
      expect(at150.utilisation, lessThanOrEqualTo(1.0));
      expect(at200.utilisation, lessThanOrEqualTo(1.0));
    });

    test('the grades it is given are the grades it computes in', () {
      final at30 = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      )!;
      final at40 = CombinedFootingDesign.tryFrom(
        const CombinedFootingInput(qAllKnm2: 200, fcu: 40, fy: 400),
      )!;
      expect(at40.qcupANmm2, greaterThan(at30.qcupANmm2));
    });

    test('a footing the project set but gave no values for is refused', () {
      // The refusal is built from l10n in the interface language, so the
      // language is set before the sentence is read, and the same facts are
      // read again in English.
      AppState.instance.setLanguage('ar');
      final row = noCombinedFootingValuesSchedule(const CombinedFootingInput());
      expect(row.rows, hasLength(1));
      expect(row.rows.single.cannotCount, contains('مش مدخلة'));
      expect(row.rows.single.cannotCount, contains('قدرة التحمّل'));
      AppState.instance.setLanguage('en');
      final english = noCombinedFootingValuesSchedule(
        const CombinedFootingInput(),
      );
      expect(english.rows.single.cannotCount, contains('Not entered:'));
      expect(english.rows.single.cannotCount, contains('قدرة التحمّل'));
      AppState.instance.setLanguage('en');
    });
  });
}
