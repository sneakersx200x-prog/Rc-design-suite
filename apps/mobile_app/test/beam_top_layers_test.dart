import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';
import 'schedule_materials_fixture.dart';

import 'package:astruct/bar_schedule.dart';
import 'package:astruct/schedule_engine.dart';

// The top zone, counted across both groups. The row used to test each group on
// its own, so 4 T12 and 2 T16 each "fitted one line" and the row printed one
// layer while the support carries six bars. The count that matters is the count
// in the zone, and the row now says it.

void main() {
  // The two grades are the project's: a beam with no f_cu and f_y is not
  // designed at all, so the schedule is empty and there is no row to read.
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  test('every beam row prints the layers its top zone needs', () {
    for (final e in {
      'demo': BuildingModel(),
      'his building': hisProject().model,
    }.entries) {
      final s = scheduleForModel(e.value);
      expect(s.rows.length, 7);
      for (final r in s.rows) {
        final where = '${e.key} ${r.mark}';
        // The need, recomputed from the bars the row itself prints. The count
        // that matters is the count in the zone, both groups together, and the
        // row has to say that count in the number the drawing reads, in the
        // string and in the note.
        //
        // This used to assert a constant two layers, which was true while every
        // line carried four T12 continuous plus two T16: six bars, two lines in
        // a 250 web. The redistribution and the minimum-steel change left X1
        // and X3 at three T12, five bars fit one line in the 250 web, and the
        // constant then failed a row that was right. The need is the zone's, so
        // it is read from the zone and not from a number that was true once.
        final groups = [
          for (final m in RegExp(
            r'(\d+) T(\d+) (?:cont|extra)',
          ).allMatches(r.topBars))
            (int.parse(m.group(1)!), double.parse(m.group(2)!)),
        ];
        expect(groups, isNotEmpty, reason: '$where: ${r.topBars}');
        final need = layersInWeb(
          widthMm: double.parse(r.section.split('×').first),
          coverMm: 25,
          stirrupMm: hisBeamStirrupMm,
          groups: groups,
        );
        expect(r.topLayers, need, reason: '$where: ${r.topBars}');
        if (need > 1) {
          expect(r.topBars, endsWith(', $need layers'), reason: where);
          expect(r.status, contains('need $need layers'), reason: where);
          expect(r.status, contains('top bars'), reason: where);
        } else {
          // One layer is the silent case: the row says nothing it does not need
          // to, and a note claiming layers would be the old defect backwards.
          expect(r.topBars, isNot(contains('layers')), reason: where);
          expect(r.status, isNot(contains('layers')), reason: where);
        }
      }
    }
  });

  test('the layer count is the zone count, not a group count', () {
    // The same eight bars in a 400 web fit one line: 400 less two covers less
    // two links is 334 mm, and eight bars at 41 mm pitch need 303.
    expect(
      layersInWeb(
        widthMm: 400,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0), (3, 16.0)],
      ),
      1,
    );
    // In the 250 web they do not.
    expect(
      layersInWeb(
        widthMm: 250,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0), (3, 16.0)],
      ),
      2,
    );
    // One group on its own, the case the old note covered.
    expect(
      layersInWeb(
        widthMm: 250,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0)],
      ),
      1,
    );
  });

  test('the row weights on his model, held to the gram', () {
    // Printing an arrangement must not design anything, so the row weights are
    // held here, to the gram.
    //
    // They moved when the minimum steel stopped taking the mild percentage
    // regardless of the grade. cl 4-2-1-2-ج gives 0.25 per cent of A_c for mild
    // and 0.15 for deformed at f_cu 30; his project is fy 400, so the floor is
    // 0.15 per cent, and on all seven lines it now sits below the moment's
    // steel - 352 against 509 on X1, 506 against 608 on Y2 - where at 0.25 it
    // was binding on X2, Y1 and Y4. The T's concrete area only ever reached
    // these rows through that percentage floor, so with the floor no longer
    // binding the flange stops moving the schedule; it still sets the flexure,
    // which is computed on the flange width.
    // The weights below are hand sums, and each one is the row's own three
    // groups at kg/m = area x 7.85 - T12 0.8878, T16 1.5783 - over the length
    // the row uses: the bottom and the continuous bars over the longest span,
    // the extra bars over 0.6 of it, all of it times the span count.
    //   X1, 3 spans of 5 m:
    //     4 x 5 x 1.5783 = 31.566, 3 x 5 x 0.8878 = 13.317,
    //     2 x 3 x 1.5783 = 9.470; 54.353 x 3 = 163.059.
    //   X2 carries one more T12 continuous, +13.317: 176.376.
    //   Y1, 2 spans of 6 m, the extra over 3.6 m:
    //     4 x 6 x 1.5783 = 37.879, 5 x 6 x 0.8878 = 26.634,
    //     2 x 3.6 x 1.5783 = 11.364; 75.877 x 2 = 151.754.
    //   Y2 and Y3 carry a third T16 extra, +5.682: 163.118.
    // They are not the same number per line any more, because the lines no
    // longer carry the same bars: X1 and X3 are 250x450 with three T12
    // continuous, X2 is 250x500 with four. The old expectation was one number
    // for all three X lines, which is what a stale golden looks like.
    final demo = scheduleForModel(BuildingModel());
    final byMark = {for (final r in demo.rows) r.mark: r.steelKg};
    for (final mark in ['X1', 'X3']) {
      expect(byMark[mark], closeTo(163.058, 0.001), reason: mark);
    }
    expect(byMark['X2'], closeTo(176.375, 0.001), reason: 'X2');
    for (final mark in ['Y1', 'Y4']) {
      expect(byMark[mark], closeTo(151.753, 0.001), reason: mark);
    }
    for (final mark in ['Y2', 'Y3']) {
      expect(byMark[mark], closeTo(163.117, 0.001), reason: mark);
    }
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1132.232, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1132.232, 0.001));
  });
}
