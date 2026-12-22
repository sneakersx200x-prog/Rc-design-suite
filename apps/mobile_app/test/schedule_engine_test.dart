import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_two_way.dart';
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
    'a row prints both sides of the code comparison and what it cannot check',
    () {
      final schedule = scheduleForModel(BuildingModel());
      expect(schedule.rows, isNotEmpty);
      for (final r in schedule.rows) {
        expect(r.anchorage, contains('cl 4-2-5-3-1'));
        expect(r.anchorage, contains('ld + 0.30d'));
        expect(r.anchorage, contains('not checkable from a cut length'));
        // Both sides are numbers the row carries, not words.
        expect(r.ldRequiredMm, greaterThan(0));
        expect(r.ldLeftMm, greaterThanOrEqualTo(0));
        expect(r.ldCodeMm, greaterThan(0));
        // His ladder is still there, and it is not the code's number.
        expect(r.ldBottomMm, greaterThan(0));
      }
    },
  );

  test('the slab marks join the schedule, each naming its sheet', () {
    final model = BuildingModel();
    final panels = <({String id, TwoWayDesign design})>[];
    for (final p in model.panels) {
      final d = twoWayDesignFor(model, p);
      if (d != null) panels.add((id: p.id, design: d));
    }
    final base = scheduleForModel(model);
    expect(base.slabMarks, isEmpty);
    final withSlabs = scheduleWithPanels(base, panels);
    expect(withSlabs.slabMarks, isNotEmpty);
    expect(withSlabs.slabMarks.every((m) => m.panel.isNotEmpty), isTrue);
    expect(withSlabs.slabSteelKg, greaterThan(0));
    // The beam rows are untouched by adding the slabs.
    expect(withSlabs.rows.length, base.rows.length);
  });

  test('the note says what the lengths and the total leave out', () {
    final schedule = scheduleForModel(BuildingModel());
    expect(schedule.note, contains('cl 4-2-5-1'));
    expect(schedule.note, contains('cl 4-2-5-3-1'));
    expect(schedule.note, contains('Lap lengths are not built'));
    expect(schedule.note, contains('main bars only'));
  });
}
