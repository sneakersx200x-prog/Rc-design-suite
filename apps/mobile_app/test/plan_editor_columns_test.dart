// A column drawn on the sheet is a column of the building.
//
// The drawing used to keep its columns to itself: the model reads the project's
// list, so a column that existed only on the sheet was a column that existed
// nowhere - and it was gone after a restart with nothing said. The walls got
// this fix first; this is the same fix for the columns, and the same test.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/columns_store.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-plan-columns');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'الأعمدة بتتكتب',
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

  testWidgets('a column drawn on the screen is a row, and survives a restart', (
    tester,
  ) async {
    await pumpEditor(tester, PlanDoc.empty);
    await tester.tap(find.text('COLUMN'));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-40, 30));
    await tester.pumpAndSettle();

    final rows = projectColumns() ?? const <ColumnInput>[];
    expect(rows, hasLength(1), reason: 'the column is written as it is placed');
    expect(rows.single.id, 'C1');

    // The restart, the whole way: flush the project to its file, throw the
    // store away, open a new one on the same folder, read the project back.
    await tester.runAsync(() async {
      await store.flush(AppState.instance.project!);
      store.dispose();
      AppState.instance.project = null;
      store = ProjectStore(docsRoot: docs);
      AppState.instance.store = store;
      final onDisk = await store.list();
      expect(onDisk, isNotEmpty);
      await AppState.instance.openProject(onDisk.single);
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    expect(projectColumns(), hasLength(1), reason: 'the column is in the file');
    await pumpEditor(tester, PlanDoc.empty);
    final doc =
        tester
                .widgetList<CustomPaint>(find.byType(CustomPaint))
                .firstWhere((c) => c.painter is PlanPainter)
                .painter
            as PlanPainter;
    expect(
      doc.doc.columns,
      hasLength(1),
      reason: 'and on the sheet it opened on',
    );
    expect(
      doc.doc.columns.single.storeId,
      'C1',
      reason: 'with the name the list gave it',
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a column placed before the drawing keeps its name and its place',
    (tester) async {
      // The trap this closes: the drawing numbers its own C1, C2 ... If a drawn
      // column took C1 from the drawing's counter it would replace the column
      // that already carries that name, and that column's design with it.
      saveColumnRow(const ColumnInput(id: 'C1', x: 3, y: 2));

      await pumpEditor(tester, PlanDoc.empty);
      await tester.tap(find.text('COLUMN'));
      await tester.pumpAndSettle();
      final box = tester.getRect(find.byType(CustomPaint).first);
      await tester.tapAt(box.center + const Offset(60, 30));
      await tester.pumpAndSettle();

      final rows = projectColumns() ?? const <ColumnInput>[];
      expect(
        rows,
        hasLength(2),
        reason: 'the drawn column is a second row, not a replacement',
      );
      expect(rows.first.id, 'C1');
      expect(rows.first.x, 3, reason: 'the placed column did not move');
      expect(
        rows.last.id,
        'C2',
        reason: 'the new name comes from the list, not the drawing',
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  test('the name comes from the list at the moment of the write', () {
    saveColumnRow(const ColumnInput(id: 'C1', x: 1, y: 1));
    saveColumnRow(const ColumnInput(id: 'C3', x: 2, y: 2));
    expect(nextColumnId(), 'C4', reason: 'the highest name, not the count');
  });
}
