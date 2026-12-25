@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/columns_store.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/project_store.dart';

// A column in one tap, on a project that is really open: the row is written to
// the project as it is placed, the editor closed and opened again reads it back
// off the project, and the 3D beside the sheet has it.

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUpAll(_loadFonts);

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-plan-column');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'عمود بدوسة',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
      storeyHeightM: 3.0,
    );
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  Future<void> pumpEditor(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanEditorScreen(key: UniqueKey(), initial: PlanDoc.empty),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump();
  }

  PlanCanvas canvasOf(WidgetTester tester) =>
      tester.widget<PlanCanvas>(find.byType(PlanCanvas));

  Offset screenOf(WidgetTester tester, Offset model) {
    final rect = tester.getRect(find.byType(PlanCanvas));
    return rect.topLeft + canvasOf(tester).viewport.toScreen(model);
  }

  testWidgets('a column is one tap, the project keeps it, and the 3D has it', (
    tester,
  ) async {
    await pumpEditor(tester);
    final before = projectColumns() ?? const <ColumnInput>[];
    expect(before, isEmpty, reason: 'the project starts with no columns');

    await tester.tap(find.text('COLUMN'));
    await tester.pump();
    await tester.tapAt(screenOf(tester, const Offset(7.5, 3)));
    await tester.pump();

    // 1. The row is in the project, with the name the project gave it.
    final written = projectColumns() ?? const <ColumnInput>[];
    expect(written, hasLength(1));
    expect(written.single.x, closeTo(7.5, 1e-6));
    expect(written.single.y, closeTo(3.0, 1e-6));
    expect(canvasOf(tester).doc.columns.single.storeId, written.single.id);

    // 2. Closed and opened again: the drawing is read off the project.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    await pumpEditor(tester);
    final reopened = canvasOf(tester).doc.columns;
    expect(reopened, hasLength(1));
    expect(reopened.single.at.dx, closeTo(7.5, 1e-6));
    expect(reopened.single.at.dy, closeTo(3.0, 1e-6));
    expect(reopened.single.storeId, written.single.id);

    // 3. The 3D beside the sheet is the project with that column in it.
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump();
    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_column_in_project.png'),
    );
    // The project writes on a timer: let it land before the tree goes.
    await tester.pump(const Duration(seconds: 3));
  });
}
