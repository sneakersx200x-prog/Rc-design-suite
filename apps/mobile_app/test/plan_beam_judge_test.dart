import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_store.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/columns_store.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

import 'app_frame.dart';

// The judge for a member drawn by hand: the line he drew in 2D is the member the
// model carries and the 3D draws, along the same run, to the millimetre.
//
// Count is not the check, and neither is length alone: a member 5.00 m long
// between the wrong two columns is a different member. So the check is the run -
// both ends - and the box the 3D painter draws around it.

const double _w = 360, _h = 800;

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-plan-beam');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  Future<void> saveProject(WidgetTester tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      await AppState.instance.createProject(
        name: 'كمرة مرسومة',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 3,
        storeyHeightM: 3.1,
      );
      // The design load the test designs on, written as the seven inputs a
      // project stores: the project is handed loads, not a factored result.
      putLoadsFor(AppState.instance.project!, 10);
      // A column the grid does not place, standing on the grid line y = 6
      // between the columns at x = 5 and x = 10.
      saveColumnRow(const ColumnInput(id: 'P1', x: 7.25, y: 6.0));
      await AppState.instance.flush();
    });
  }

  Future<PlanEditorState> openSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(_w * 3, _h * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const PlanScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 14 && find.byType(PlanEditor).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byType(PlanEditor));
    await tester.pumpAndSettle();
    return tester.state<PlanEditorState>(find.byType(PlanEditor));
  }

  Future<void> draw(
    WidgetTester tester,
    PlanEditorState s,
    Offset from,
    Offset to,
  ) async {
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final finger = await tester.startGesture(at + s.toScreen(from));
    await tester.pump(const Duration(milliseconds: 260));
    await finger.moveBy(s.toScreen(to) - s.toScreen(from));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
  }

  List<String> texts(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .toList();

  testWidgets('a member drawn from a grid column to a placed column is the '
      'member the 3D draws', (tester) async {
    await saveProject(tester);
    final s = await openSurface(tester);

    // From the grid column at (5, 6) to the placed column at (7.25, 6).
    await draw(tester, s, const Offset(5, 6), const Offset(7.25, 6));
    await tester.tap(find.text('beam'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => AppState.instance.flush());
    await tester.pumpAndSettle();

    final rows = projectBeams() ?? const <BeamInput>[];
    expect(rows, hasLength(1));
    expect(rows.single.x0, 5.0);
    expect(rows.single.y0, 6.0);
    expect(rows.single.x1, 7.25);
    expect(rows.single.y1, 6.0);

    final model = AppState.instance.model;
    final beams = model.drawnBeams ?? const <DrawnBeam>[];
    expect(beams, hasLength(1));
    expect(beams.single.id, 'D1');

    // The surface draws it: the member is on the editor's own line list, which
    // is what the painter paints, so the drawing and the project agree.
    final onSurface = s.lines
        .where((l) => l.kind == PlanLineKind.beam)
        .toList();
    expect(onSurface, hasLength(1));
    expect(onSurface.single.a, const Offset(5, 6));
    expect(onSurface.single.b, const Offset(7.25, 6));

    // The sentence: every end on a column, said in words.
    final said = texts(tester)
        .firstWhere((t) => t.contains('members drawn'), orElse: () => '');
    // ignore: avoid_print
    print('MEMBER SAID: $said');
    expect(said, contains('1'));
    expect(said, contains('every end on a column'));

    // The box the 3D painter draws: the same run, to the millimetre, and the
    // model's own beam width and depth.
    final boxes = buildBuildingBoxes(
      model,
      onlyFloor: 0,
    ).where((b) => b.kind == 'beam').toList();
    final bw = model.beamWidthM / 2;
    // The run he drew: from 5.00 to 7.25 along y = 6.00, so the box's long side
    // is 2.25 m and its cross side is the beam width.
    final match = boxes.where((b) {
      final w = b.x1 - b.x0, h = b.y1 - b.y0;
      return (b.x0 - 5.0).abs() < 1e-9 &&
          (b.x1 - 7.25).abs() < 1e-9 &&
          (b.y0 - (6.0 - bw)).abs() < 1e-9 &&
          (b.y1 - (6.0 + bw)).abs() < 1e-9 &&
          (w - 2.25).abs() < 1e-9 &&
          (h - bw * 2).abs() < 1e-9;
    }).toList();
    // ignore: avoid_print
    print(
      'MEMBER JUDGE boxes=${boxes.length} matchingRun=${match.length} '
      'run=${(2.25).toStringAsFixed(6)}',
    );
    expect(match, hasLength(1), reason: 'the 3D draws the member he drew');
  });

  testWidgets('a member with a free end names the point, and does not close', (
    tester,
  ) async {
    await saveProject(tester);
    final s = await openSurface(tester);

    // One end on the placed column at (7.25, 6.00), one end in the middle of
    // nothing.
    await draw(tester, s, const Offset(7.25, 6.0), const Offset(2.5, 3.0));
    await tester.tap(find.text('beam'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => AppState.instance.flush());
    await tester.pumpAndSettle();

    final said = texts(tester)
        .firstWhere((t) => t.contains('nothing carries'), orElse: () => '');
    // ignore: avoid_print
    print('MEMBER GAP SAID: $said');
    expect(said, contains('D1'));
    expect(said, contains('(2.50, 3.00)'));
  });
}
