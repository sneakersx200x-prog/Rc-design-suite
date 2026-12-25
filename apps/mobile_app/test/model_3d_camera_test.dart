@Tags(['golden'])
library;

// The 3D view on the real Model screen: the camera has to turn in every
// direction without the page scrolling under it. The page used to take a
// vertical drag, which is exactly what he reported: "I cannot move in every
// direction".

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/plan_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': '/tmp/fl/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _pumpModelScreen(WidgetTester tester) async {
  // The columns the 3D draws are designed from the design load, and a project
  // with no loads has none: the picture these goldens record is the building
  // his loads design, so the loads are entered first.
  AppState.instance.startProjectIfNone('3d camera');
  enterLoads();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      home: const PlanScreen(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('3D'));
  await tester.pumpAndSettle();
}

/// The camera line on the control strip: turn, height, zoom.
String _cameraLine(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? '')
    .firstWhere((s) => s.contains('° / '), orElse: () => '');

({double yaw, double pitch, double zoom}) _camera(WidgetTester tester) {
  final m = RegExp(r'(-?[\d.]+)° / (-?[\d.]+)° · ([\d.]+)×')
      .firstMatch(_cameraLine(tester));
  expect(
    m,
    isNotNull,
    reason: 'the camera line is on screen: "${_cameraLine(tester)}"',
  );
  return (
    yaw: double.parse(m!.group(1)!),
    pitch: double.parse(m.group(2)!),
    zoom: double.parse(m.group(3)!),
  );
}

Offset _canvas(WidgetTester tester) {
  final r = tester.getRect(find.byType(BuildingModelView));
  return Offset(r.center.dx, r.top + 100);
}

