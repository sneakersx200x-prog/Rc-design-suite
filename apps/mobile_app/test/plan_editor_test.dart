import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/plan_editor.dart';

import 'app_frame.dart';

// The plan editor is a drawing surface, and a drawing is only worth anything if
// the length it says is the length it is. These tests read the lines the
// surface gives back, in metres, and check them against the pixels the finger
// travelled: 5.00 m drawn has to be 5.00 m recorded.

/// The surface at 20 m across and 15 m deep: the ground is fitted inside the
/// strips its numbers sit in, and the scale is read from the surface itself.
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

/// Draws a line the way a hand does now: hold until the surface answers, then
/// drag. The hold is the surface's only gesture; a drag on its own is the
/// page's, and these tests check that too.
Future<void> _draw(
  WidgetTester tester,
  Offset from,
  Offset delta, {
  Duration hold = const Duration(milliseconds: 260),
}) async {
  final finger = await tester.startGesture(from);
  await tester.pump(hold);
  await finger.moveBy(delta);
  await tester.pump();
  await finger.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a line drawn five metres long is five metres', (tester) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));

    // The origin and the scale come from the surface itself, so this test does
    // not carry its own copy of the geometry.
    final origin = at + surface.toScreen(Offset.zero);
    await _draw(
      tester,
      origin + const Offset(1, -1),
      Offset(5 * surface.pixelsPerMetre, 0),
    );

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
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);

    // 3.57 m is not a length a plan carries.
    await _draw(
      tester,
      origin + const Offset(1, -1),
      Offset(3.57 * surface.pixelsPerMetre, 0),
    );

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
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    await _draw(tester, origin + const Offset(1, -1), Offset(five, 0));
    await _draw(tester, origin + const Offset(1, -1), Offset(0, -five));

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
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);

    await _draw(
      tester,
      origin + const Offset(1, -1),
      Offset(5 * surface.pixelsPerMetre, 0),
    );
    expect(emitted.last.single.kind, PlanLineKind.undecided);

    final state = tester.state<PlanEditorState>(find.byType(PlanEditor));
    state.nameLast(PlanLineKind.column);
    await tester.pumpAndSettle();
    expect(emitted.last.single.kind, PlanLineKind.column);
    // Naming it does not change where it is.
    expect(emitted.last.single.lengthM, closeTo(5.0, 1e-9));
  });

  testWidgets('a plain drag draws nothing: the page keeps its drag', (
    tester,
  ) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    // No hold: the finger moves at once, so the drag belongs to whatever the
    // surface sits in and the drawing must not take it. A wall he did not mean
    // is a wall in his project.
    await tester.dragFrom(origin + const Offset(1, -1), Offset(five, 0));
    await tester.pumpAndSettle();
    await tester.dragFrom(origin + const Offset(1, -1), Offset(0, -five));
    await tester.pumpAndSettle();
    await tester.dragFrom(at + const Offset(200, 200), const Offset(0, -120));
    await tester.pumpAndSettle();

    expect(emitted, isEmpty);
    expect(surface.lines, isEmpty);
  });

  testWidgets('a hold and a drag draws, across and up alike', (tester) async {
    final emitted = await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    await _draw(tester, origin + const Offset(1, -1), Offset(five, 0));
    expect(emitted.last.single.isHorizontal, isTrue);

    // The next side starts at the end of the last one, and the finger says
    // where it goes: it is put down at that corner and dragged up.
    await _draw(tester, origin + Offset(five, -1), Offset(0, -five));
    expect(emitted.last.last.isVertical, isTrue);
    expect(emitted.last.last.lengthM, closeTo(5.0, 1e-9));
    expect(emitted.last.last.a, emitted.last.first.b);
    expect(surface.lines, hasLength(2));
  });

  testWidgets('undo and redo put the lines back in the order they were made', (
    tester,
  ) async {
    await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    await _draw(tester, origin + const Offset(1, -1), Offset(five, 0));
    await _draw(tester, origin + Offset(five, -1), Offset(0, -five));
    expect(surface.canUndo, isTrue);
    expect(surface.canRedo, isFalse);

    surface.undo();
    await tester.pumpAndSettle();
    expect(surface.lines, hasLength(1));
    expect(surface.canRedo, isTrue);

    surface.redo();
    await tester.pumpAndSettle();
    expect(surface.lines, hasLength(2));
    expect(surface.lines.last.isVertical, isTrue);

    // A new line after an undo clears the redo: the drawing is in the order it
    // was made, not two orders at once.
    surface.undo();
    await tester.pumpAndSettle();
    await _draw(tester, origin + const Offset(1, -1), Offset(0, -five));
    expect(surface.canRedo, isFalse);
    expect(surface.lines, hasLength(2));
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

  testWidgets('a chain closes when the finger comes back to its first point', (
    tester,
  ) async {
    await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    await _draw(tester, origin + const Offset(1, -1), Offset(five, 0));
    await _draw(tester, origin + Offset(five, -1), Offset(0, -five));
    await _draw(tester, origin + Offset(five, -five), Offset(-five, 0));
    expect(surface.chainOpen, isTrue);

    // The last side comes back near the first point: it snaps onto it, and the
    // chain closes rather than leaving two ends 0.20 m apart.
    await _draw(
      tester,
      origin + Offset(1, -five),
      const Offset(0.2 * 1, 0.2 * 0) + Offset(0, five),
    );
    final loop = surface.lines;
    expect(loop, hasLength(4));
    expect(loop.last.b, loop.first.a);
    expect(surface.chainOpen, isFalse);
  });

  testWidgets('finishing the chain starts the next one where the finger is', (
    tester,
  ) async {
    await _pump(tester);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final surface = tester.state<PlanEditorState>(find.byType(PlanEditor));
    final origin = at + surface.toScreen(Offset.zero);
    final five = 5 * surface.pixelsPerMetre;

    await _draw(tester, origin + const Offset(1, -1), Offset(five, 0));
    expect(surface.chainOpen, isTrue);
    surface.endChain();
    await tester.pumpAndSettle();
    expect(surface.chainOpen, isFalse);

    // A second outline, away from the first: the side starts where the finger
    // is put down, not at the end of the first chain.
    final far = origin + Offset(0, -6 * surface.pixelsPerMetre);
    await _draw(tester, far, Offset(five, 0));
    expect(surface.lines, hasLength(2));
    expect(surface.lines.last.a.dy, closeTo(surface.lines.last.b.dy, 1e-9));
    expect(surface.lines.last.a.dy, isNot(closeTo(0, 1e-9)));
  });
}
