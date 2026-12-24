import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/plan_editor.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

import 'app_frame.dart';

// The judge for the free drawing: what he drew in 2D and what the 3D stands on
// are the same building - the same number of walls, each the same length to the
// millimetre, each at the same angle, and the floor the same area.
//
// Length and count alone are not enough: a rectangle whose sides are swapped
// has the same count and the same total length and a different shape, so every
// wall's direction is checked against the side it came from.

const double _w = 360, _h = 800;

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-outline');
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
        name: 'الرسم الحر',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 5,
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

  /// One side of the outline: hold until the surface answers, then drag.
  Future<void> side(
    WidgetTester tester,
    PlanEditorState s,
    Offset from,
    Offset to,
  ) async {
    final at = tester.getTopLeft(find.byType(PlanEditor));
    final finger = await tester.startGesture(at + s.toScreen(from));
    await tester.pump(const Duration(milliseconds: 260));
    final delta = s.toScreen(to) - s.toScreen(from);
    await finger.moveBy(delta);
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
  }

  testWidgets('the outline he drew is the outline the 3D stands on', (
    tester,
  ) async {
    await saveProject(tester);
    final s = await openSurface(tester);

    // A 4.00 by 3.00 m rectangle, drawn one side at a time and closed back on
    // the first corner.
    const p0 = Offset(2, 2);
    const p1 = Offset(6, 2);
    const p2 = Offset(6, 5);
    const p3 = Offset(2, 5);
    await side(tester, s, p0, p1);
    await side(tester, s, p1, p2);
    await side(tester, s, p2, p3);
    await side(tester, s, p3, p0);

    expect(s.lines, hasLength(4));
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    final closed = texts.firstWhere(
      (t) => t.contains('closed outline'),
      orElse: () => '',
    );
    // ignore: avoid_print
    print('SHAPE: $closed');
    expect(closed, contains('4 sides'));
    expect(closed, contains('12.00 m2'));

    await tester.tap(find.text('write the outline'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => AppState.instance.flush());
    await tester.pumpAndSettle();

    // What the 3D draws, read from the same model the 3D painter reads.
    final walls = AppState.instance.model.walls ?? const <WallNode>[];
    expect(walls, hasLength(4), reason: 'one wall per drawn side');

    double angleOf(double x0, double y0, double x1, double y1) =>
        math.atan2(y1 - y0, x1 - x0) * 180 / math.pi;

    final drawn = [
      for (final l in [
        [p0, p1],
        [p1, p2],
        [p2, p3],
        [p3, p0],
      ])
        (
          length: (l[1] - l[0]).distance,
          angle: angleOf(l[0].dx, l[0].dy, l[1].dx, l[1].dy),
        ),
    ];

    var totalDrawn = 0.0, totalModel = 0.0;
    for (final d in drawn) {
      totalDrawn += d.length;
      // The model's wall with this length and this direction, to the
      // millimetre and to a thousandth of a degree.
      final match = walls.where((w) {
        final len = math.sqrt(
          math.pow(w.x1 - w.x0, 2) + math.pow(w.y1 - w.y0, 2),
        );
        final ang = angleOf(w.x0, w.y0, w.x1, w.y1);
        return (len - d.length).abs() < 1e-6 && (ang - d.angle).abs() < 1e-3;
      }).toList();
      expect(
        match,
        hasLength(1),
        reason:
            'a drawn side of ${d.length.toStringAsFixed(3)} m at '
            '${d.angle.toStringAsFixed(1)}° has one wall in the model',
      );
    }
    for (final w in walls) {
      totalModel += math.sqrt(
        math.pow(w.x1 - w.x0, 2) + math.pow(w.y1 - w.y0, 2),
      );
    }
    // ignore: avoid_print
    print(
      'JUDGE walls=${walls.length} drawnTotal=${totalDrawn.toStringAsFixed(6)} '
      'modelTotal=${totalModel.toStringAsFixed(6)}',
    );
    expect(totalModel, closeTo(totalDrawn, 1e-9));

    // Every wall is on a 90 degree grid, and the two directions are both there.
    final angles = [
      for (final w in walls)
        ((angleOf(w.x0, w.y0, w.x1, w.y1) + 360) % 180).round(),
    ];
    expect(angles.where((a) => a == 0), hasLength(2));
    expect(angles.where((a) => a == 90), hasLength(2));
  });

  testWidgets('three sides say how far the outline is from closing', (
    tester,
  ) async {
    await saveProject(tester);
    final s = await openSurface(tester);
    // Three sides of the 4.00 by 3.00 rectangle, and the left side left out.
    const p0 = Offset(2, 2);
    const p1 = Offset(6, 2);
    const p2 = Offset(6, 5);
    const p3 = Offset(2, 5);
    await side(tester, s, p0, p1);
    await side(tester, s, p1, p2);
    await side(tester, s, p2, p3);

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    final open = texts.firstWhere(
      (t) => t.contains('not closed'),
      orElse: () => '',
    );
    // ignore: avoid_print
    print('SHAPE: $open');
    expect(open, contains('not closed'));
    // The number is what lets him close it: the left side is 3.00 m.
    expect(open, contains('gap of 3.00 m'));
    expect(open, contains('(2.00, 5.00)'));
    expect(open, contains('(2.00, 2.00)'));
  });
}
