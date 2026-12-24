import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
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

    // The restart: the tree goes, a new screen is built with nothing in its
    // hand, and the drawing it shows is the one the project holds.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpEditor(tester, PlanDoc.empty);

    final doc = paintedDoc(tester);
    expect(doc.walls, hasLength(1), reason: 'the saved wall is drawn again');
    expect(doc.walls.single.storeId, 'W1');
  });
}
