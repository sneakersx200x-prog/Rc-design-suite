// The cover card, read as what the project has and what it has not.
//
// A cover is a durability and a fire requirement before it is a number. The app
// used to substitute 20/25/25/50 and a 2 h fire period for any project that had
// not entered them, and every element sheet checked against those. The reader
// now names what is missing, and the screens refuse on it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/project_store.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('cover-readiness-test');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('with no project the values are the app\'s own, and it says so', () {
    final r = coverReadinessFromAppState();
    expect(r.demo, isTrue);
    expect(r.complete, isTrue);
    expect(r.unset, isEmpty);
    expect(r.covers.slabMm, 20);
    expect(r.covers.beamMm, 25);
    expect(r.covers.columnMm, 25);
    expect(r.covers.footingMm, 50);
    expect(r.covers.fireHours, 2);
  });

  test('a project that has set them is complete', () {
    AppState.instance.project = Project(name: 'P');
    for (final kv in <String, double>{
      'slab': 25,
      'beam': 30,
      'column': 30,
      'footing': 50,
      'fireHours': 2,
      'slabThickness': 140,
    }.entries) {
      AppState.instance.touch('cover', kv.key, kv.value);
    }
    AppState.instance.touch('cover', 'exposure', 'carbonation');
    AppState.instance.touch('cover', 'aggregate', 'carbonate');
    final r = coverReadinessFromAppState();
    expect(r.demo, isFalse);
    expect(r.complete, isTrue);
    expect(r.covers.slabMm, 25);
    expect(r.covers.beamMm, 30);
  });

  test('a project that has set none of them names every one', () {
    AppState.instance.project = Project(name: 'P');
    final r = coverReadinessFromAppState();
    expect(r.demo, isFalse);
    expect(r.complete, isFalse);
    expect(r.unset, contains('slab cover'));
    expect(r.unset, contains('beam cover'));
    expect(r.unset, contains('column cover'));
    expect(r.unset, contains('footing cover'));
    expect(r.unset, contains('fire period'));
    expect(r.unset, contains('slab thickness'));
    // A guessed exposure or aggregate is a guessed cover requirement.
    expect(r.unset, contains('exposure class'));
    expect(r.unset, contains('aggregate type'));
  });

  test('a zero is not an entry: a cover of 0 mm is a value nobody chose', () {
    AppState.instance.project = Project(name: 'P');
    AppState.instance.touch('cover', 'slab', 0.0);
    final r = coverReadinessFromAppState();
    expect(r.unset, contains('slab cover'));
  });

  testWidgets('the beams screen refuses on a project with no cover card', (
    t,
  ) async {
    AppState.instance.project = Project(name: 'P');
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: BeamsScreen()));
    await t.pumpAndSettle();
    // The strip names the first input and folds the rest behind a tap, so the
    // names are only in the tree once it is open. The finder is the strip's own
    // header, not a line's wording, so a change of wording does not break it.
    final strip = find.textContaining('Not computed');
    if (strip.evaluate().isNotEmpty) {
      await t.tap(strip.first);
      await t.pumpAndSettle();
    }
    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((x) => x.data ?? '')
        .toList();
    // The strip names the values. It is one line of prose and the names are
    // chips under it, so the two are found separately; asking one string to
    // hold both was asking the widget to be a shape it never had.
    expect(texts.any((s) => s.contains('Not computed')), isTrue);
    expect(texts.any((s) => s == 'slab cover'), isTrue);
    // ...and the state chip is the input's, not the design's.
    expect(texts.any((s) => s.contains('INVALID INPUT')), isTrue);
    expect(t.takeException(), isNull);
  });
}
