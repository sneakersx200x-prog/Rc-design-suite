import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/schedule_engine.dart';

// The schedule is built from designs the app already made, so the test is about
// the things that can go wrong in a schedule rather than about the engineering:
// a row for every line, a bar count that actually carries the required area, a
// total that is the sum of its rows, and the sentence that says what the lengths
// leave out.

void main() {
  test('one row per beam line, with bars that carry the area required', () {
    final model = BuildingModel();
    final schedule = scheduleForModel(model);
    expect(schedule.rows.length, model.beamLines.length);
    for (final row in schedule.rows) {
      expect(row.mark, isNotEmpty);
      expect(row.section, contains('×'));
      expect(row.bottomBars, matches(RegExp(r'^\d+ T\d+$')));
      expect(row.topBars, matches(RegExp(r'^\d+ T\d+$')));
      expect(row.stirrups, startsWith('T'));
      expect(row.steelKg, greaterThan(0));
    }
  });

  test('the total is the sum of its rows, in kg and in tonnes', () {
    final schedule = scheduleForModel(BuildingModel());
    final sum = schedule.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(schedule.steelKg, closeTo(sum, 1e-9));
    expect(schedule.steelTonnes, closeTo(sum / 1000, 1e-9));
  });

  test(
    'no row prints a short or sufficient verdict while the clause is open',
    () {
      final schedule = scheduleForModel(BuildingModel());
      for (final r in schedule.rows) {
        expect(r.anchorage, contains('verdict pending the clause'));
        expect(r.anchorage, isNot(contains('قصير')));
        expect(r.anchorage, isNot(contains('كافٍ')));
        // The words say what the zero means, so the row cannot be read as a
        // measurement that came out at zero.
        expect(r.anchorage, contains('stops at the support'));
        expect(r.anchorage, contains('no anchorage past its face'));
        expect(r.anchorage, isNot(contains('available 0')));
      }
    },
  );

  test('the note says what the lengths and the total leave out', () {
    final schedule = scheduleForModel(BuildingModel());
    expect(schedule.note, contains('Ld is transcribed'));
    expect(schedule.note, contains('verdict is pending the clause'));
    expect(schedule.note, contains('main bars only'));
  });
}
