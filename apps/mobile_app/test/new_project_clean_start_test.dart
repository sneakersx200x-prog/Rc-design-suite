import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/project_store.dart';

// A new project starts clean. The form opens on the demo grid because that is
// the labelled starting point, and it must not open on the building the last
// project holds: inheriting the previous project's numbers is the same
// read-side pattern that made the Model screen lose his work.
void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-newproject');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  testWidgets('a new project does not inherit the last project\'s building', (
    tester,
  ) async {
    // The last project he had open: nothing like the demo grid.
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'المشروع القديم',
        xSpans: const [4.00, 6.50, 5.25],
        ySpans: const [7.00, 5.50],
        floors: 6,
        storeyHeightM: 3.20,
        designLoadKnm2: 12.853,
      );
      await AppState.instance.flush();
    });

    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: NewProjectScreen(store: AppState.instance.store)),
    );
    await tester.pump();

    // Every field shows the starting point, not his last building.
    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(
      texts,
      contains('5, 5, 5'),
      reason: 'the form opens on the demo grid: $texts',
    );
    expect(texts, contains('6, 6'));
    expect(texts, contains('5'));
    expect(texts, contains('3.1'));
    for (final inherited in ['4.00, 6.50, 5.25', '7.00, 5.50', '3.20']) {
      expect(
        texts,
        isNot(contains(inherited)),
        reason: 'inherited "$inherited"',
      );
    }

    // Drive the button itself. The create path does real file I/O, so wall
    // clock has to pass in the real zone, and the fake zone's microtasks are
    // flushed after it: tap, real delay, pump.
    // The form opens with an empty name and requires one.
    await tester.enterText(find.byType(TextField).first, 'مشروع تاني');
    await tester.pump();

    final button = find.text('Create the project');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
    await tester.pump();

    // The button writes the project and then its geometry in two saves. Poll
    // for the finished one instead of guessing how many pumps it takes: on a
    // slower machine the old fixed wait read the first save and saw no grid.
    late List<Project> stored;
    var created = null as Project?;
    for (var i = 0; i < 60 && created == null; i++) {
      stored = (await tester.runAsync(() => AppState.instance.store.list()))!;
      for (final p in stored) {
        if (p.name == 'المشروع القديم') continue;
        if (p.numbers('model', 'xSpans', const []).isNotEmpty) created = p;
      }
      if (created == null) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
    }
    expect(
      created,
      isNotNull,
      reason:
          'the button must create a project with a grid; the list is '
          '${stored.map((p) => p.name).toList()}',
    );
    final made = created!;
    expect(made.numbers('model', 'xSpans', const []), [5, 5, 5]);
    expect(made.numbers('model', 'ySpans', const []), [6, 6]);
    expect(made.number('model', 'floors', 0), 5);
    expect(made.number('model', 'storeyHeightM', 0), 3.1);

    // And the project he had open is still its own self.
    final old = stored.firstWhere((p) => p.name == 'المشروع القديم');
    expect(old.numbers('model', 'xSpans', const []), [4.0, 6.5, 5.25]);
    expect(old.number('model', 'floors', 0), 6);
  });
}
