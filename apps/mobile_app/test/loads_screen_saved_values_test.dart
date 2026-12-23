import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/project_store.dart';

// The Loads screen took numbers and kept none of them: it opened on the
// workbook's values every time and wrote nothing back. His slab thickness and
// his loads are the inputs every design downstream uses, so they have to
// survive leaving the screen and reopening the app.
void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-loads');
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

  Finder fieldWithText(String t) => find.byWidgetPredicate(
    (w) => w is TextField && w.controller?.text == t,
    description: 'a field showing "$t"',
  );

  Future<void> openLoads(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LoadsScreen()));
    await tester.pump();
  }

  testWidgets('the Loads screen opens on the project\'s loads', (tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'أحمال',
        xSpans: const [5],
        ySpans: const [6],
        floors: 5,
        storeyHeightM: 3.1,
        designLoadKnm2: 12.853,
      );
      // A slab thickness that is not the workbook's, so nothing passes by
      // coincidence.
      AppState.instance.setLoad('tSlab', 250);
      AppState.instance.setLoad('live', 3.5);
      await AppState.instance.flush();
    });

    await openLoads(tester);

    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(texts, contains('250'), reason: 'his slab thickness: $texts');
    expect(texts, contains('3.5'), reason: 'his live load: $texts');
    expect(
      texts,
      isNot(contains(referenceInputs['tSlab']!.toStringAsFixed(0))),
      reason: 'the workbook value must not stand where his is',
    );
  });

  testWidgets('a load he types survives the screen being closed and reopened', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'أحمال ٢',
        xSpans: const [5],
        ySpans: const [6],
        floors: 5,
        storeyHeightM: 3.1,
        designLoadKnm2: 12.853,
      );
      AppState.instance.setLoad('tSlab', 250);
      await AppState.instance.flush();
    });

    await openLoads(tester);
    await tester.enterText(fieldWithText('250'), '275');
    await tester.pump();
    expect(AppState.instance.number('loads', 'tSlab', 0), 275);

    // Close and reopen the screen: a new State, controllers rebuilt from the
    // project.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await openLoads(tester);

    expect(
      fieldWithText('275'),
      findsOneWidget,
      reason: 'the typed value must be on the reopened screen',
    );

    // And it is on disk, not only in memory. The write is real file I/O, and
    // the debounce that starts it runs on the test's fake clock, so the test
    // polls the folder from the real zone instead of awaiting a flush future
    // that the fake clock owns: awaiting that one hangs forever, which is what
    // "did not complete" was.
    List<Project>? stored;
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (DateTime.now().isBefore(deadline)) {
      stored = await tester.runAsync(() => AppState.instance.store.list());
      final hit = stored!
          .where((p) => p.name == 'أحمال ٢')
          .where((p) => p.number('loads', 'tSlab', 0) == 275)
          .toList();
      if (hit.isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    final p = stored!.firstWhere((p) => p.name == 'أحمال ٢');
    expect(p.number('loads', 'tSlab', 0), 275);
  });
}
