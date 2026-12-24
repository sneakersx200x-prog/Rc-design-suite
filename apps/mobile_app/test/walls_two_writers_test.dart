import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_draw_section.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/walls_store.dart';

import 'loads_fixture.dart';

// Two writers on walls/list. The plan editor appends the wall it drew; the walls
// screen saves the whole list it read when it opened. A screen that holds a copy
// of the list and writes the copy back can drop a row the other writer added
// while it was open, and a wall that vanishes from the project is worse than one
// that was never drawn: it was placed on the plan, designed, and then it was not
// there.
//
// The first test is the order he actually uses - draw, then open the walls
// screen, then edit - and it must pass. The second is the order that is possible
// when the walls tab is still mounted behind the plan tab, and it records what
// the code does today.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-two-writers');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'كاتبين للحيطان',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
    );
    // The design load the test designs on, written as the seven inputs a
    // project stores: the project is handed loads, not a factored result.
    putLoadsFor(AppState.instance.project!, 10);
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  /// What the plan editor writes: the list as it stands at that moment, with the
  /// drawn line appended - the same call `_writeWall` makes.
  void planDraws(PlanDrawnLine line) {
    final walls = projectWalls() ?? const <WallInput>[];
    saveWallRow(wallFromLine(line, walls.length + 1));
  }

  PlanDrawnLine line(Offset a, Offset b) =>
      PlanDrawnLine(a: a, b: b, kind: PlanLineKind.wall);

  /// The walls screen's own edit path: pick the row, open the sheet, save it.
  Future<void> editAndSave(WidgetTester tester, String id) async {
    await tester.tap(find.textContaining(id).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save the wall'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the wall'));
    await tester.pumpAndSettle();
  }

  testWidgets('a wall drawn in the plan survives the walls screen saving', (
    tester,
  ) async {
    planDraws(line(const Offset(2, 2), const Offset(6, 2)));

    await tester.pumpWidget(const MaterialApp(home: WallsScreen()));
    await tester.pumpAndSettle();
    // The screen read the drawn wall, not the empty list it would have had.
    expect(find.textContaining('W1'), findsWidgets);

    await editAndSave(tester, 'W1');

    final after = projectWalls() ?? const <WallInput>[];
    expect(after.map((w) => w.id).toList(), ['W1']);
    expect(after.single.x0, 2.0);
    expect(after.single.y0, 2.0);
    expect(after.single.x1, 6.0);
  });

  testWidgets('a wall drawn while the walls screen is open survives its edit', (
    tester,
  ) async {
    // The project holds one wall when the screen opens, so the screen's copy is
    // that one wall.
    planDraws(line(const Offset(2, 2), const Offset(6, 2)));
    await tester.pumpWidget(const MaterialApp(home: WallsScreen()));
    await tester.pumpAndSettle();

    // The plan editor appends a second wall while the screen is still mounted.
    planDraws(line(const Offset(2, 5), const Offset(6, 5)));
    expect((projectWalls() ?? const <WallInput>[]).length, 2);

    await editAndSave(tester, 'W1');

    final after = projectWalls() ?? const <WallInput>[];
    // ignore: avoid_print
    print('TWO-WRITERS after edit: ${after.map((w) => w.id).toList()}');
    // Both rows, and the row the screen never read is still the plan's.
    expect(after.map((w) => w.id).toList(), ['W1', 'W2']);
    expect(after.last.y0, 5.0);
    expect(after.last.x1, 6.0);
  });

  testWidgets('a wall deleted on an open walls screen goes, and the drawn one '
      'stays', (tester) async {
    planDraws(line(const Offset(2, 2), const Offset(6, 2)));
    await tester.pumpWidget(const MaterialApp(home: WallsScreen()));
    await tester.pumpAndSettle();

    planDraws(line(const Offset(2, 5), const Offset(6, 5)));

    await tester.tap(find.textContaining('W1').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    final after = projectWalls() ?? const <WallInput>[];
    // ignore: avoid_print
    print('TWO-WRITERS after delete: ${after.map((w) => w.id).toList()}');
    // The delete landed on the row he deleted, and only that row: the wall the
    // plan editor added while the screen was open is still the project's.
    expect(after.map((w) => w.id).toList(), ['W2']);
    expect(after.single.y0, 5.0);
  });
}
