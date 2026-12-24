// The pile cap is computed in a concrete and a steel, and both are the
// project's.
//
// f_cu 30 and f_y 400 were the input's own defaults and not one of the eight
// call sites passed a project grade, so every cap the app ever designed was a
// C30/400 cap. The capacity goes with sqrt(fcu / gamma_c) and the steel with
// 1/fy. The design object is private and reached through tryFrom, which refuses:
// a rule kept in the constructor cannot be broken by the seventh call site.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/pile_cap_engine.dart';

void main() {
  group('the cap has no grade of its own', () {
    test('the default input carries no grades', () {
      expect(const PileCapInput().fcu, isNull);
      expect(const PileCapInput().fy, isNull);
      // Three, not two: the aggregate size is the project's too, and the
      // engine has no default for it.
      expect(const PileCapInput().missing, hasLength(3));
      expect(
        const PileCapInput().missing,
        contains('the nominal maximum aggregate size'),
      );
    });

    test('no grade means no design object at all', () {
      expect(PileCapDesign.tryFrom(const PileCapInput()), isNull);
      expect(designPileCap(const PileCapInput()), isNull);
    });

    test('the grades it is given are the grades it computes in', () {
      final at30 = PileCapDesign.tryFrom(
        const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
      )!;
      final at40 = PileCapDesign.tryFrom(
        const PileCapInput(fcu: 40, fy: 400, maxAggregateMm: 20),
      )!;
      // The punching capacity is a function of sqrt(fcu / gamma_c).
      expect(
        at40.qCupA / at30.qCupA,
        closeTo(1.1547, 0.01),
        reason: 'sqrt(40/30) on the capacity term',
      );
    });

    test('the steel grade the cap is given is the one it carries', () {
      final d400 = PileCapDesign.tryFrom(
        const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
      )!;
      final d500 = PileCapDesign.tryFrom(
        const PileCapInput(fcu: 30, fy: 500, maxAggregateMm: 20),
      )!;
      // At this geometry the required steel is the clause minimum in both
      // grades, so the bars do not move: a higher f_y is not exploited here,
      // which is the safe direction, and it is the f_cu test above that shows
      // the grade reaching the design.
      expect(d500.i.fy, 500);
      expect(d400.i.fy, 400);
      expect(d500.asRequiredX, d400.asRequiredX);
    });

    test(
      'a cap the project set but gave no grades for is refused, not counted',
      () {
        // The refusal is built from l10n in the interface language, so the
        // language is set before the sentence is read. Asserting the English
        // text instead would pin the defect: he works in Arabic.
        AppState.instance.setLanguage('ar');
        final row = noPileCapGradesSchedule(const PileCapInput());
        expect(row.rows, hasLength(1));
        expect(row.rows.single.cannotCount, contains('مش مدخلة'));
        expect(row.rows.single.cannotCount, contains('f_cu'));
        AppState.instance.setLanguage('en');
        final english = noPileCapGradesSchedule(const PileCapInput());
        expect(english.rows.single.cannotCount, contains('Not entered:'));
        expect(english.rows.single.cannotCount, contains('f_cu'));
        AppState.instance.setLanguage('en');
      },
    );
  });
}
