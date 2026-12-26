@Tags(['golden'])
library;

// The loop, closed: what he draws on the sheet is what the project holds, and
// what the project holds is what the engine solves.
//
// The drawing is the input, so the test draws a wall, a beam, a column and a
// hole through the screen itself, then reads the rows the project keeps and the
// chain the engine builds from them. The two pictures beside it are the screen
// and the list the engine received, so the numbers can be put side by side.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_store.dart';
import 'package:astruct/columns_store.dart';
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

Future<void> _twoTaps(
  WidgetTester tester,
  String tool,
  Offset a,
  Offset b,
) async {
  await tester.tap(find.text(tool));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, a));
  await tester.pump();
  await tester.tapAt(_screenOf(tester, b));
  await tester.pump();
}

String _mm(double metres) => (metres * 1000).round().toStringAsFixed(0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-engine-loop');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'loop',
      xSpans: const [6, 6],
      ySpans: const [4, 4],
      floors: 2,
      storeyHeightM: 3.0,
    );
    // The loads a project has once the Loads screen is filled in: without them
    // the chain refuses to build at all, and that refusal is the engine's own
    // rule, not a hole in the drawing.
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

  testWidgets('what he draws is what the engine solves', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _scope(const PlanEditorScreen(initial: PlanDoc.empty)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));

    // A wall on the top edge, a beam on the bottom edge, a column in the
    // corner, and a 2 x 2 m hole in the floor.
    await _twoTaps(tester, 'WALL', const Offset(0, 0), const Offset(6, 0));
    // The beam is drawn 300 wide, not the project's 250: the drawing is the
    // specification, so the frame has to build what he drew.
    await tester.tap(find.text('BEAM'));
    await tester.pump();
    await tester.tap(find.text('BEAM 250'));
    await tester.pump();
    expect(find.text('BEAM 300'), findsOneWidget);
    await tester.tapAt(_screenOf(tester, const Offset(0, 8)));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(6, 8)));
    await tester.pump();
    await tester.tap(find.text('COLUMN'));
    await tester.pump();
    await tester.tapAt(_screenOf(tester, const Offset(6, 8)));
    await tester.pump();
    await _twoTaps(tester, 'HOLE', const Offset(1, 1), const Offset(3, 3));
    await tester.pump(const Duration(milliseconds: 40));

    final doc = tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
    expect(doc.walls, hasLength(1));
    expect(doc.beams, hasLength(1));
    expect(doc.columns, hasLength(1));
    expect(doc.openings, hasLength(1));

    // ---- what the project holds -------------------------------------------
    final walls = projectWalls() ?? const <WallInput>[];
    final beams = projectBeams() ?? const <BeamInput>[];
    final columns = projectColumns() ?? const <ColumnInput>[];
    final holes = AppState.instance.openings;

    expect(walls, hasLength(1), reason: 'the wall reached the project');
    expect(beams, hasLength(1), reason: 'the beam reached the members list');
    expect(columns, hasLength(1), reason: 'the column reached the project');
    expect(holes, hasLength(1), reason: 'the hole reached the floor');

    final wall = walls.single;
    final wallLength = (Offset(wall.x1!, wall.y1!) - Offset(wall.x0!, wall.y0!))
        .distance;
    expect(wallLength, closeTo(6.0, 1e-9));
    expect(wall.t, 250, reason: 'the thickness he drew, in millimetres');

    final beam = beams.single;
    expect(beam.lengthM, closeTo(6.0, 1e-9));
    expect(beam.widthMm, 300, reason: 'the member carries the width he drew');

    final column = columns.single;
    expect(column.x, closeTo(6.0, 1e-9));
    expect(column.y, closeTo(8.0, 1e-9));

    final hole = holes.single;
    expect(hole.areaM2, closeTo(4.0, 1e-9), reason: '2 x 2 m');

    // ---- what the engine solves -------------------------------------------
    final model = AppState.instance.model;
    expect(
      model.beamWidthM,
      closeTo(0.3, 1e-9),
      reason: 'and the frame builds the width on the sheet',
    );
    // The chain the screens read: the model's grid and loads, with the holes
    // the drawing put on the floor. This is the engine's own entry point, not a
    // build the test arranged for itself.
    // The chain the screens read, built by the app itself over this project's
    // model and the holes the drawing put on its floor.
    expect(model.designLoadKnm2, isNotNull);
    final chain = AppState.instance.buildingChain.storeys[0].chain;
    final gross = LoadChain.build(model, openings: const []).panelAreaM2;

    // The building the engine sees carries the members he drew, with the
    // dimensions he drew them at.
    expect(model.xSpans.length, 2);
    final modelWall = model.walls!.firstWhere((w) => w.id == wall.id);
    expect(
      (Offset(modelWall.x1, modelWall.y1) - Offset(modelWall.x0, modelWall.y0))
          .distance,
      closeTo(6.0, 1e-9),
      reason: 'the wall the engine solves is 6 m long',
    );
    expect(modelWall.thicknessM, closeTo(0.25, 1e-9),
        reason: 'and 250 mm thick, the thickness on the sheet');
    expect(model.columns.length, greaterThanOrEqualTo(1));

    // A hole that removes nothing from the slab is a picture, not a drawing:
    // the chain's own panel area drops by the hole's area and by nothing else.
    expect(chain.openingAreaM2, closeTo(4.0, 1e-9));
    expect(
      gross - chain.panelAreaM2,
      closeTo(4.0, 1e-9),
      reason: 'the hole removes its own area and nothing else',
    );

    // The pictures: the screen he drew on, and the list the engine received.
    await expectLater(
      find.byType(PlanEditorScreen),
      matchesGoldenFile('goldens/proof_engine_drawing.png'),
    );

    final rows = <(String, String)>[
      ('WALLS', '${walls.length}'),
      (
        '  ${wall.id}',
        '(${_mm(wall.x0!)}, ${_mm(wall.y0!)}) → (${_mm(wall.x1!)}, '
            '${_mm(wall.y1!)})  L ${_mm(wallLength)}  t ${wall.t!.round()}',
      ),
      ('BEAMS', '${beams.length}'),
      (
        '  ${beam.id}',
        '(${_mm(beam.x0)}, ${_mm(beam.y0)}) → (${_mm(beam.x1)}, '
            '${_mm(beam.y1)})  L ${_mm(beam.lengthM)}  '
            'b ${beam.widthMm?.round() ?? 0}',
      ),
      ('COLUMNS', '${columns.length}'),
      ('  ${column.id}', 'at (${_mm(column.x)}, ${_mm(column.y)})'),
      ('OPENINGS', '${holes.length}'),
      (
        '  ${_mm(hole.x1 - hole.x0)} x ${_mm(hole.y1 - hole.y0)}',
        '${hole.areaM2.toStringAsFixed(2)} m²',
      ),
      ('SLAB', ''),
      (
        '  gross',
        '${gross.toStringAsFixed(2)} m²  '
            '(${model.xSpans.join(' + ')} × ${model.ySpans.join(' + ')} m)',
      ),
      ('  holes', '${chain.openingAreaM2.toStringAsFixed(2)} m²'),
      (
        '  net the chain solves',
        '${chain.panelAreaM2.toStringAsFixed(2)} m²',
      ),
      ('LEVELS', '${model.floors} in the project'),
      for (var l = 0; l < model.floors; l++)
        (
          '  L${l + 1}',
          [
            for (final w in walls)
              if ((w.level ?? 0) == l) 'wall ${w.id}',
            for (final b in beams)
              if ((b.level ?? 0) == l) 'beam ${b.id}',
            for (final c in columns)
              if ((c.level ?? 0) == l) 'column ${c.id}',
            for (final o in holes)
              if (o.level == l) 'hole ${_mm(o.x1 - o.x0)}×${_mm(o.y1 - o.y0)}',
          ].join(' · '),
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF141414),
          body: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'THE LIST THE ENGINE RECEIVED',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF2F2EE),
                  ),
                ),
                const SizedBox(height: 10),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 150,
                          child: Text(
                            r.$1,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB9B9B2),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            r.$2,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 11,
                              color: Color(0xFFE8E8E2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'the same members, the same numbers, and the hole takes its '
                  'area out of the slab the chain solves',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 9,
                    color: Color(0xFFB26A00),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/proof_engine_table.png'),
    );
    // The project writes on a debounce: let the last one land before the test
    // ends, or the framework reports the timer as a leak.
    await tester.pump(const Duration(seconds: 2));
  });
}
