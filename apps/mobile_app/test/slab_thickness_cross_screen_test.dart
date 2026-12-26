import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

// The thickness can be changed on two screens. He changed it on one, came back
// to the other, and saw the old number, which reads as "the edit reverted".
// A change made anywhere must reach the screen that is already open.
//
// The number is the model's one thickness now, so both writes below go through
// the one setter the two screens call. The key it lands in moved; what this file
// holds is the notifier, not the key.
void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-slab-sync');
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

  testWidgets('a thickness changed elsewhere reaches the open slab screen', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'بلاطة',
        xSpans: const [5],
        ySpans: const [6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      AppState.instance.setSlabThicknessMm(140.0);
    });

    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pump();

    Finder fieldWithText(String t) => find.byWidgetPredicate(
      (w) => w is TextField && w.controller?.text == t,
      description: 'a field showing "$t"',
    );
    expect(fieldWithText('140'), findsOneWidget, reason: 'starts on 140');

    var fired = 0;
    void probe() => fired++;
    AppState.instance.valueRevision.addListener(probe);
    addTearDown(() => AppState.instance.valueRevision.removeListener(probe));

    // The other screen writes a new thickness.
    AppState.instance.setSlabThicknessMm(175.0);
    await tester.pump();
    expect(fired, greaterThan(0), reason: 'the notifier fires on a write');
    expect(
      AppState.instance.slabThicknessTextMm,
      '175',
      reason: 'the write itself lands',
    );

    expect(
      fieldWithText('175'),
      findsOneWidget,
      reason:
          'the open screen must show the stored value, not the one it was '
          'built with',
    );
  });
}
