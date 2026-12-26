import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

// "Reopen the app" is "build PlanScreen again". That is the whole bug he hit:
// the screen opened on hard-coded numbers, never read the project, and the next
// keystroke wrote the demo grid back over what he had saved. This test opens
// the screen on a project whose numbers are deliberately unlike the demo's, so
// nothing here can pass by coincidence.
//
// Demo grid for reference, and what must NOT appear once a project is saved:
// bays 5 / 5 / 5, depths 6 / 6, five floors, storey 3.1.

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-plan');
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

  // The field showing exactly this text. Every saved value below is unique, so
  // this finds one field rather than a family of them.
  Finder fieldWithText(String t) => find.byWidgetPredicate(
    (w) => w is TextField && w.controller?.text == t,
    description: 'a field showing "$t"',
  );

  List<String> fieldTexts(WidgetTester tester) => tester
      .widgetList<TextField>(find.byType(TextField))
      .map((f) => f.controller?.text ?? '')
      .toList();

  Future<void> openPlanScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PlanScreen()));
    await tester.pump();
    // The drawing comes first on the PLAN tab now, so the grid's fields are
    // below the fold and a lazy list does not build them. The walk scrolls to
    // them, which is what a reader does.
    await tester.scrollUntilVisible(
      find.text('THE GRID'),
      300,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
    await tester.pump();
  }

  Future<void> saveHisBuilding() async {
    await AppState.instance.ensureLoaded();
    await AppState.instance.createProject(
      name: 'مشروع الأرقام',
      xSpans: const [4.00, 6.50, 5.25],
      ySpans: const [7.00, 5.50],
      floors: 6,
      storeyHeightM: 3.20,
    );
    await AppState.instance.flush();
  }

  const saved = ['4', '6.5', '5.25', '7', '5.5', '6', '3.2'];

  testWidgets('the screen opens on the saved project, not on the demo grid', (
    tester,
  ) async {
    // Real file I/O inside testWidgets runs in the fake-async zone and never
    // completes there; runAsync is what makes the store a real store.
    await tester.runAsync(saveHisBuilding);
    await openPlanScreen(tester);

    for (final t in saved) {
      expect(
        fieldWithText(t),
        findsOneWidget,
        reason:
            'a saved value must be on screen: "$t" in ${fieldTexts(tester)}',
      );
    }
    // None of the demo's numbers may stand where his are.
    for (final demo in ['3.1', '5']) {
      expect(
        fieldWithText(demo),
        findsNothing,
        reason:
            'the demo value "$demo" must not be on screen: '
            '${fieldTexts(tester)}',
      );
    }
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('an edit survives a rebuild of the screen, and the rest stay', (
    tester,
  ) async {
    // Real file I/O inside testWidgets runs in the fake-async zone and never
    // completes there; runAsync is what makes the store a real store.
    await tester.runAsync(saveHisBuilding);
    await openPlanScreen(tester);

    await tester.enterText(fieldWithText('4'), '9');
    await tester.pump();
    expect(
      AppState.instance.model.xSpans.first,
      9.0,
      reason: 'the keystroke reaches the project',
    );

    // Close the screen and open it again: a new State, new controllers.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await openPlanScreen(tester);

    expect(
      fieldWithText('9'),
      findsOneWidget,
      reason: fieldTexts(tester).join(','),
    );
    for (final t in ['6.5', '5.25', '7', '5.5', '6', '3.2']) {
      expect(
        fieldWithText(t),
        findsOneWidget,
        reason:
            'the untouched value "$t" must be unchanged: '
            '${fieldTexts(tester)}',
      );
    }
  });

  testWidgets('a keystroke writes no default over a stored value', (
    tester,
  ) async {
    // Real file I/O inside testWidgets runs in the fake-async zone and never
    // completes there; runAsync is what makes the store a real store.
    await tester.runAsync(saveHisBuilding);
    await openPlanScreen(tester);

    // One keystroke on one field, then read the project: no stored span may
    // have been replaced by a default.
    await tester.enterText(fieldWithText('3.2'), '3.25');
    await tester.pump();

    final m = AppState.instance.model;
    expect(m.xSpans, [4.0, 6.5, 5.25]);
    expect(m.ySpans, [7.0, 5.5]);
    expect(m.floors, 6);
    expect(m.storeyHeightM, 3.25);
    await tester.pump(const Duration(milliseconds: 500));
    for (final c in const [5.0, 6.0, 3.1]) {
      expect(
        [...m.xSpans, ...m.ySpans, m.storeyHeightM],
        isNot(contains(c)),
        reason: 'no default value may land in the project',
      );
    }
  });
}
