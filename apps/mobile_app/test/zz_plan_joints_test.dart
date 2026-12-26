@Tags(['golden'])
library;

// Two walls meeting: one body, not two boxes crossing.
//
// A wall is a box the thickness of the wall along the line the user drew. Two
// boxes meeting at a corner overlap in a square, and the lines that cross inside
// that square are lines a fixer has to disbelieve. The drawing trims: each wall
// stops at the face of the one it runs into. The centre line never moves - the
// length, the dimension and the axis stay the user's line.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/dxf/plan_dxf.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_joints.dart';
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

PlanDoc _corner() => PlanDoc.empty
    .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
    .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  group('a joint is trimmed to the face it runs into', () {
    test('a corner: both walls reach the far face of the other', () {
      final doc = _corner();
      final horizontal = doc.runs[0];
      final vertical = doc.runs[1];
      final h = PlanJoints.of(doc, horizontal);
      final v = PlanJoints.of(doc, vertical);
      expect(h.a, const Offset(0, 0), reason: 'the free end is untouched');
      expect(h.b.dx, closeTo(6.125, 1e-9), reason: 'the corner closes');
      expect(h.b.dy, closeTo(0, 1e-9), reason: 'the centre line did not move');
      expect(v.a.dx, closeTo(6, 1e-9));
      expect(v.a.dy, closeTo(-0.125, 1e-9), reason: 'it reaches the far face');
      expect(v.b, const Offset(6, 4));
    });

    test('a T: the stem stops at the near face, the through wall runs on', () {
      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addWall(const Offset(3, 0), const Offset(3, 4), thicknessM: 0.25);
      final stem = PlanJoints.of(doc, doc.runs[1]);
      expect(stem.a.dy, closeTo(0.125, 1e-9), reason: 'trimmed to the face');
      expect(stem.b, const Offset(3, 4));
      final through = PlanJoints.of(doc, doc.runs[0]);
      expect(through.a, const Offset(0, 0));
      expect(
        through.b,
        const Offset(6, 0),
        reason: 'the through wall is whole',
      );
    });

    test('a wall on its own is drawn exactly as it was drawn', () {
      final doc = PlanDoc.empty.addWall(
        const Offset(0, 0),
        const Offset(6, 0),
        thicknessM: 0.25,
      );
      final e = PlanJoints.of(doc, doc.runs.single);
      expect(e.a, const Offset(0, 0));
      expect(e.b, const Offset(6, 0));
    });

    test('the thickest wall met at a corner is the face that closes it', () {
      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.60);
      final h = PlanJoints.of(doc, doc.runs[0]);
      expect(h.b.dx, closeTo(6.3, 1e-9), reason: 'half of 600 is 300');
    });

    test('two parallel walls lying on each other are not a joint', () {
      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addWall(const Offset(6, 0), const Offset(9, 0), thicknessM: 0.25);
      final e = PlanJoints.of(doc, doc.runs[0]);
      expect(e.b, const Offset(6, 0), reason: 'a wall continuing a wall');
    });

    test('a wall that ends short of another is not joined to it', () {
      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addWall(
            const Offset(6.4, 0),
            const Offset(6.4, 4),
            thicknessM: 0.25,
          );
      final e = PlanJoints.of(doc, doc.runs[0]);
      expect(e.b, const Offset(6, 0));
    });
  });

  test('the file draws the corner as one body', () {
    final text = PlanDxf(
      doc: _corner(),
      projectName: 'joints',
      isDemo: false,
    ).build().toDxf();
    // The sheet is laid out with the axes' 900 mm overshoot, so the horizontal
    // wall's box reaches 900 + 6125 = 7025 mm and the vertical wall's box starts
    // 125 mm above its own corner, at 4900 + 125 = 5025: the two faces that
    // close the corner.
    expect(text, contains('7025.0'));
    expect(text, contains('5025.0'));
    // The length the wall is given is still the line the user drew.
    expect(text, contains('6000'));
  });

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-joints');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'joints',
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

  testWidgets('the sheet draws the corner closed', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await _settle(tester);
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));
    await _wall(tester, const Offset(6, 0), const Offset(6, 4));
    await _settle(tester);

    final doc = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    expect(doc.runs, hasLength(2));
    final h = PlanJoints.of(doc, doc.runs[0]);
    expect(h.b.dx, closeTo(6.125, 1e-9), reason: 'the corner the user sees');

    await expectLater(
      find.byType(PlanCanvas),
      matchesGoldenFile('goldens/zz_plan_joints.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
