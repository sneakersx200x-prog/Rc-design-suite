@Tags(['golden'])
library;

// Picking more than one member.
//
// A drawing is adjusted a set at a time: three walls that all move a metre, or
// four members that all go. Picking several is a mode, because a tap that adds
// to a set and a tap that picks are different gestures, and a drawing that
// guessed would pick the wrong one half the time. What happens to a picked set
// happens to all of it, as one edit: one drag, one undo.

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

import 'app_frame.dart';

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
  await tester.tap(find.text('حيطة'));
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

PlanDoc _sheet(WidgetTester tester) =>
    tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('several members moved as one', () {
    test('the runs, the columns and the holes all follow the same delta', () {
      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addColumn(const Offset(3, 2), sizeM: 0.4)
          .addOpening(const Offset(1, 3), const Offset(2, 4));
      final ids = doc.runs.map((r) => r.id).toSet()
        ..addAll(doc.columns.map((c) => c.id))
        ..addAll(doc.openings.map((o) => o.id));
      final next = doc.moveMany(ids, const Offset(1, 0));
      expect(next.runs.single.a, const Offset(1, 0));
      expect(next.columns.single.at, const Offset(4, 2));
      expect(next.openings.single.a, const Offset(2, 3));
    });

    test('an empty set, or no movement, is not an edit', () {
      final doc = PlanDoc.empty.addWall(
        const Offset(0, 0),
        const Offset(6, 0),
        thicknessM: 0.25,
      );
      expect(
        identical(doc.moveMany(<String>{}, const Offset(1, 0)), doc),
        isTrue,
      );
      expect(
        identical(doc.moveMany({doc.runs.single.id}, Offset.zero), doc),
        isTrue,
      );
    });
  });

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-multi');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'multi',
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

  testWidgets('two picked walls move together, and come back together', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The app the user has: Arabic, right to left, the sheet on its own
    // palette. A proof recorded in English is a screen nobody runs.
    await tester.pumpWidget(
      appFrame(const PlanEditorScreen(initial: PlanDoc.empty), language: 'ar'),
    );
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(0, 2), const Offset(6, 2));
    await _settle(tester);

    await tester.tap(find.text('تحديد'));
    await _settle(tester);
    // The mode is turned on before anything is picked.
    await tester.tap(find.text('متعدد'));
    await _settle(tester);

    await tester.tapAt(_screenOf(tester, const Offset(3, 0)));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(3, 2)));
    await _settle(tester);

    final before = _sheet(tester);
    expect(before.runs, hasLength(2));
    final ys = before.runs.map((r) => r.a.dy).toList()..sort();
    expect(ys, [0.0, 2.0]);

    // A drag that starts on one of them moves both.
    final g = await tester.startGesture(_screenOf(tester, const Offset(3, 0)));
    await tester.pump();
    for (var i = 1; i <= 4; i++) {
      await g.moveTo(_screenOf(tester, Offset(3, 0.5 * i)));
      await tester.pump();
    }
    await g.up();
    await _settle(tester);

    final after = _sheet(tester);
    final moved = after.runs.map((r) => r.a.dy).toList()..sort();
    expect(moved, [
      2.0,
      4.0,
    ], reason: 'both picked walls moved the same two metres');

    await expectLater(
      find.byType(PlanCanvas),
      matchesGoldenFile('goldens/zz_plan_multiselect.png'),
    );

    // One undo puts the set back where it was.
    await tester.tap(find.byIcon(Icons.undo));
    await _settle(tester);
    final back = _sheet(tester).runs.map((r) => r.a.dy).toList()..sort();
    expect(back, [0.0, 2.0], reason: 'one undo takes the whole set back');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the eraser takes the picked set, not one of it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // The app the user has: Arabic, right to left, the sheet on its own
    // palette. A proof recorded in English is a screen nobody runs.
    await tester.pumpWidget(
      appFrame(const PlanEditorScreen(initial: PlanDoc.empty), language: 'ar'),
    );
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(0, 2), const Offset(6, 2));
    await _settle(tester);

    await tester.tap(find.text('تحديد'));
    await _settle(tester);
    await tester.tap(find.text('متعدد'));
    await _settle(tester);
    await tester.tapAt(_screenOf(tester, const Offset(3, 0)));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(3, 2)));
    await _settle(tester);

    await tester.tap(find.text('مسح'));
    await _settle(tester);
    // Any tap on the sheet takes the set: the picked members are the subject.
    await tester.tapAt(_screenOf(tester, const Offset(1, 3)));
    await _settle(tester);

    expect(_sheet(tester).runs, isEmpty, reason: 'both picked walls went');

    await tester.tap(find.byIcon(Icons.undo));
    await _settle(tester);
    expect(
      _sheet(tester).runs,
      hasLength(2),
      reason: 'one undo brings the set back',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
