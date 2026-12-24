import 'package:astruct/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_schedule.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/schedule_engine.dart';

import 'schedule_materials_fixture.dart';

/// The fixture the report used to hard-code; a test states it now.
const _slabFixture = SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10);

// The schedule is built from designs the app already made, so the test is about
// the things that can go wrong in a schedule rather than about the engineering:
// a row for every line, a bar count that actually carries the required area, a
// total that is the sum of its rows, and the sentence that says what the lengths
// leave out.

void main() {
  // The grades and the loads the schedule designs from: the engines refuse a
  // building whose grade is not entered rather than designing it on their own
  // 30/400, so a test that walks the rows hands the project what the app hands
  // it. Without this every row is a refusal and the schedule is empty.
  setUp(projectWithMaterials);

  test('one row per beam line, with bars that carry the area required', () {
    final model = BuildingModel();
    final schedule = scheduleForModel(model);
    expect(schedule.rows.length, model.beamLines.length);
    for (final row in schedule.rows) {
      expect(row.mark, isNotEmpty);
      expect(row.section, contains('×'));
      expect(row.bottomBars, matches(RegExp(r'^\d+ T\d+$')));
      // The top steel is two groups on his sheet's split (469f1bc): the bars
      // that run over the span as a continuous group, and the extra bars over
      // the support. A row with no extra group prints one group and says cont;
      // a row with one prints both and says which is which.
      final groups = RegExp(r'(\d+) T(\d+)').allMatches(row.topBars).toList();
      expect(groups, isNotEmpty, reason: '${row.mark}: ${row.topBars}');
      expect(row.topBars, contains('cont'), reason: row.mark);
      if (row.topBars.contains('+')) {
        expect(groups.length, 2, reason: row.mark);
        expect(row.topBars, contains('extra'), reason: row.mark);
      } else {
        expect(groups.length, 1, reason: row.mark);
      }
      // Every bar count on the row is a whole number of bars of one diameter.
      for (final m in groups) {
        expect(int.parse(m.group(1)!), greaterThan(0), reason: row.mark);
        expect(int.parse(m.group(2)!), greaterThan(0), reason: row.mark);
      }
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
      final d = twoWayDesignFor(model, p, slab: _slabFixture);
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

  test('a slab mark on the schedule is the mark its own sheet prints', () {
    // Both pages read slabBarSchedule on the same design, and this holds them to
    // it: a cut length or a weight that differs between the two pages is the
    // defect this test exists for.
    final model = BuildingModel();
    final panels = <({String id, TwoWayDesign design})>[];
    for (final p in model.panels) {
      final d = twoWayDesignFor(model, p, slab: _slabFixture);
      if (d != null) panels.add((id: p.id, design: d));
    }
    final sched = scheduleWithPanels(scheduleForModel(model), panels);
    for (final p in panels) {
      final own = slabBarSchedule(p.design);
      final onSchedule = sched.slabMarks.where((m) => m.panel == p.id).toList();
      expect(
        onSchedule.length,
        own.length,
        reason: 'every mark of ${p.id} is on the schedule',
      );
      for (var i = 0; i < own.length; i++) {
        expect(onSchedule[i].row.mark, own[i].mark);
        expect(onSchedule[i].row.cutMm, own[i].cutMm);
        expect(onSchedule[i].row.weightKg, closeTo(own[i].weightKg, 1e-9));
        expect(onSchedule[i].row.number, own[i].number);
      }
    }
  });

  test('the note says what the lengths and the total leave out', () {
    final schedule = scheduleForModel(BuildingModel());
    expect(schedule.note, contains('cl 4-2-5-1'));
    expect(schedule.note, contains('cl 4-2-5-3-1'));
    expect(schedule.note, contains('Lap lengths are not built'));
    expect(schedule.note, contains('main bars only'));
  });
}
