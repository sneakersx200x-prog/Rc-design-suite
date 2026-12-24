import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/schedule_engine.dart';

// The top zone, counted across both groups. The row used to test each group on
// its own, so 4 T12 and 2 T16 each "fitted one line" and the row printed one
// layer while the support carries six bars. The count that matters is the count
// in the zone, and the row now says it.

void main() {
  // The project's grades, from his sheet (Inputs C27/C28). The app holds no
  // fallback for f_cu and f_y: a beam designed on grades nobody entered is a
  // design for another building, so a test that wants a designed row enters
  // them here.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 400},
      },
    );
  });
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

  test('the arrangement designs nothing: the row weights are the design\'s', () {
    // The weights are the ones the engine's own sections and bars come to, and
    // printing an arrangement must not add a gram to them. They are no longer
    // the old set: the design now runs on the project's grades, so each line is
    // sized from this grid and these loads instead of being drawn at a
    // provisional 700 mm. X1 and X3 come out at 500 mm, X2 deeper, and the Y
    // lines between 650 and 700 - the weights below follow the bars those
    // sections take, and the seven of them add to the total to the gram.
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
      expect(byMark[mark], closeTo(155.305, 0.001), reason: mark);
    }
    // 2 x 166.01726263871763 + 179.33415536374847 + 2 x 154.83107274969174
    // + 2 x 155.30456226880392 = 1131.639950678175.
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1131.639950678175, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1131.639950678175, 0.001));
  });
}
