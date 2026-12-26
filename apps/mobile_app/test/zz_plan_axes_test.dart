@Tags(['golden'])
library;

// The set-out axes: the grid the drawing stands on.
//
// A plan that goes to site is set out from a grid, and the grid is read off the
// drawing: the wall that runs east-west says the drawing stands on that line,
// the column says it stands on both of its own. These tests draw a room through
// the screen and read what the sheet and the DXF make of it.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/dxf/plan_dxf.dart';
import 'package:astruct/plan_editor/plan_axes.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/project_store.dart';

import 'dxf_guard.dart';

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

/// A room with four walls, on the grid, in model metres.
PlanDoc _room() {
  var doc = PlanDoc.empty;
  const corners = [
    [Offset(0, 0), Offset(6, 0)],
    [Offset(6, 0), Offset(6, 4)],
    [Offset(6, 4), Offset(0, 4)],
    [Offset(0, 4), Offset(0, 0)],
  ];
  for (final c in corners) {
    doc = doc.addWall(c[0], c[1], thicknessM: 0.25);
  }
  return doc;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('the axes a drawing stands on', () {
    test('a room of four walls stands on two lines each way', () {
      final axes = PlanAxes.of(_room());
      expect(axes.vertical.map((a) => a.at), [0.0, 6.0]);
      expect(axes.horizontal.map((a) => a.at), [0.0, 4.0]);
      expect(axes.vertical.map((a) => a.label), ['A', 'B']);
      expect(axes.horizontal.map((a) => a.label), ['1', '2']);
    });

    test('two walls on one line are one axis', () {
      var doc = PlanDoc.empty;
      doc = doc
          .addWall(const Offset(0, 0), const Offset(3, 0), thicknessM: 0.25)
          .addWall(const Offset(3, 0), const Offset(6, 0), thicknessM: 0.25);
      final axes = PlanAxes.of(doc);
      expect(axes.horizontal, hasLength(1));
      expect(axes.vertical, isEmpty, reason: 'no wall runs up the sheet');
    });

    test('a wall drawn off the grid is not an axis', () {
      final doc = PlanDoc.empty.addWall(
        const Offset(0, 0.1),
        const Offset(6, 0.1),
        thicknessM: 0.25,
      );
      expect(PlanAxes.of(doc).horizontal, isEmpty);
    });

    test('a column stands on both of its own lines', () {
      final doc = PlanDoc.empty.addColumn(const Offset(2.5, 1.5), sizeM: 0.4);
      final axes = PlanAxes.of(doc);
      expect(axes.vertical.map((a) => a.at), [2.5]);
      expect(axes.horizontal.map((a) => a.at), [1.5]);
    });

    test('a wall at an angle lies on neither family', () {
      final doc = PlanDoc.empty.addWall(
        const Offset(0, 0),
        const Offset(3, 3),
        thicknessM: 0.25,
      );
      expect(PlanAxes.of(doc).isEmpty, isTrue);
    });

    test('the names run past Z rather than repeating A', () {
      expect(PlanAxes.letterAxis(0), 'A');
      expect(PlanAxes.letterAxis(25), 'Z');
      expect(PlanAxes.letterAxis(26), 'AA');
      expect(PlanAxes.numberAxis(0), '1');
      expect(PlanAxes.numberAxis(9), '10');
    });

    test('a point is named by the two axes it stands on', () {
      final axes = PlanAxes.of(_room());
      expect(axes.nameOf(const Offset(6, 0)), 'B1');
      expect(axes.nameOf(const Offset(2, 0)), isNull);
    });
  });

  group('the axes reach the file', () {
    final sheet = PlanDxf(
      doc: _room(),
      projectName: 'axes',
      isDemo: false,
    ).build();
    final text = sheet.toDxf();
    final read = readDxf(text);

    test('the axes are a layer of their own', () {
      final onAxes = read.lines.where((l) => l.layer == 'AXES').toList();
      expect(onAxes, hasLength(4), reason: 'two lines each way');
      final names = read.texts
          .where((t) => t.layer == 'AXES')
          .map((t) => t.text)
          .toList();
      expect(names, containsAll(['A', 'B', '1', '2']));
    });
    test('an axis line is where the drawing says it is', () {
      // The room is 6 m by 4 m and the axes reach 900 mm past it, so the wall
      // at model x = 0 is 900 mm into the sheet and axis A sits on it.
      final vertical =
          read.lines
              .where((l) => l.layer == 'AXES' && (l.x1 - l.x2).abs() < 1e-6)
              .map((l) => l.x1)
              .toList()
            ..sort();
      expect(vertical, hasLength(2));
      expect(vertical.first, closeTo(900, 1e-6));
      expect(vertical.last, closeTo(900 + 6000, 1e-6));
      // A line that stops at the wall has no end to read: it runs the sheet.
      final a = read.lines.firstWhere(
        (l) => l.layer == 'AXES' && (l.x1 - vertical.first).abs() < 1e-6,
      );
      expect(
        (a.y1 - a.y2).abs(),
        greaterThan(4000),
        reason: 'the line reaches past the drawing it names',
      );
    });

    test('the axes are laid out inside the sheet, not off its corner', () {
      // The overshoot is part of the drawing, so an axis line never lands at a
      // negative coordinate: a reader who opens the file finds every axis.
      for (final l in read.lines.where((l) => l.layer == 'AXES')) {
        expect(l.x1, greaterThanOrEqualTo(-1e-6));
        expect(l.x2, greaterThanOrEqualTo(-1e-6));
        expect(l.y1, greaterThanOrEqualTo(-1e-6));
        expect(l.y2, greaterThanOrEqualTo(-1e-6));
      }
      final e = sheet.extent;
      expect(e.maxX, greaterThan(6000), reason: 'past the last wall');
      expect(e.maxY, greaterThan(4000));
    });
  });

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-axes');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'axes',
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

  testWidgets('the sheet carries the axes, and they read', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(6, 0), const Offset(6, 4));
    await _wall(tester, const Offset(6, 4), const Offset(0, 4));
    await _wall(tester, const Offset(0, 4), const Offset(0, 0));
    await _settle(tester);

    // The axes are the drawing's, not a picture of one.
    final doc = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    final axes = PlanAxes.of(doc);
    expect(axes.vertical.map((a) => a.label), ['A', 'B']);
    expect(axes.horizontal.map((a) => a.label), ['1', '2']);

    await expectLater(
      find.byType(PlanCanvas),
      matchesGoldenFile('goldens/zz_plan_axes.png'),
    );

    // The tooltips the taps opened are timers: the sheet is disposed and the
    // timers are let run out, so the test reports the drawing and not a timer
    // it made itself.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
