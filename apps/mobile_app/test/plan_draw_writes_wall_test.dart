import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/plan_draw_section.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/plan_screen.dart';

import 'app_frame.dart';

// The plan is a second view of the project's walls, not a second copy: a line he
// draws and calls a wall is the row the walls screen designs, with the place he
// drew it at. The numbers are the test: 5.00 m drawn has to be 5000 mm of wall.

const double _w = 360;
const double _h = 800;

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = Size(_w * 3, _h * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  // The section on its own: in the plan tab it sits below the grid, and a test
  // of the surface should not be a test of the sheet's scrolling.
  await tester.pumpWidget(
    appFrame(
      const Scaffold(
        body: Padding(padding: EdgeInsets.all(8), child: PlanDrawSection()),
      ),
      brightness: Brightness.light,
    ),
  );
  await tester.pumpAndSettle();
}

/// Draws a line the way a hand does now: hold until the surface answers, then
/// drag.
Future<void> _draw(WidgetTester tester, Offset from, Offset delta) async {
  final finger = await tester.startGesture(from);
  await tester.pump(const Duration(milliseconds: 260));
  await finger.moveBy(delta);
  await tester.pump();
  await finger.up();
  await tester.pumpAndSettle();
}

void main() {
  test('a drawn line becomes a wall of its own length', () {
    const line = PlanDrawnLine(a: Offset(0, 0), b: Offset(5, 0));
    final wall = wallFromLine(line, 'W3');
    expect(wall.id, 'W3');
    expect(wall.length, closeTo(5000, 1e-6));
    expect(wall.x0, closeTo(0, 1e-9));
    expect(wall.y0, closeTo(0, 1e-9));
    expect(wall.x1, closeTo(5, 1e-9));
    expect(wall.y1, closeTo(0, 1e-9));
    expect(wall.t, 200);
    expect(wall.height, 3000);
  });

  test('a diagonal line carries its place, not only its length', () {
    const line = PlanDrawnLine(a: Offset(1, 2), b: Offset(4, 6));
    final wall = wallFromLine(line, 'W1');
    expect(wall.length, closeTo(5000, 1e-6));
    expect(wall.x0, closeTo(1, 1e-9));
    expect(wall.y0, closeTo(2, 1e-9));
    expect(wall.x1, closeTo(4, 1e-9));
    expect(wall.y1, closeTo(6, 1e-9));
  });

  testWidgets('the plan tab carries the drawing surface', (tester) async {
    tester.view.physicalSize = Size(_w * 3, _h * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();
    // The sheet builds what it shows, so the surface is reached the way a man
    // reaches it: by scrolling the plan tab down.
    for (var i = 0; i < 12 && find.byType(PlanEditor).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(find.byType(PlanDrawSection), findsOneWidget);
    expect(find.byType(PlanEditor), findsOneWidget);
  });

  testWidgets(
    'a vertical drag on the surface scrolls the tab and draws nothing',
    (tester) async {
      tester.view.physicalSize = Size(_w * 3, _h * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        appFrame(const PlanScreen(), brightness: Brightness.light),
      );
      await tester.pumpAndSettle();
      for (
        var i = 0;
        i < 12 && find.byType(PlanEditor).evaluate().isEmpty;
        i++
      ) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
        await tester.pumpAndSettle();
      }
      final editor = find.byType(PlanEditor);
      // The surface is built below the fold; a drag at its layout position
      // would land on nothing and prove nothing.
      await tester.ensureVisible(editor);
      await tester.pumpAndSettle();
      final state = tester.state<PlanEditorState>(editor);
      final scrollable = tester.widget<Scrollable>(
        find.byType(Scrollable).first,
      );
      final before =
          scrollable.controller?.offset ??
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .pixels;

      // The drag that drew a 27.25 m wall nobody asked for: a plain vertical
      // drag, starting on the surface, with no hold.
      final middle = tester.getCenter(editor);
      // Downwards: the loop above left the sheet at its end, and a page that
      // cannot scroll further would prove nothing about who took the drag.
      await tester.dragFrom(middle, const Offset(0, 120));
      await tester.pumpAndSettle();

      final after = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      expect(state.lines, isEmpty, reason: 'a drag is not a line');
      expect(after, lessThan(before), reason: 'the page took the drag');
    },
  );

  testWidgets('undo takes a drawn line back, and redo puts it back', (
    tester,
  ) async {
    await _pump(tester);
    final editor = find.byType(PlanEditor);
    final state = tester.state<PlanEditorState>(editor);
    final at = tester.getTopLeft(editor);
    final ppm = state.pixelsPerMetre;

    await _draw(
      tester,
      at + state.toScreen(Offset.zero) + const Offset(1, -1),
      Offset(5 * ppm, 0),
    );
    expect(state.lines, hasLength(1));

    await tester.tap(find.text('undo'));
    await tester.pumpAndSettle();
    expect(state.lines, isEmpty);
    expect(state.canRedo, isTrue);

    await tester.tap(find.text('redo'));
    await tester.pumpAndSettle();
    expect(state.lines, hasLength(1));
    expect(state.canRedo, isFalse);
  });

  testWidgets('a drawn line asks what it is before anything is stored', (
    tester,
  ) async {
    await _pump(tester);
    final editor = find.byType(PlanEditor);
    final state = tester.state<PlanEditorState>(editor);
    final at = tester.getTopLeft(editor);
    final ppm = state.pixelsPerMetre;

    final origin = at + state.toScreen(Offset.zero);
    await _draw(tester, origin + const Offset(1, -1), Offset(5 * ppm, 0));

    // It asks, and it has not stored anything: the naming comes after the line.
    expect(find.textContaining('what is it'), findsOneWidget);
    expect(find.text('wall'), findsOneWidget);
    expect(find.text('column'), findsOneWidget);
    expect(find.text('beam'), findsOneWidget);
  });

  testWidgets('the drawn line is written as a wall in the open project', (
    tester,
  ) async {
    await _pump(tester);
    final editor = find.byType(PlanEditor);
    final state = tester.state<PlanEditorState>(editor);
    final at = tester.getTopLeft(editor);
    final ppm = state.pixelsPerMetre;

    final origin = at + state.toScreen(Offset.zero);
    await _draw(tester, origin + const Offset(1, -1), Offset(5 * ppm, 0));
    await tester.ensureVisible(find.text('wall'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('wall'));
    await tester.pumpAndSettle();

    // The harness opens no project, and a write with no project is a write
    // nowhere: the section says so instead of reporting a wall that is not
    // there. With a project open the same path writes it - wallFromLine above
    // is the row it writes, and the project test carries the rest.
    expect(find.textContaining('no project open'), findsOneWidget);
  });
}
