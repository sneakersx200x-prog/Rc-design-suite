@Tags(['golden'])
library;

// Correcting a drawing at its corners.
//
// A wall that was drawn a metre short is the same wall, and the way to fix it
// is to take hold of the end that is wrong and put it where it belongs. That is
// the difference between a drawing you can correct and a drawing you draw again
// from the start. One corner drag is one edit, so it costs one undo.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/project_store.dart';

Widget _scope(Widget home) => MaterialApp(
  builder: (context, child) => SheetScope(
    palette: SheetPalette.dark,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);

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

Offset _screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  final vp = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;
  return rect.topLeft + vp.toScreen(model);
}

Future<void> _wall(WidgetTester tester, Offset a, Offset b) async {
  await tester.tap(find.text('WALL'));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

/// One corner dragged from one model point to another, as a finger does it.
Future<void> _dragCorner(WidgetTester tester, Offset from, Offset to) async {
  final g = await tester.startGesture(_screenOf(tester, from));
  await tester.pump();
  for (var i = 1; i <= 4; i++) {
    final p = Offset.lerp(from, to, i / 4)!;
    await g.moveTo(_screenOf(tester, p));
    await tester.pump();
  }
  await g.up();
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-edit');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'edit',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 1,
      storeyHeightM: 3.0,
    );
    for (final k in ['finishes', 'plaster', 'partitions', 'extra']) {
      AppState.instance.setLoad(k, 1.0);
    }
    AppState.instance.setLoad('live', 2.0);
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  group('one end of a member moves, the other holds', () {
    final wall = PlanDoc.empty.addWall(
      const Offset(0, 0),
      const Offset(6, 0),
      thicknessM: 0.25,
    );
    final id = wall.runs.single.id;

    test('the end that moved is where it was put', () {
      final next = wall.withEndpoint(id, start: false, at: const Offset(8, 0));
      expect(next.runs.single.b, const Offset(8, 0));
      expect(next.runs.single.a, const Offset(0, 0), reason: 'the start held');
    });

    test('it is the same wall: same id, thickness and storey', () {
      final next = wall.withEndpoint(id, start: false, at: const Offset(8, 0));
      expect(next.runs.single.id, id);
      expect(next.runs.single.thicknessM, 0.25);
      expect(next.runs.single.level, 0);
      expect(next.runs.single.lengthM, closeTo(8, 1e-9));
    });

    test('the other end can be the one that moves', () {
      final next = wall.withEndpoint(id, start: true, at: const Offset(1, 0));
      expect(next.runs.single.a, const Offset(1, 0));
      expect(next.runs.single.b, const Offset(6, 0));
    });

    test('a wall folded onto itself is refused', () {
      final next = wall.withEndpoint(id, start: false, at: const Offset(0, 0));
      expect(
        identical(next, wall),
        isTrue,
        reason: 'a zero-length wall is none',
      );
    });

    test('a corner put back where it was is not an edit', () {
      final next = wall.withEndpoint(id, start: false, at: const Offset(6, 0));
      expect(identical(next, wall), isTrue);
    });
  });

  testWidgets('a corner dragged on the sheet is a wall corrected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _settle(tester);

    // The tool goes back to SELECT: a corner is corrected by hand, not by
    // drawing a second wall over it.
    await tester.tap(find.text('SELECT'));
    await _settle(tester);

    var sheet = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    expect(sheet.runs.single.lengthM, closeTo(6, 1e-6));
    final id = sheet.runs.single.id;

    await _dragCorner(tester, const Offset(6, 0), const Offset(8, 0));
    await _settle(tester);

    sheet = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    final wall = sheet.runById(id)!;
    expect(
      wall.b,
      const Offset(8, 0),
      reason: 'the corner went where it was put',
    );
    expect(wall.a, const Offset(0, 0), reason: 'the other end did not follow');
    expect(wall.lengthM, closeTo(8, 1e-6));

    // The project keeps what the sheet shows.
    final saved = AppState.instance.model.walls ?? const [];
    expect(
      saved.where((w) => (w.x1 - 8).abs() < 1e-6 && (w.x0 - 0).abs() < 1e-6),
      isNotEmpty,
      reason: 'the corrected wall is the one the project holds',
    );

    await expectLater(
      find.byType(PlanCanvas),
      matchesGoldenFile('goldens/zz_plan_edit.png'),
    );

    // One drag is one undo: the corner comes back in a single tap.
    await tester.tap(find.byIcon(Icons.undo));
    await _settle(tester);
    sheet = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    expect(
      sheet.runById(id)!.b,
      const Offset(6, 0),
      reason: 'one undo puts the corner back where it was',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
