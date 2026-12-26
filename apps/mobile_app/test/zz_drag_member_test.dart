// A member dragged with the finger: it moves, it snaps, it costs one undo, and
// the drawing is what the project keeps.
//
// The rule the 3D work taught: any state a gesture sets has to survive the
// screen rebuilding itself. A drag that loses its starting point when the
// screen repaints is a drag that jumps under the finger.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

void main() {
  testWidgets('a wall dragged on the sheet moves, snaps, and undoes in one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    PlanDoc? kept;
    await tester.pumpWidget(
      _scope(
        PlanEditorScreen(initial: PlanDoc.empty, onChanged: (d) => kept = d),
      ),
    );
    await tester.pumpAndSettle();

    // Draw a wall: two taps, WALL first (the tool returns to SELECT after one).
    final canvas = find.byType(CustomPaint).first;
    expect(canvas, findsOneWidget);
    await tester.tap(find.text('WALL'));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(PlanEditorScreen));
    await tester.tapAt(box.center + const Offset(-80, -60));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(80, -60));
    await tester.pumpAndSettle();
    expect(kept, isNotNull, reason: 'the tap did not draw a wall');
    final drawn = kept!;
    expect(drawn.runs, isNotEmpty);
    final before = drawn.runs.first;
    final wallsBefore = drawn.walls.length;

    // SELECT, then drag the wall from its middle to the right.
    await tester.tap(find.text('SELECT'));
    await tester.pumpAndSettle();
    final mid = Offset(
      (before.a.dx + before.b.dx) / 2,
      (before.a.dy + before.b.dy) / 2,
    );
    // The canvas reports in local coordinates; take the middle of the sheet.
    final sheet = tester.getRect(find.byType(PlanEditorScreen));
    // The wall was drawn between centre+(-80,-60) and centre+(80,-60), so
    // its middle is centre+(0,-60): a finger that lands anywhere else is not
    // on the wall, and the drag would pan the sheet instead.
    final from = sheet.center + const Offset(0, -60);
    final gesture = await tester.startGesture(from);
    await tester.pump();
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final after = kept!;
    // ignore: avoid_print
    print(
      'wallsBefore=$wallsBefore after=${after.walls.length} '
      'runsBefore=${drawn.runs.length} runsAfter=${after.runs.length} '
      'ids=${after.walls.map((w) => w.id).toList()} '
      'delta=${after.runs.isEmpty ? null : after.runs.first.a - before.a}',
    );
    expect(
      after.walls.length,
      wallsBefore,
      reason: 'a drag must move the wall, not draw another one',
    );
    // The wall moved, and what moved is a multiple of the grid step.
    final moved = after.runs.first;
    final delta = moved.a - before.a;
    expect(
      delta.distance,
      greaterThan(0.1),
      reason: 'the wall did not move: mid=$mid',
    );
    expect(
      (delta.dx / 0.25 - (delta.dx / 0.25).roundToDouble()).abs(),
      lessThan(0.001),
      reason: 'the drag did not snap to the 0.25 m grid: $delta',
    );

    // One drag is one edit: a single undo puts the wall back where it was.
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    final undone = kept!;
    expect(
      (undone.runs.first.a - before.a).distance,
      lessThan(0.001),
      reason: 'one undo did not take the whole drag back',
    );
    // And redo brings it forward again, so the drag was recorded, not lost.
    await tester.tap(find.byTooltip('Redo'));
    await tester.pumpAndSettle();
    expect(
      (kept!.runs.first.a - moved.a).distance,
      lessThan(0.001),
      reason: 'the drag was not on the history stack',
    );
  });
}
