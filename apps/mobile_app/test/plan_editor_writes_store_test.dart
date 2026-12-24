import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_draw_section.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_layers.dart';
import 'package:astruct/plan_editor.dart' show PlanDrawnLine, PlanLineKind;
import 'package:astruct/project_store.dart';
import 'package:astruct/walls_store.dart';

// The editor writes as it draws, one row at a time, with the name the project
// gives it. A drawing that waits for a Save button loses everything on the one
// route that does not press it - and the screen used to keep its whole drawing
// in the screen that opened it.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-plan-writes');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'الرسمة بتتكتب',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
    );
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  Future<void> pumpEditor(WidgetTester tester, PlanDoc initial) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanEditorScreen(key: UniqueKey(), initial: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  PlanDoc paintedDoc(WidgetTester tester) {
    final paint = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .firstWhere((c) => c.painter is PlanPainter);
    return (paint.painter! as PlanPainter).doc;
  }

  test('a moved wall keeps its name, and a copy takes a new one', () {
    // The drawing's own operations, without the screen: a wall that moves is
    // the same wall in the project, and a copy is a second wall with its own
    // row. The names come from the drawing's highest, never from the count.
    var d = PlanDoc.empty.addWall(
      const Offset(0, 0),
      const Offset(5, 0),
      thicknessM: 0.25,
    );
    d = d.withStoreId(d.walls.single.id, 'W1');
    final moved = d.move(d.walls.single.id, const Offset(1, 2));
    expect(moved.walls.single.storeId, 'W1', reason: 'the row moves with it');
    expect(moved.walls.single.a, const Offset(1, 2));

    final copied = moved.duplicate(
      moved.walls.single.id,
      const Offset(0.5, 0.5),
    );
    expect(copied.walls, hasLength(2));
    expect(copied.walls.last.id, isNot(moved.walls.single.id));
    expect(copied.walls.last.storeId, isNull, reason: 'a copy is its own row');

    final turned = moved.rotate(moved.walls.single.id, 90);
    final w = turned.walls.single;
    expect((w.b - w.a).dx.abs(), lessThan(1e-6), reason: 'it stands upright');
    expect((w.b - w.a).dy.abs(), closeTo(5, 1e-6));
  });

  test('a deleted wall does not hand its name to the next one', () {
    // Draw W1, W2, W3, delete W2, draw again: the count says W3, and W3 is a
    // wall that is still on the drawing.
    var d = PlanDoc.empty;
    for (var i = 0; i < 3; i++) {
      d = d.addWall(
        Offset(i.toDouble(), 0),
        Offset(i + 1.0, 0),
        thicknessM: 0.25,
      );
    }
    expect(d.walls.map((w) => w.id), ['W1', 'W2', 'W3']);
    d = d.remove('W2');
    d = d.addWall(const Offset(0, 3), const Offset(1, 3), thicknessM: 0.25);
    expect(d.walls.map((w) => w.id), ['W1', 'W3', 'W4']);
  });

  test('a wall is saved on its layer, and moves layer in the row', () {
    // The layer is part of the wall, not a screen filter: it is written with
    // the row, and moving the wall to another layer moves the row.
    var d = PlanDoc.empty.addWall(
      const Offset(0, 0),
      const Offset(5, 0),
      thicknessM: 0.25,
    );
    expect(d.walls.single.layer, PlanLayer.walls);

    final id = d.walls.single.id;
    final row = wallFromLine(
      PlanDrawnLine(
        a: const Offset(0, 0),
        b: const Offset(5, 0),
        kind: PlanLineKind.wall,
      ),
      'W1',
      layer: d.walls.single.layer.label,
    );
    saveWallRow(row);
    expect(projectWalls()!.single.layer, 'WALLS');

    d = d.withLayer(id, PlanLayer.columns);
    saveWallRow(
      wallFromLine(
        PlanDrawnLine(
          a: const Offset(0, 0),
          b: const Offset(5, 0),
          kind: PlanLineKind.wall,
        ),
        'W1',
        layer: d.walls.single.layer.label,
      ),
    );
    final back = projectWalls()!.single;
    expect(back.layer, 'COLUMNS', reason: 'the row moved layer with the wall');
    expect(back.id, 'W1', reason: 'and it is still the same wall');
  });

  testWidgets('a wall drawn on the screen is a row in the project', (
    tester,
  ) async {
    await pumpEditor(tester, PlanDoc.empty);
    final canvas = find.byType(CustomPaint).first;
    final box = tester.getRect(canvas);

    // Two taps on the sheet: the first arms the wall, the second places it.
    await tester.tapAt(box.center + const Offset(-60, 40));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(60, 40));
    await tester.pumpAndSettle();

    final rows = projectWalls() ?? const [];
    expect(rows, hasLength(1), reason: 'the wall is written as it is drawn');
    expect(rows.single.id, 'W1');
    expect(rows.single.x0, isNotNull);
    expect(rows.single.length, greaterThan(0.5));

    // The project writes on a debounce: the timer has to run before the tree
    // goes, or the test ends with a write still scheduled.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('the drawing is there when the screen is opened again', (
    tester,
  ) async {
    await pumpEditor(tester, PlanDoc.empty);
    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-60, 30));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(60, 30));
    await tester.pumpAndSettle();
    expect(projectWalls(), hasLength(1));

    // The restart, the whole way: the project is flushed to its file, the store
    // is thrown away, a new store is opened on the same folder and the project
    // is read back off the disk. A rebuild of the tree is not a restart; this
    // is the file the app opens on.
    // File IO in a widget test has to run outside the fake clock.
    await tester.runAsync(() async {
      await store.flush(AppState.instance.project!);
      store.dispose();
      AppState.instance.project = null;
      store = ProjectStore(docsRoot: docs);
      AppState.instance.store = store;
      final onDisk = await store.list();
      expect(onDisk, isNotEmpty, reason: 'the project is a file on the disk');
      await AppState.instance.openProject(onDisk.single);
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpEditor(tester, PlanDoc.empty);

    final doc = paintedDoc(tester);
    expect(doc.walls, hasLength(1), reason: 'the saved wall is drawn again');
    expect(doc.walls.single.storeId, 'W1');
  });
}
