import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/his_project.dart';
import 'package:astruct/schedule_engine.dart';

// The top zone, counted across both groups. The row used to test each group on
// its own, so 4 T12 and 2 T16 each "fitted one line" and the row printed one
// layer while the support carries six bars. The count that matters is the count
// in the zone, and the row now says it.

void main() {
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

  test('no number moved: the steel is what it was before the arrangement', () {
    // These are the row weights the schedule printed before the arrangement was
    // added, to the gram. Printing an arrangement must not design anything.
    final demo = scheduleForModel(BuildingModel());
    final byMark = {for (final r in demo.rows) r.mark: r.steelKg};
    for (final mark in ['X1', 'X2', 'X3']) {
      expect(byMark[mark], closeTo(152.700, 0.001), reason: mark);
    }
    for (final mark in ['Y1', 'Y2', 'Y3', 'Y4']) {
      expect(byMark[mark], closeTo(144.178, 0.001), reason: mark);
    }
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1034.8113, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1034.8113, 0.001));
  });
}
