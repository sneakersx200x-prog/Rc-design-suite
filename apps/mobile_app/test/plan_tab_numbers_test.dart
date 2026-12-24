import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_store.dart';

import 'app_frame.dart';

/// Seeding for a test: rows go in one at a time, through the only writer the
/// app has, so a test cannot set up a state the app could not reach.
void seedWalls(List<WallInput> walls) {
  for (final w in walls) {
    saveWallRow(w);
  }
}


// Every number on the plan tab, held to the source it claims to come from. The
// model the tab draws from is the model the test reads: the screen exposes it,
// so the test is not a second copy of the arithmetic and cannot drift from it.
//
// The project here is deliberately unlike the demo's - a 4 by 4 by 3 by 3 grid,
// not 5/5/5 by 6/6 - so a number that matches by coincidence cannot pass.

WallInput _wall(String id, {bool placed = true}) => WallInput(
  id: id,
  x0: placed ? 0 : null,
  y0: placed ? 0 : null,
  x1: placed ? 4 : null,
  y1: placed ? 0 : null,
  t: 200,
  length: 4000,
  height: 3000,
  lf: 3000,
  bracing: 1,
  support: 1,
  rhoPct: 0.6,
  puKn: 0,
  m2Knm: 0,
  m1Knm: 0,
  k: 0.8,
);

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-plan-numbers');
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

  Future<void> saveProject(WidgetTester tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'أرقام البلان',
        xSpans: const [4, 4],
        ySpans: const [3, 3],
        floors: 2,
        storeyHeightM: 3.0,
        designLoadKnm2: 10.0,
      );
      await AppState.instance.flush();
      // Two walls with a place and one without: the drawing shows two, the
      // project holds three, and the label has to say which it is counting.
      seedWalls([_wall('W1'), _wall('W2'), _wall('W3', placed: false)]);
    });
  }

  Future<PlanScreenState> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();
    return tester.state<PlanScreenState>(find.byType(PlanScreen));
  }

  Future<void> scrollToSurface(WidgetTester tester) async {
    for (var i = 0; i < 14 && find.byType(PlanEditor).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byType(PlanEditor));
    await tester.pumpAndSettle();
  }

  testWidgets('the column count in the header is the model\'s own', (
    tester,
  ) async {
    await saveProject(tester);
    final state = await open(tester);
    final m = state.model;
    // 4/4 by 3/3 is a 3 by 3 grid of lines: nine columns, not the demo's twelve.
    expect(m.columns, hasLength(9));
    expect(find.text('${m.columns.length} COLUMNS'), findsOneWidget);
    expect(find.text('12 COLUMNS'), findsNothing);
  });

  testWidgets('the tributary label is the sentence the model computes', (
    tester,
  ) async {
    await saveProject(tester);
    final state = await open(tester);
    final m = state.model;
    // The sheet builds what it shows: the label sits below the column rows.
    await scrollToSurface(tester);
    final sentence = tributarySentence(m, m.columns);
    expect(m.planAreaM2, closeTo(48, 1e-9));
    expect(sentence, contains('48.00 m²'));
    expect(find.text(sentence), findsOneWidget);
  });

  testWidgets('a column row prints that column\'s area and its base load', (
    tester,
  ) async {
    await saveProject(tester);
    final state = await open(tester);
    final m = state.model;
    await scrollToSurface(tester);
    final c = m.columns.first;
    // The corner column of a 4 by 3 bay carries a quarter of one bay.
    expect(c.tributaryM2, closeTo(3.0, 1e-9));
    expect(
      find.textContaining('${c.tributaryM2.toStringAsFixed(2)} m²'),
      findsWidgets,
    );
    expect(
      find.text(m.loadAtBaseOn(c).toStringAsFixed(1)),
      findsWidgets,
      reason: 'the base load of ${c.id} is on its row',
    );
  });

  testWidgets('the wall line counts what is drawn and what is stored apart', (
    tester,
  ) async {
    await saveProject(tester);
    await open(tester);
    await scrollToSurface(tester);
    final stored = (projectWalls() ?? const <WallInput>[]).length;
    expect(stored, 3);
    expect(
      find.text(
        '2 of 3 walls are placed on the plan: the rest have no place yet',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the length in the question is the length the surface recorded', (
    tester,
  ) async {
    await saveProject(tester);
    await open(tester);
    await scrollToSurface(tester);
    final editor = find.byType(PlanEditor);
    final surface = tester.state<PlanEditorState>(editor);
    final at = tester.getTopLeft(editor);
    final four = 4 * surface.pixelsPerMetre;

    final finger = await tester.startGesture(
      at + surface.toScreen(Offset.zero) + const Offset(1, -1),
    );
    await tester.pump(const Duration(milliseconds: 260));
    await finger.moveBy(Offset(four, 0));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();

    final drawn = surface.lines.last.lengthM;
    expect(drawn, closeTo(4.0, 1e-9));
    expect(
      find.text('the line is ${drawn.toStringAsFixed(2)} m: what is it?'),
      findsOneWidget,
    );
  });
}
