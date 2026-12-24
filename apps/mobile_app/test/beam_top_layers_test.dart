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

  test('the steel is the section the flange gives, not the rectangle', () {
    // Printing an arrangement must not design anything, so the row weights are
    // held here, to the gram. They moved once, and not because of the
    // arrangement: the section is a T only when the flange thickness says so
    // (cl 6-3-1-9 (4), printed p.6-39 - a flange thinner than half the web is
    // not a T beam). The model's slab is 140 mm against a 250 mm web, so the
    // flange counts, and the minimum steel of cl 4-2-1-2-4-c is taken on the
    // T's concrete area rather than on the web rectangle. The proof that this
    // is the whole of the change: drop the flange (a slab thickness of 0) and
    // the same run prints 152.700 and 1034.8113 exactly - the old numbers.
    final demo = scheduleForModel(BuildingModel());
    final byMark = {for (final r in demo.rows) r.mark: r.steelKg};
    for (final mark in ['X1', 'X3']) {
      expect(byMark[mark], closeTo(166.017, 0.001), reason: mark);
    }
    expect(byMark['X2'], closeTo(179.334, 0.001), reason: 'X2');
    for (final mark in ['Y1', 'Y4']) {
      expect(byMark[mark], closeTo(154.831, 0.001), reason: mark);
    }
    for (final mark in ['Y2', 'Y3']) {
      // Y2 and Y3 are the two lines that carry seven T12 in their top zone.
      // The continuous group's cap was six, the count that fits one layer in a
      // 250 web, so nothing fit and the row printed "0 T0 cont + 7 T16 extra";
      // the cap is eight now, the same as the bottom and the extra groups take,
      // and the row carries 7 T12 continuous. The steel that comes out is the
      // same bars in the same zone at a smaller diameter, which is why the
      // weight moved from 155.305 to 184.424 rather than the section changing.
      expect(byMark[mark], closeTo(184.424, 0.001), reason: mark);
    }
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1189.8792, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1189.8792, 0.001));
  });
}
