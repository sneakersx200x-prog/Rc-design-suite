@Tags(['golden'])
library;

// The sheet is one storey of a building, and it says which.
//
// A drawing of a building is a stack of plans: the same wall on the ground
// floor and on the second are two walls, and a sheet that cannot say which
// storey it is drawing is a plan of no floor in particular. The test draws on
// two storeys through the screen, then reads the strip, the sheet, the project
// rows and the 3D.

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart' show WallInput;
import 'package:astruct/walls_store.dart';
import 'package:astruct/design/tokens.dart';

/// The scope above the navigator, as the app root installs it. A MaterialApp
/// `home:` wrap sits below the navigator, so a screen pushed as a route would
/// have no palette and the sheet would assert.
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-levels');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'levels',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 3,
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

  testWidgets('a sheet draws one storey, and says which', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await _settle(tester);

    // The strip is the project's floors, and it opens on the lowest.
    expect(find.text('L1'), findsOneWidget);
    expect(find.text('L2'), findsOneWidget);
    expect(find.text('L3'), findsOneWidget);

    // A wall on the ground floor.
    await _wall(tester, const Offset(0, 0), const Offset(6, 0));

    // The second storey, and a wall on it.
    await tester.tap(find.text('L2'));
    await _settle(tester);
    await _wall(tester, const Offset(0, 4), const Offset(6, 4));

    // The sheet shows one storey at a time.
    final sheet = tester.widget<PlanCanvas>(find.byType(PlanCanvas));
    expect(sheet.doc.walls, hasLength(1), reason: 'the sheet is one storey');
    expect(sheet.doc.walls.single.level, 1);

    // The drawing holds both, and the project was told which is which.
    final rows = projectWalls() ?? const <WallInput>[];
    expect(rows, hasLength(2));
    expect(rows.map((w) => w.level).toSet(), {
      0,
      1,
    }, reason: 'each wall carries the storey it was drawn on');

    // The 3D shows the storey the sheet is on.
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await _settle(tester);
    final building = tester
        .widgetList<Building3D>(find.byType(Building3D))
        .first;
    expect(building.onlyFloor, 1, reason: 'the second storey is the one shown');

    // The camera opens on the side the walls are on. This sheet is the second
    // storey, whose wall runs along y = 4, so the eye stands on the y = 4 side:
    // the wall is a face in the picture, not the sliver of a top edge behind
    // the slab.
    final eyeY = math.sin(math.pi / 4 - building.yaw);
    expect(
      eyeY,
      greaterThan(0.1),
      reason: 'the camera stands on the side the wall faces',
    );

    // The picture is the building, not the sheet: both walls are in it, each on
    // its own storey, and only the one on the storey shown is drawn.
    final walls = building.model.walls ?? const <WallNode>[];
    expect({for (final w in walls) w.id: w.floor}, {'W1': 0, 'W2': 1});
    expect(
      buildBuildingBoxes(
        building.model,
        onlyFloor: 1,
      ).where((b) => b.kind == 'wall').length,
      1,
      reason: 'the storey above shows its own wall and not the one below',
    );

    // The list groups the building by storey.
    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await _settle(tester);
    expect(find.text('L1'), findsNWidgets(2), reason: 'the strip and the list');
    expect(find.text('L2'), findsNWidgets(2));

    // A hole on L2 is a hole in L2's slab and in nobody else's: the chain that
    // solves the ground floor must not take it out.
    await tester.tap(find.text('L1').first);
    await _settle(tester);
    await tester.tap(find.text('HOLE'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(1, 1)));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(3, 3)));
    await tester.pump();
    final holes = AppState.instance.openings;
    expect(holes, hasLength(1));
    expect(holes.single.level, 0);
    final model = AppState.instance.model;
    expect(
      LoadChain.build(model, openings: holes, level: 0).openingAreaM2,
      closeTo(4.0, 1e-9),
      reason: 'the ground floor slab has the hole drawn on it',
    );
    expect(
      LoadChain.build(model, openings: holes, level: 1).openingAreaM2,
      0.0,
      reason: 'the storey above has no hole in its slab',
    );

    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_levels.png'),
    );
    await tester.pump(const Duration(seconds: 2));
  });
}
