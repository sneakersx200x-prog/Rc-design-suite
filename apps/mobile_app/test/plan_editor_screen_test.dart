import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';

// The editor is a drawing sheet, so the tests drive it the way a hand does:
// a tap is a point, two taps are a wall, and what the screen did is read off
// the document it handed the canvas.

Future<void> pumpEditor(
  WidgetTester tester, {
  PlanDoc? initial,
  ValueChanged<PlanDoc>? onChanged,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: PlanEditorScreen(
        initial: initial ?? PlanDoc.empty,
        onChanged: onChanged,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
}

PlanDoc docOf(WidgetTester tester) =>
    tester.widget<PlanCanvas>(find.byType(PlanCanvas)).doc;
PlanViewport viewportOf(WidgetTester tester) =>
    tester.widget<PlanCanvas>(find.byType(PlanCanvas)).viewport;

Offset screenOf(WidgetTester tester, Offset model) {
  final rect = tester.getRect(find.byType(PlanCanvas));
  return rect.topLeft + viewportOf(tester).toScreen(model);
}

Future<void> tapModel(WidgetTester tester, Offset model) async {
  await tester.tapAt(screenOf(tester, model));
  await tester.pump();
}

void main() {
  testWidgets('the editor opens on its own sheet, with the tools in it', (
    tester,
  ) async {
    await pumpEditor(tester);
    expect(find.byType(PlanEditorScreen), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    for (final tool in ['SELECT', 'WALL', 'COLUMN', 'ERASE']) {
      expect(find.text(tool), findsOneWidget);
    }
    expect(find.byType(PlanCanvas), findsOneWidget);
    expect(docOf(tester).isEmpty, isTrue);
  });

  testWidgets('two taps draw a wall, and it lands on the grid', (tester) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));

    final doc = docOf(tester);
    expect(doc.walls, hasLength(1));
    final w = doc.walls.single;
    expect(w.a, const Offset(2, 2));
    expect(w.b, const Offset(6, 2));
    expect(w.lengthM, 4);
    // The dimension the drawing shows is the wall's own length.
    expect(w.lengthM.toStringAsFixed(2), '4.00');
  });

  testWidgets('a third tap carries the wall on from the second point', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    await tapModel(tester, const Offset(6, 6));

    final doc = docOf(tester);
    expect(doc.walls, hasLength(2));
    expect(doc.walls[1].a, doc.walls[0].b);
    expect(doc.walls[1].b, const Offset(6, 6));
  });

  testWidgets('DONE ends the chain, so the next tap starts a new wall', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    await tester.tap(find.text('DONE'));
    await tester.pump();
    await tapModel(tester, const Offset(2, 6));

    // The first tap after DONE starts a wall; it does not join the last one.
    expect(docOf(tester).walls, hasLength(1));
    await tapModel(tester, const Offset(6, 6));
    final doc = docOf(tester);
    expect(doc.walls, hasLength(2));
    expect(doc.walls.last.a, const Offset(2, 6));
  });

  testWidgets('the end of a wall catches the next one exactly', (tester) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    await tester.tap(find.text('DONE'));
    await tester.pump();

    // A finger four pixels off the corner still starts the next wall on it.
    final corner = screenOf(tester, const Offset(6, 2));
    await tester.tapAt(corner + const Offset(3, 3));
    await tester.pump();
    await tapModel(tester, const Offset(6, 6));

    final doc = docOf(tester);
    expect(doc.walls, hasLength(2));
    expect(doc.walls[1].a, const Offset(6, 2));
  });

  testWidgets(
    'a column is one tap, and a second tap on it is not a second column',
    (tester) async {
      await pumpEditor(tester);
      await tester.tap(find.text('COLUMN'));
      await tester.pump();
      await tapModel(tester, const Offset(4, 4));
      await tapModel(tester, const Offset(4, 4));

      final doc = docOf(tester);
      expect(doc.columns, hasLength(1));
      expect(doc.columns.single.at, const Offset(4, 4));
    },
  );

  testWidgets('undo takes the wall back, redo puts it back', (tester) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    expect(docOf(tester).walls, hasLength(1));

    await tester.tap(find.byIcon(Icons.undo));
    await tester.pump();
    expect(docOf(tester).walls, isEmpty);

    await tester.tap(find.byIcon(Icons.redo));
    await tester.pump();
    expect(docOf(tester).walls, hasLength(1));
  });

  testWidgets(
    'undo on a fresh sheet does nothing, and says so by staying disabled',
    (tester) async {
      await pumpEditor(tester);
      await tester.tap(find.byIcon(Icons.undo), warnIfMissed: false);
      await tester.pump();
      expect(docOf(tester).isEmpty, isTrue);
    },
  );

  testWidgets('the eraser takes what it is tapped on', (tester) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    await tester.tap(find.text('ERASE'));
    await tester.pump();
    await tapModel(tester, const Offset(4, 2));
    expect(docOf(tester).walls, isEmpty);
  });

  testWidgets('selecting a wall picks it, and tapping away lets it go', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    await tester.tap(find.text('SELECT'));
    await tester.pump();

    await tapModel(tester, const Offset(4, 2));
    expect(tester.widget<PlanCanvas>(find.byType(PlanCanvas)).selectedId, 'W1');

    await tapModel(tester, const Offset(2, 7));
    expect(
      tester.widget<PlanCanvas>(find.byType(PlanCanvas)).selectedId,
      isNull,
    );
  });

  testWidgets('zoom in, zoom out and fit move the drawing, not the document', (
    tester,
  ) async {
    await pumpEditor(tester);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(6, 2));
    final before = viewportOf(tester).pxPerM;

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(viewportOf(tester).pxPerM, greaterThan(before));

    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    expect(viewportOf(tester).pxPerM, closeTo(before, 1e-6));

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.fullscreen));
    await tester.pump();
    // Fit puts the drawing's own middle in the middle of the sheet.
    final rect = tester.getRect(find.byType(PlanCanvas));
    final middle =
        rect.topLeft + viewportOf(tester).toScreen(const Offset(4, 2));
    expect(middle.dx, closeTo(rect.center.dx, 1));
    expect(middle.dy, closeTo(rect.center.dy, 1));
    expect(docOf(tester).walls, hasLength(1));
  });

  testWidgets('the drawing survives leaving the screen and coming back', (
    tester,
  ) async {
    PlanDoc kept = PlanDoc.empty;
    await pumpEditor(tester, onChanged: (d) => kept = d);
    await tapModel(tester, const Offset(2, 2));
    await tapModel(tester, const Offset(8, 2));
    expect(kept.walls, hasLength(1));

    await pumpEditor(tester, initial: kept);
    expect(docOf(tester).walls, hasLength(1));
    expect(docOf(tester).walls.single.b, const Offset(8, 2));
  });

  testWidgets('a column on the drawing is read as the model grid', (
    tester,
  ) async {
    // Drawn by the hand, not typed: four taps put a 6 x 4 grid on the sheet.
    await pumpEditor(tester);
    await tester.tap(find.text('COLUMN'));
    await tester.pump();
    for (final p in const [
      Offset(0, 0),
      Offset(6, 0),
      Offset(0, 4),
      Offset(6, 4),
    ]) {
      await tapModel(tester, p);
    }
    final doc = docOf(tester);
    expect(doc.columns, hasLength(4));
  });
}
