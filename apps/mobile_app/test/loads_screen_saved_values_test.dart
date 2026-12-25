import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/loads_screen.dart';
import 'package:astruct/project_store.dart';

// The Loads screen keeps what he types, and it no longer opens on the app's own
// numbers: the seven loads are his, they open empty, and the slab's thickness
// is printed from the model rather than typed here a second time.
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
      );
      // A slab thickness that is not the workbook's, on the model where it now
      // lives, and one load he typed. The other six stay empty.
      AppState.instance.touch('model', 'slabThicknessM', 0.25);
      AppState.instance.setLoad('live', 3.5);
      await AppState.instance.flush();
    });

    await openLoads(tester);

    // The slab's thickness is printed, not a box: the model owns it.
    expect(find.text('250'), findsOneWidget);
    expect(
      fieldWithText('250'),
      findsNothing,
      reason: 'the thickness is not a second input on this screen',
    );
    // His live load is in its box.
    expect(fieldWithText('3.5'), findsOneWidget);
    // And the six he has not entered are empty boxes, not the workbook's
    // values: the screen says which are missing above them.
    final texts = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.controller?.text ?? '')
        .toList();
    expect(
      texts.where((t) => t.isEmpty).length,
      6,
      reason: 'six of the seven are his to enter and are not entered: $texts',
    );
    expect(find.textContaining('No design load yet'), findsOneWidget);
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
      );
      AppState.instance.setLoad('live', 3.5);
      await AppState.instance.flush();
    });

    await openLoads(tester);
    await tester.enterText(fieldWithText('3.5'), '3.75');
    await tester.pump();
    expect(AppState.instance.number('loads', 'live', 0), 3.75);

    // Close and reopen the screen: a new State, controllers rebuilt from the
    // project.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await openLoads(tester);

    expect(
      fieldWithText('3.75'),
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
          .where((p) => p.number('loads', 'live', 0) == 3.75)
          .toList();
      if (hit.isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    final p = stored!.firstWhere((p) => p.name == 'أحمال ٢');
    expect(p.number('loads', 'live', 0), 3.75);
  });

  testWidgets('the seven are his: an empty box leaves no design load', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'أحمال ٣',
        xSpans: const [5],
        ySpans: const [6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      await AppState.instance.flush();
    });
    expect(AppState.instance.loadsResult, isNull);
    expect(
      AppState.instance.loadsInputs.missing.length,
      7,
      reason: 'none of the seven has been entered',
    );

    await openLoads(tester);
    expect(find.text('No design load yet'), findsOneWidget);
    expect(find.textContaining('Floor finishes'), findsWidgets);
  });

  // The proof that the Arabic keyboard works is not that the parser returns a
  // number: it is that a man typing ٣٫٧٥ into the load field ends up with the
  // app designing on 3.75. This goes through the field he touches.
  testWidgets('a load typed on an Arabic keyboard is the load the app uses', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'أحمال ٤',
        xSpans: const [5],
        ySpans: const [6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      AppState.instance.setLoad('live', 3.5);
      await AppState.instance.flush();
    });

    await openLoads(tester);
    // ٣٫٧٥ is three and three quarters, typed with Arabic-Indic digits and the
    // Arabic decimal separator, which is what that keyboard produces.
    await tester.enterText(fieldWithText('3.5'), '٣٫٧٥');
    await tester.pump();
    expect(
      AppState.instance.number('loads', 'live', 0),
      3.75,
      reason: 'the field he types in has to read the digits he types',
    );

    // And a whole number, and one with no decimal separator at all. The field
    // still shows what he typed, not a reformatted number, so this is the
    // Arabic text that is on screen.
    await tester.enterText(fieldWithText('٣٫٧٥'), '١٢٣');
    await tester.pump();
    expect(AppState.instance.number('loads', 'live', 0), 123);

    // The screen debounces the write to disk on the fake clock, so it is fired
    // by pumping and not by awaiting anything: a flush future the fake clock
    // owns never completes, which is what "did not complete" was.
    await tester.pump(const Duration(seconds: 2));
  });
}