ScrollPosition _page(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .map((s) => s.position)
    .firstWhere((p) => p.axis == Axis.vertical);

void main() {
  setUpAll(_loadFonts);

  testWidgets('a vertical drag turns the building and never scrolls the page', (
    tester,
  ) async {
    await _pumpModelScreen(tester);
    final page = _page(tester);
    final before = page.pixels;
    final camera = _camera(tester);
    expect(camera.pitch, closeTo(Building3DPainter.defaultPitch, 0.5));

    // The drag the page used to take for itself: 160 px up the screen.
    await tester.dragFrom(_canvas(tester), const Offset(0, -160));
    await tester.pumpAndSettle();

    expect(
      page.pixels,
      before,
      reason: 'a drag on the model must not move the page',
    );
    expect(_camera(tester).pitch, greaterThan(camera.pitch));

    // Down past the horizon, so the view comes from under the ground.
    for (var i = 0; i < 4; i++) {
      await tester.dragFrom(_canvas(tester), const Offset(0, 160));
      await tester.pumpAndSettle();
    }
    expect(
      _camera(tester).pitch,
      lessThan(0),
      reason: 'pitch reaches below the ground',
    );
    expect(page.pixels, before);

    // All the way round: the turn is not stopped anywhere.
    for (var i = 0; i < 8; i++) {
      await tester.dragFrom(_canvas(tester), const Offset(140, 0));
      await tester.pumpAndSettle();
    }
    expect(
      _camera(tester).yaw,
      greaterThan(300),
      reason: 'the turn runs past a full circle',
    );
    expect(page.pixels, before);
  });

  testWidgets('the wheel zooms the model, not the page', (tester) async {
    await _pumpModelScreen(tester);
    final page = _page(tester);
    final before = page.pixels;
    final zoom = _camera(tester).zoom;

    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(_canvas(tester)));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -160)));
    await tester.pumpAndSettle();

    expect(_camera(tester).zoom, greaterThan(zoom));
    expect(
      page.pixels,
      before,
      reason: 'the page must not scroll under the wheel',
    );
  });

  testWidgets('two fingers pinch, and the zoom stops at sane limits', (
    tester,
  ) async {
    await _pumpModelScreen(tester);
    final at = _canvas(tester);
    final zoom = _camera(tester).zoom;

    final a = await tester.startGesture(at - const Offset(40, 0));
    final b = await tester.startGesture(at + const Offset(40, 0));
    await tester.pump();
    await a.moveTo(at - const Offset(110, 0));
    await b.moveTo(at + const Offset(110, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(_camera(tester).zoom, greaterThan(zoom));

    final c = await tester.startGesture(at - const Offset(160, 0));
    final d = await tester.startGesture(at + const Offset(160, 0));
    await tester.pump();
    await c.moveTo(at - const Offset(2, 0));
    await d.moveTo(at + const Offset(2, 0));
    await tester.pump();
    await c.up();
    await d.up();
    await tester.pumpAndSettle();
    expect(_camera(tester).zoom, greaterThanOrEqualTo(0.25));
    expect(_camera(tester).zoom, lessThanOrEqualTo(8.0));
  });

  testWidgets('the presets reach straight down and from under the ground', (
    tester,
  ) async {
    await _pumpModelScreen(tester);

    await tester.tap(find.text('Top'));
    await tester.pumpAndSettle();
    expect(_camera(tester).pitch, 89);

    await tester.tap(find.text('Under'));
    await tester.pumpAndSettle();
    expect(_camera(tester).pitch, lessThan(0));

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(_camera(tester).pitch, closeTo(Building3DPainter.defaultPitch, 0.5));
    expect(_camera(tester).zoom, 1.0);
  });

  testWidgets('the default picture is the one the app already drew', (
    tester,
  ) async {
    // The owner's cut-away goldens are compared against the same painter, so
    // the untouched screen has to draw exactly what it drew before.
    tester.view.physicalSize = const Size(720, 1200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          body: BuildingModelView(model: BuildingModel(floors: 5)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_default_unchanged.png'),
    );
  });

  testWidgets('two fingers slide the picture, and Reset puts it back', (
    tester,
  ) async {
    await _pumpModelScreen(tester);
    Building3DPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<Building3DPainter>()
        .first;
    expect(painter().pan, Offset.zero, reason: 'the fit is the opening state');

    final at = _canvas(tester);
    final a = await tester.startGesture(at - const Offset(40, 0));
    final b = await tester.startGesture(at + const Offset(40, 0));
    await tester.pump();
    await a.moveBy(const Offset(-30, -50));
    await b.moveBy(const Offset(-30, -50));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();

    expect(painter().pan, isNot(Offset.zero), reason: 'two fingers slide it');
    final slid = painter().pan;

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(painter().pan, Offset.zero, reason: 'Reset returns the fit');
    expect(slid.dx.abs() + slid.dy.abs(), greaterThan(10));
  });

  testWidgets('walls and footings are drawn when the model holds them', (
    tester,
  ) async {
    // The app carries no wall or footing sizes yet, so this model is built
    // here: it is the only way to show what the view does with them, and the
    // screen itself draws nothing that is not in the model.
    final model = BuildingModel(
      floors: 3,
      walls: const [
        WallNode(
          id: 'W1',
          x0: 0,
          y0: 0,
          x1: 15,
          y1: 0,
          thicknessM: 0.25,
          heightM: 3.1,
        ),
        WallNode(
          id: 'W2',
          x0: 0,
          y0: 0,
          x1: 0,
          y1: 12,
          thicknessM: 0.25,
          heightM: 3.1,
        ),
      ],
      footings: [
        for (var i = 0; i < 4; i++)
          FootingNode(
            // A pad resolves to the column its code names, so these name
            // columns C1 to C4: a pad with no column is named, not drawn.
            id: 'C${i + 1}',
            xM: 5.0 * i,
            yM: 6.0,
            widthM: 2.2,
            lengthM: 2.6,
            depthM: 0.6,
          ),
      ],
    );

    final boxes = buildBuildingBoxes(model);
    final walls = boxes.where((b) => b.kind == 'wall').toList();
    final footings = boxes.where((b) => b.kind == 'footing').toList();
    // The two walls that matter are found by the run they make, not by the
    // count.
    final w1 = walls.where((b) => (b.x1 - b.x0) > 14).toList();
    final w2 = walls.where((b) => (b.y1 - b.y0) > 11).toList();
    // A wall stands on every storey, from that storey's own level to its top:
    // the same wall, once per floor. One box per floor, not one for the whole
    // building - a wall drawn once from the ground left the upper floors bare,
    // which is what he saw when the walls were missing above the ground floor.
    expect(w1, hasLength(model.floors));
    expect(w2, hasLength(model.floors));
    expect(footings.length, 4);
    // A footing's top is the ground and its mass is below it, by its own depth.
    expect(footings.first.z1, 0);
    expect(footings.first.z0, -0.6);
    expect(footings.first.x1 - footings.first.x0, closeTo(2.2, 1e-9));
    // The bottom wall stands from the ground to its own height, at its own
    // thickness; the one above it starts where it ends, and the top one reaches
    // the top of the building.
    expect(w1.first.z0, 0);
    expect(w1.first.z1, closeTo(3.1, 1e-9));
    expect(w1[1].z0, closeTo(3.1, 1e-9));
    expect(w1[1].z1, closeTo(6.2, 1e-9));
    expect(w1.last.z0, closeTo(6.2, 1e-9));
    expect(w1.last.z1, closeTo(9.3, 1e-9));
    expect(w1.first.y1 - w1.first.y0, closeTo(0.25, 1e-9));
    expect(w2.first.x1 - w2.first.x0, closeTo(0.25, 1e-9));

    // A model with none of them draws none of them: no footing and no wall.
    final bare = buildBuildingBoxes(BuildingModel(floors: 3));
    expect(bare.where((b) => b.kind == 'footing'), isEmpty);
    expect(bare.where((b) => b.kind == 'wall' && (b.x1 - b.x0) > 14), isEmpty);
    expect(bare.where((b) => b.kind == 'wall' && (b.y1 - b.y0) > 11), isEmpty);

    tester.view.physicalSize = const Size(720, 1200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(body: BuildingModelView(model: model)),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_walls_footings.png'),
    );

    // And from under the ground, where the footings are the whole picture.
    await tester.tap(find.text('Under'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_walls_footings_under.png'),
    );

    // The ground switch: with the ground on, a footing is under a surface and
    // cannot be seen. Off, the surface goes and the grade line stays.
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(body: BuildingModelView(model: model)),
      ),
    );
    await tester.pumpAndSettle();
    Building3DPainter groundPainter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<Building3DPainter>()
        .first;
    expect(
      groundPainter().showGround,
      isTrue,
      reason: 'the ground is on by default',
    );
    await tester.tap(find.text('Ground on'));
    await tester.pumpAndSettle();
    expect(groundPainter().showGround, isFalse);
    expect(find.text('Ground off'), findsOneWidget);
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_ground_off.png'),
    );

    // A section through the footings with the ground off: this is where a
    // buried footing and its depth actually read, and the section control is
    // the one already on the screen.
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 320,
            child: Building3D(
              model: model,
              yaw: -20 * 3.1415926535897932 / 180,
              pitch: 10,
              cutX: 7.5,
              showGround: false,
              ground: const Color(0xFF0B1622),
              soft: const Color(0xFF8A97A6),
              ink: const Color(0xFFE8EFF8),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Building3D),
      matchesGoldenFile('goldens/model_3d_footings_section.png'),
    );

    // The plan, where a footing is its footprint and a wall is its run: the
    // 3D view cannot show a footing that is buried in a slab, and the plan can.
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 320,
            child: Building3D(
              model: model,
              view: BuildingView.plan,
              ground: const Color(0xFF0B1622),
              soft: const Color(0xFF8A97A6),
              ink: const Color(0xFFE8EFF8),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Building3D),
      matchesGoldenFile('goldens/model_3d_walls_footings_plan.png'),
    );
  });

  testWidgets('the building from every side, on the real screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAstructTheme(Brightness.dark),
        home: const PlanScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PlanScreen),
      matchesGoldenFile('goldens/model_3d_screen.png'),
    );
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_default.png'),
    );

    await tester.tap(find.text('Under'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_under.png'),
    );

    await tester.tap(find.text('Top'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_top.png'),
    );

    await tester.tap(find.text('Front'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_front.png'),
    );

    // And by hand: turned a quarter and lifted, so both axes are his.
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.dragFrom(_canvas(tester), const Offset(120, -90));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(BuildingModelView),
      matchesGoldenFile('goldens/model_3d_turned.png'),
    );
  });
}
