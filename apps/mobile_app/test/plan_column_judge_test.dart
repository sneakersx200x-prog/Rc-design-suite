import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

import 'app_frame.dart';

// The judge for a column placed by hand: what he held in 2D and what the 3D
// stands on are the same column, at the same place.
//
// Count is not the check. A model that put the column on the nearest grid point
// would have the right number of columns and the wrong building, so the check is
// the position, to the millimetre, read from the same list the 3D painter reads.

const double _w = 360, _h = 800;

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-plan-column');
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
        name: 'عمود بالرسم',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 3,
        storeyHeightM: 3.1,
      );
      // The design load the test designs on, written as the seven inputs a
      // project stores: the project is handed loads, not a factored result.
      putLoadsFor(AppState.instance.project!, 10);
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

  List<String> texts(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .toList();

  testWidgets('a column placed on the plan stands there in the model and in '
      'the 3D', (tester) async {
    await saveProject(tester);
    final s = await openSurface(tester);

    // A hold that does not move: a point, at 7.25 m across and 4.25 m up. The
    // grid's lines are at 0, 5, 10 and 0, 6, so this is not a grid column.
    const spot = Offset(7.25, 4.25);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final finger = await tester.startGesture(at + s.toScreen(spot));
    await tester.pump(const Duration(milliseconds: 260));
    await finger.up();
    await tester.pumpAndSettle();

    expect(s.lastPoint, isNotNull, reason: 'the hold leaves a point');
    final asked = texts(tester)
        .firstWhere((t) => t.contains('place a column'), orElse: () => '');
    // ignore: avoid_print
    print('COLUMN CHIP: $asked');
    expect(asked, contains('(7.25, 4.25)'));

    await tester.tap(find.text('column'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => AppState.instance.flush());
    await tester.pumpAndSettle();

    // What the 3D stands on, read from the model the painter reads.
    final model = AppState.instance.model;
    final drawn = model.drawnColumns ?? const <DrawnColumn>[];
    expect(drawn, hasLength(1), reason: 'one column placed, one in the model');
    final c = drawn.single;
    expect(c.xM, closeTo(7.25, 1e-9));
    expect(c.yM, closeTo(4.25, 1e-9));
    expect(c.cellM2, greaterThan(0));
    expect(c.kind, 'interior');
    // The grid's own columns are still the grid's: the drawing adds, it does not
    // replace, and the grid did not move.
    expect(model.columns, hasLength(12));

    // The boxes the 3D painter draws, which is the list the picture comes from.
    final boxes = buildBuildingBoxes(
      model,
      onlyFloor: 0,
    ).where((b) => b.kind == 'column').toList();
    final half = model.columnSideM / 2;
    final there = boxes.where((b) {
      final cx = (b.x0 + b.x1) / 2, cy = (b.y0 + b.y1) / 2;
      return (cx - 7.25).abs() < 1e-9 && (cy - 4.25).abs() < 1e-9;
    }).toList();
    // ignore: avoid_print
    print(
      'COLUMN JUDGE boxes=${boxes.length} at(7.25,4.25)=${there.length} '
      'side=${(there.isEmpty ? 0.0 : there.single.x1 - there.single.x0).toStringAsFixed(3)}',
    );
    expect(there, hasLength(1), reason: 'the 3D draws a column there');
    expect(there.single.x1 - there.single.x0, closeTo(half * 2, 1e-9));

    // And the screen says which source it used, in words.
    final source = texts(tester)
        .firstWhere((t) => t.contains('placed on the plan'), orElse: () => '');
    // ignore: avoid_print
    print('COLUMN SOURCE: $source');
    expect(source, contains('12 from the grid'));
    expect(source, contains('1 placed on the plan'));
  });

  testWidgets('a column held on a grid point is the grid column, not a second '
      'one', (tester) async {
    await saveProject(tester);
    final s = await openSurface(tester);

    const spot = Offset(5.0, 6.0);
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final finger = await tester.startGesture(at + s.toScreen(spot));
    await tester.pump(const Duration(milliseconds: 260));
    await finger.up();
    await tester.pumpAndSettle();
    await tester.tap(find.text('column'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => AppState.instance.flush());
    await tester.pumpAndSettle();

    final model = AppState.instance.model;
    expect(model.drawnColumns ?? const <DrawnColumn>[], isEmpty);
    expect(model.columns, hasLength(12));
    // The screen says the column it placed is the one already there, rather
    // than showing a second column at the same point.
    final line = texts(tester)
        .firstWhere((t) => t.contains('placed on the plan'), orElse: () => '');
    // ignore: avoid_print
    print('COLUMN SOURCE on grid: $line');
    expect(line, contains('12'));
    expect(line, contains('none was added'));
  });

  testWidgets('the model without a placed column is the grid, unchanged', (
    tester,
  ) async {
    await saveProject(tester);
    final m = AppState.instance.model;
    expect(m.drawnColumns, isNull);
    final boxes = buildBuildingBoxes(
      m,
      onlyFloor: 0,
    ).where((b) => b.kind == 'column').length;
    // ignore: avoid_print
    print('COLUMN JUDGE grid only: boxes=$boxes');
    expect(boxes, math.max(m.columns.length, 0));
  });
}
