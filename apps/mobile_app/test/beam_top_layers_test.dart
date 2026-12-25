import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';
import 'schedule_materials_fixture.dart';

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
        // 250 web, 25 cover, T10 links, 6 or 8 top bars of 12 and 16: two
        // layers, and the row says so in the string and in the note.
        expect(r.topLayers, 2, reason: '$where: ${r.topBars}');
        expect(r.topBars, endsWith(', 2 layers'), reason: where);
        expect(r.status, contains('need 2 layers'), reason: where);
        expect(r.status, contains('top bars'), reason: where);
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
    // regardless of the grade. cl 4-2-1-2-ح gives 0.25 per cent of A_c for mild
    // and 0.15 for deformed at f_cu 30; his project is fy 400, so the floor is
    // 0.15 per cent, and on all seven lines it now sits below the moment's
    // steel - 352 against 509 on X1, 506 against 608 on Y2 - where at 0.25 it
    // was binding on X2, Y1 and Y4. The T's concrete area only ever reached
    // these rows through that percentage floor, so with the floor no longer
    // binding the flange stops moving the schedule; it still sets the flexure,
    // which is computed on the flange width.
    final demo = scheduleForModel(BuildingModel());
    final byMark = {for (final r in demo.rows) r.mark: r.steelKg};
    for (final mark in ['X1', 'X2', 'X3']) {
      expect(byMark[mark], closeTo(152.700, 0.001), reason: mark);
    }
    for (final mark in ['Y1', 'Y4']) {
      expect(byMark[mark], closeTo(144.178, 0.001), reason: mark);
    }
    for (final mark in ['Y2', 'Y3']) {
      // Y2 and Y3 are the two lines that carry seven T12 in their top zone.
      // The continuous group's cap was six, the count that fits one layer in a
      // 250 web, so nothing fit and the row printed "0 T0 cont + 7 T16 extra";
      // the cap is eight now, the same as the bottom and the extra groups take,
      // and the row carries 7 T12 continuous.
      expect(byMark[mark], closeTo(174.481, 0.001), reason: mark);
    }
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1095.418, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1095.418, 0.001));
  });
}
