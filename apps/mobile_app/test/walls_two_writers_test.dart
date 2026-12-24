import 'dart:convert';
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
  _idTrapTests();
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
    saveWallRow(wallFromLine(line, nextWallId()));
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

  testWidgets(
    'a drawn wall is there after a restart, and the designed wall keeps its steel',
    (tester) async {
      // The path, not the function: seed a wall somebody designed, draw on the
      // surface the way a hand does, write it, then restart the app and read
      // what the project holds. The designed wall's loads are the number that
      // must not move - a drawn line that took its name would take its steel.
      AppState.instance.touch(
        'walls',
        'list',
        jsonEncode([
          {
            'id': 'W1',
            't': 200,
            'L': 5000,
            'H': 3000,
            'Lf': 3000,
            'qU': 30,
            'Pu': 250,
            'M2': 40,
            'M1': 20,
            'k': 0.8,
            'bracing': 1,
            'support': 1,
            'exposure': 2,
            'fire': 2,
            'rho': 0.6,
          },
        ]),
      );
      final designedBefore =
          projectWalls()!.firstWhere((w) => w.id == 'W1');

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      Future<void> pumpSurface() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: PlanDrawSection(key: UniqueKey()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpSurface();
      final editor = find.byType(PlanEditor);
      expect(editor, findsOneWidget, reason: 'the surface is on the screen');
      final state = tester.state<PlanEditorState>(editor);
      final origin =
          tester.getTopLeft(editor) + state.toScreen(Offset.zero);
      final ppm = state.pixelsPerMetre;

      // A hand: hold until the surface answers, drag five metres, let go.
      final finger = await tester.startGesture(origin + const Offset(2, -2));
      await tester.pump(const Duration(milliseconds: 260));
      await finger.moveBy(Offset(5 * ppm, 0));
      await tester.pump();
      await finger.up();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('wall'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('wall'));
      await tester.pumpAndSettle();

      final written = projectWalls()!;
      expect(written.length, 2, reason: 'the drawn wall is a row');
      final drawn = written.firstWhere((w) => w.id != 'W1');
      expect(drawn.id, 'W2', reason: 'the name comes from the store');
      expect(drawn.length, closeTo(5000, 50));

      // The restart: a new tree, the store read again from the file.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await pumpSurface();

      final after = projectWalls()!;
      expect(after.map((w) => w.id), containsAll(['W1', 'W2']));
      final designedAfter = after.firstWhere((w) => w.id == 'W1');
      expect(designedAfter.puKn, designedBefore.puKn);
      expect(designedAfter.m2Knm, designedBefore.m2Knm);
      expect(designedAfter.qU, designedBefore.qU);
      // And its steel is still designed, not a place with no loads.
      final rows = designWalls(
        after,
        const WallConfig(
          fcu: 30,
          fy: 400,
          fcd: 15,
          dc: 1.0,
          dcs: 1.0,
          ka: 1.0,
          cbd: 1.0,
          cover: 25,
        ),
      );
      final w1 = rows.firstWhere((r) => r.input.id == 'W1');
      expect(w1.asProvided, greaterThan(0), reason: 'W1 still has steel');
      // The drawn wall is a place, not a member: it carries no loads, so it is
      // the row a design cannot be made from yet.
      expect(after.firstWhere((w) => w.id == 'W2').carriesDesign, isFalse);
    },
  );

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

// The id trap, on the path the plan editor takes. A project holding W1 to W4
// and W6 has five rows; naming the next wall by the count makes it W6, and W6
// is a wall somebody designed, with loads and steel. The name has to come from
// the store.
void _seedTrap() {
  AppState.instance.touch(
      'walls',
      'list',
      jsonEncode([
        for (final id in ['W1', 'W2', 'W3', 'W4'])
          {'id': id, 't': 200, 'L': 5000, 'H': 3000, 'Lf': 3000, 'qU': 0, 'Pu': 0, 'M2': 0, 'M1': 0, 'k': 0.8},
        {
          'id': 'W6',
          't': 200,
          'L': 5000,
          'H': 3000,
          'Lf': 3000,
          'qU': 30,
          'Pu': 250,
          'M2': 40,
          'M1': 20,
          'k': 0.8,
        },
      ]),
    );
}

void _idTrapTests() {
  test('a drawn wall is named from the store, not from the row count', () {
    // W5 was deleted and W6 designed: five rows, and the next free name is W7.
    _seedTrap();
    if (false) AppState.instance.touch(
      'walls',
      'list',
      jsonEncode([
        for (final id in ['W1', 'W2', 'W3', 'W4'])
          {'id': id, 't': 200, 'L': 5000, 'H': 3000, 'Lf': 3000, 'qU': 0, 'Pu': 0, 'M2': 0, 'M1': 0, 'k': 0.8},
        {
          'id': 'W6',
          't': 200,
          'L': 5000,
          'H': 3000,
          'Lf': 3000,
          'qU': 30,
          'Pu': 250,
          'M2': 40,
          'M1': 20,
          'k': 0.8,
        },
      ]),
    );
    expect(nextWallId(), 'W7');
    final before = projectWalls()!.firstWhere((w) => w.id == 'W6');
    expect(before.carriesDesign, isTrue);

    // The plan editor's own write.
    saveWallRow(wallFromLine(
      const PlanDrawnLine(a: Offset(0, 0), b: Offset(4, 0), kind: PlanLineKind.wall),
      nextWallId(),
    ));

    final after = projectWalls()!;
    expect(after.map((w) => w.id), contains('W7'));
    final w6 = after.firstWhere((w) => w.id == 'W6');
    expect(w6.puKn, before.puKn, reason: 'the designed wall keeps its loads');
    expect(w6.m2Knm, before.m2Knm);
    expect(w6.qU, before.qU);
  });

  test('a wall that carries a design is not deleted', () {
    _seedTrap();
    expect(projectWalls(), isNotNull);
    final refusal = deleteWallRow('W6');
    expect(refusal, isNotNull, reason: 'the delete is refused, and says why');
    expect(refusal, contains('carries a design'));
    expect(
      projectWalls()!.map((w) => w.id),
      contains('W6'),
      reason: 'the designed wall is still in the store',
    );
    // A wall with no loads is a place, not a member: it deletes.
    expect(deleteWallRow('W1'), isNull);
    expect(projectWalls()!.map((w) => w.id), isNot(contains('W1')));
  });
}
