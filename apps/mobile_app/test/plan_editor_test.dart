import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/plan_editor.dart';

import 'app_frame.dart';

// The plan editor is a drawing surface, and a drawing is only worth anything if
// the length it says is the length it is. These tests read the lines the
// surface gives back, in metres, and check them against the pixels the finger
// travelled: 5.00 m drawn has to be 5.00 m recorded.

const double _w = 400;
const double _h = 300;

/// The surface at 20 m across and 15 m deep, which is 28 px to the metre at
/// zoom 1: the ground fits the canvas exactly, and a metre is 28 pixels.
Future<List<List<PlanDrawnLine>>> _pump(
  WidgetTester tester, {
  List<PlanDrawnLine> initial = const [],
}) async {
  final snapshots = <List<PlanDrawnLine>>[];
  // The surface is 20 m by 15 m at 28 px to the metre: 560 by 420 logical
  // pixels, and the view has to be that big or the finger lands off the screen.
  tester.view.physicalSize = const Size(560 * 3, 420 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    appFrame(
      Scaffold(
        body: SizedBox(
          width: 560,
          height: 420,
          child: PlanEditor(initial: initial, onChanged: snapshots.add),
        ),
      ),
      brightness: Brightness.light,
    ),
  );
  await tester.pumpAndSettle();
  return snapshots;
}

void main() {
  testWidgets('a line drawn five metres long is five metres', (tester) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));

    // The surface is 20 m across and 15 m deep at 28 px to the metre, so the
    // plan's origin sits at its bottom-left corner.
    final origin = at + const Offset(0, 420);
    await tester.dragFrom(origin + const Offset(1, -1), const Offset(139, 0));
    await tester.pumpAndSettle();

    expect(emitted, hasLength(1));
    final line = emitted.last.single;
    expect(line.lengthM, closeTo(5.0, 1e-9));
    expect(line.dxM, closeTo(5.0, 1e-9));
    expect(line.dyM, closeTo(0.0, 1e-9));
    expect(line.isHorizontal, isTrue);
  });

  testWidgets('the finger snaps, so a thumb still draws a round number', (
    tester,
  ) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final origin = at + const Offset(0, 420);

    // 100 px is 3.57 m, and 3.57 is not a length a plan carries.
    await tester.dragFrom(origin + const Offset(1, -1), const Offset(100, 0));
    await tester.pumpAndSettle();

    final line = emitted.last.single;
    expect(line.dxM, closeTo(3.5, 1e-9));
    expect(
      (line.dxM / 0.25 - (line.dxM / 0.25).roundToDouble()).abs(),
      lessThan(1e-9),
    );
  });

  testWidgets('a tap is not a line', (tester) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    await tester.tapAt(at + const Offset(200, 200));
    await tester.pumpAndSettle();
    expect(emitted, isEmpty);
  });

  testWidgets('undo takes back the last line and nothing else', (tester) async {
    await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final origin = at + const Offset(0, 420);

    await tester.dragFrom(origin + const Offset(1, -1), const Offset(139, 0));
    await tester.pumpAndSettle();
    await tester.dragFrom(origin + const Offset(1, -1), const Offset(0, -139));
    await tester.pumpAndSettle();

    final state = tester.state<PlanEditorState>(find.byType(PlanEditor));
    expect(state.lines, hasLength(2));
    state.undo();
    await tester.pumpAndSettle();
    expect(state.lines, hasLength(1));
    // The one left is the first one drawn, not whichever came out of the list.
    expect(state.lines.single.isHorizontal, isTrue);
  });

  testWidgets('a line is named after it is drawn, not before', (tester) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final origin = at + const Offset(0, 420);

    await tester.dragFrom(origin + const Offset(1, -1), const Offset(139, 0));
    await tester.pumpAndSettle();
    expect(emitted.last.single.kind, PlanLineKind.undecided);

    final state = tester.state<PlanEditorState>(find.byType(PlanEditor));
    state.nameLast(PlanLineKind.column);
    await tester.pumpAndSettle();
    expect(emitted.last.single.kind, PlanLineKind.column);
    // Naming it does not change where it is.
    expect(emitted.last.single.lengthM, closeTo(5.0, 1e-9));
  });

  testWidgets('lines already drawn are on the surface when it opens', (
    tester,
  ) async {
    const existing = PlanDrawnLine(
      a: Offset(0, 0),
      b: Offset(5, 0),
      kind: PlanLineKind.wall,
    );
    await _pump(tester, initial: const [existing]);
    final state = tester.state<PlanEditorState>(find.byType(PlanEditor));
    expect(state.lines, hasLength(1));
    expect(state.lines.single.kind, PlanLineKind.wall);
    expect(state.lines.single.lengthM, closeTo(5.0, 1e-9));
  });
}
