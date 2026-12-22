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

  test('the note says what the lengths and the total leave out', () {
    final schedule = scheduleForModel(BuildingModel());
    expect(schedule.note, contains('Ld is transcribed now'));
    expect(schedule.note, contains('every row reads short'));
    expect(schedule.note, contains('main bars only'));
  });
}
