@Tags(['golden'])
library;

// The 3D's camera: it turns with one finger, zooms and moves with two, and the
// zoom does not compound.
//
// A pinch reports its scale from the start of the gesture, so multiplying by it
// on every frame made two small pinches zoom far more than one big one of the
// same size. This reads the painter's own camera after the gesture, not a
// picture of it: the numbers are the thing that was wrong.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';

Widget _scope(Widget home) => MaterialApp(
  builder: (context, child) => SheetScope(
    palette: SheetPalette.dark,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);

Building3DPainter _painter(WidgetTester tester) {
  final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
  for (final p in paints) {
    final painter = p.painter;
    if (painter is Building3DPainter) return painter;
  }
  fail('no Building3DPainter on screen: the 3D is not open');
}

void main() {
  testWidgets('a pinch zooms the same whether it is one move or three', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final doc = PlanDoc.empty
        .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
        .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
        .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
        .addWall(const Offset(0, 4), const Offset(0, 0), thicknessM: 0.25);

    Future<void> open(Key key) async {
      await tester.pumpWidget(_scope(PlanEditorScreen(key: key, initial: doc)));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
      await tester.pumpAndSettle();
    }

    // A pinch from 60 px apart to 140, in three moves.
    Future<double> pinch({required int steps}) async {
      final c = tester
          .getRect(find.byKey(const ValueKey('plan-preview-3d')))
          .center;
      final f1 = await tester.startGesture(c + const Offset(-30, 0));
      final f2 = await tester.startGesture(c + const Offset(30, 0));
      await tester.pump();
      for (var i = 0; i < steps; i++) {
        await f1.moveBy(Offset(-40 / steps, 0));
        await f2.moveBy(Offset(40 / steps, 0));
        await tester.pump();
      }
      await f1.up();
      await f2.up();
      await tester.pumpAndSettle();
      return _painter(tester).zoom;
    }

    await open(const ValueKey('one'));
    expect(_painter(tester).zoom, 1.0);
    final inThree = await pinch(steps: 3);

    await open(const ValueKey('two'));
    expect(_painter(tester).zoom, 1.0);
    final inOne = await pinch(steps: 1);

    expect(inOne, greaterThan(1.2), reason: 'the pinch did not zoom at all');
    // The scale a pinch reports is measured from the start of the gesture, so
    // the same total spread has to give the same zoom however many frames it
    // arrives in. Multiplying by it every frame made three small moves zoom far
    // more than one big one.
    expect(
      inThree,
      closeTo(inOne, 0.02),
      reason:
          'the zoom depends on how many frames the pinch took: '
          'one move gave $inOne, three gave $inThree',
    );
  });

  testWidgets('two fingers move the building, and the move survives a rebuild', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final doc = PlanDoc.empty
        .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
        .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25);

    await tester.pumpWidget(_scope(PlanEditorScreen(initial: doc)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await tester.pumpAndSettle();
    expect(_painter(tester).pan, Offset.zero);

    final c = tester
        .getRect(find.byKey(const ValueKey('plan-preview-3d')))
        .center;
    final f1 = await tester.startGesture(c + const Offset(-30, 0));
    final f2 = await tester.startGesture(c + const Offset(30, 0));
    await tester.pump();
    await f1.moveBy(const Offset(25, 15));
    await f2.moveBy(const Offset(25, 15));
    await tester.pump();
    await f1.up();
    await f2.up();
    await tester.pumpAndSettle();

    final panned = _painter(tester).pan;
    expect(
      panned.distance,
      greaterThan(10),
      reason: 'two fingers did not move the building',
    );

    // A rebuild - a tap on the sheet, a tool change - must not throw the camera
    // back. The rule: gesture state lives in the State, not in build.
    await tester.tap(find.text('SELECT'));
    await tester.pumpAndSettle();
    expect(
      _painter(tester).pan.distance,
      closeTo(panned.distance, 0.001),
      reason: 'the camera lost its pan when the screen rebuilt',
    );

    // The picture, so the move is seen and not only measured.
    await expectLater(
      find.byKey(const ValueKey('plan-preview-3d')),
      matchesGoldenFile('goldens/zz_3d_panned.png'),
    );
    // The way home is a button, not a double tap: a detector that waits to see
    // whether a tap is the first half of a double makes every pick in the 3D
    // late by the double-tap timeout.
    await tester.tap(find.byTooltip('Reset the view'));
    await tester.pumpAndSettle();
    expect(
      _painter(tester).pan,
      Offset.zero,
      reason: 'the reset did not bring the camera home',
    );
    expect(_painter(tester).zoom, 1.0);
  });

  testWidgets('a member dragged in the 3D moves in the plan', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final doc = PlanDoc.empty
        .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
        .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
        .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
        .addWall(const Offset(0, 4), const Offset(0, 0), thicknessM: 0.25);

    PlanDoc? kept;
    await tester.pumpWidget(
      _scope(PlanEditorScreen(initial: doc, onChanged: (d) => kept = d)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SELECT'));
    await tester.pumpAndSettle();

    // The projection's inverse: project a plan point, invert it back, and land
    // on the point. If it did not invert, a drag would move a member by the
    // finger's pixels instead of by the plan those pixels cover.
    final preview = tester.getRect(
      find.byKey(const ValueKey('plan-preview-3d')),
    );
    final painter = _painter(tester);
    for (final q in [
      const Offset(2, 1),
      const Offset(5, 3),
      const Offset(0.5, 3.5),
    ]) {
      final onScreen = painter.projectAt(q.dx, q.dy, 0, preview.size);
      expect(onScreen, isNotNull);
      final back = painter.planAt(onScreen!, preview.size);
      expect(back, isNotNull, reason: 'the projection could not be inverted');
      expect(
        (back! - q).distance,
        lessThan(0.01),
        reason:
            'a plan point projected and inverted came back as $back, '
            'not $q',
      );
    }

    // Drag the building's middle: the finger lands on a wall, and the wall
    // moves by a whole number of grid steps.
    final before = kept?.runs.length ?? doc.runs.length;
    // A finger on the south wall's middle, at ground level: the middle of the
    // frame is the middle of the floor, which is not a member.
    final onWall = painter.projectAt(3, 0, 0, preview.size)!;
    // ignore: avoid_print
    print(
      'onWall=$onWall back=${painter.planAt(onWall, preview.size)} '
      'preview=$preview ',
    );
    print(
      'pick at wall=${painter.pick(onWall, preview.size)} '
      'atCentre=${painter.pick(preview.center - preview.topLeft, preview.size)}',
    );
    final g = await tester.startGesture(preview.topLeft + onWall);
    await tester.pump();
    await g.moveBy(const Offset(30, 10));
    await tester.pump();
    await g.moveBy(const Offset(30, 10));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();

    final after = kept;
    expect(after, isNotNull, reason: 'the drag wrote nothing to the project');
    expect(
      after!.runs.length,
      before,
      reason: 'a drag in the 3D drew a member instead of moving one',
    );
    final moved = after.runs.any(
      (r) => doc.runs.every((o) => (o.a - r.a).distance > 1e-9),
    );
    expect(moved, isTrue, reason: 'nothing moved in the plan');
  });
}
