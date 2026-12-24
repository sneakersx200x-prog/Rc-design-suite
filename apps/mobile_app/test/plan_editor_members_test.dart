// Beams and holes: the two things the drawing could not hold.
//
// A beam is a run on the beams layer and a hole is a rectangle, and both are
// written where the project keeps them as they are drawn - a member in the
// members' list, a hole in the floor's. The layer is what says which a run is,
// so there is no second field that can disagree with it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_store.dart';
import 'package:astruct/load_chain.dart' show SlabOpening;
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/plan_editor/plan_layers.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart' show WallInput;
import 'package:astruct/walls_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-plan-members');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'الكمرات والفتحات',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
    );
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  Future<void> pumpEditor(WidgetTester tester, PlanDoc initial) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanEditorScreen(key: UniqueKey(), initial: initial),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('a beam is a run on the beams layer, and not a wall', () {
    final d = PlanDoc.empty
        .addWall(Offset.zero, const Offset(6, 0), thicknessM: 0.25)
        .addBeam(const Offset(0, 3), const Offset(6, 3), widthM: 0.30);

    expect(d.runs, hasLength(2));
    expect(d.walls.map((r) => r.id), ['W1']);
    expect(d.beams.map((r) => r.id), ['B2']);
    expect(d.beams.single.layer, PlanLayer.beams);
    expect(d.beams.single.thicknessM, 0.30);
    expect(d.totalWallLengthM, 6);
    expect(d.totalBeamLengthM, 6);
    // A beam is part of what the drawing occupies: a plan that fits the walls
    // and cuts the beam off the sheet is a plan of another building.
    expect(d.bounds!.maxY, greaterThanOrEqualTo(3.0));
  });

  test('one place builds a drawing, so no edit can drop what it forgot', () {
    // move, rotate and duplicate each used to write out the lists they knew
    // about. A beam or a hole would have gone the first time somebody moved a
    // column.
    final d = PlanDoc.empty
        .addWall(Offset.zero, const Offset(6, 0), thicknessM: 0.25)
        .addBeam(const Offset(0, 3), const Offset(6, 3), widthM: 0.30)
        .addColumn(const Offset(3, 0), sizeM: 0.5)
        .addOpening(const Offset(1, 1), const Offset(2.4, 2.4));

    final moved = d.move(d.columns.single.id, const Offset(0.5, 0));
    expect(moved.beams, hasLength(1));
    expect(moved.openings, hasLength(1));
    expect(moved.walls, hasLength(1));

    final turned = d.rotate(d.beams.single.id, 90);
    expect(
      turned.openings,
      hasLength(1),
      reason: 'turning a beam keeps the hole',
    );

    final copied = d.duplicate(d.openings.single.id, const Offset(1, 1));
    expect(copied.openings, hasLength(2));
    expect(copied.openings.last.id, isNot(d.openings.single.id));
    expect(
      copied.openings.last.storeIndex,
      isNull,
      reason: 'a copy is its own hole',
    );
  });

  test('a hole is the same hole whichever corner it is drawn from', () {
    final a = PlanDoc.empty.addOpening(
      const Offset(1, 1),
      const Offset(3, 2.5),
    );
    final b = PlanDoc.empty.addOpening(
      const Offset(3, 2.5),
      const Offset(1, 1),
    );
    expect(a.openings.single.box.minX, b.openings.single.box.minX);
    expect(a.openings.single.box.maxY, b.openings.single.box.maxY);
    expect(a.totalOpeningAreaM2, closeTo(3.0, 1e-9));
    expect(a.totalOpeningAreaM2, b.totalOpeningAreaM2);

    // A slip of the finger is not a stair well.
    final tiny = a.addOpening(const Offset(0, 5), const Offset(0.05, 5.05));
    expect(identical(tiny, a), isTrue);
  });

  test('a run moved to the beams layer is a member, and its wall row goes', () {
    var d = PlanDoc.empty.addWall(
      Offset.zero,
      const Offset(6, 0),
      thicknessM: 0.25,
    );
    final id = d.walls.single.id;
    saveWallRow(const WallInput(id: 'W1', x0: 0, y0: 0, x1: 6, y1: 0, t: 250));
    d = d.withStoreId(id, 'W1');
    expect(projectWalls(), hasLength(1));

    // The layer is the kind: crossing it clears the name the other list gave it,
    // so the member is written with the members' own next name.
    d = d.withLayer(id, PlanLayer.beams);
    expect(d.walls, isEmpty);
    expect(d.beams, hasLength(1));
    expect(d.beams.single.storeId, isNull);
    expect(nextBeamId(), 'D1');
    expect(d.beams.single.layer, PlanLayer.beams);
  });

  test('a beam and a hole come back off the file they were saved in', () {
    final d = PlanDoc.empty
        .addBeam(const Offset(0, 3), const Offset(6, 3), widthM: 0.30)
        .addOpening(const Offset(1, 1), const Offset(2, 3));
    final back = PlanDoc.fromJson(d.toJson());
    expect(back.beams, hasLength(1));
    expect(back.beams.single.lengthM, closeTo(6, 1e-9));
    expect(back.openings, hasLength(1));
    expect(back.openings.single.box.width, closeTo(1, 1e-9));
  });

  testWidgets('a beam drawn on the screen is a member row, not a wall', (
    tester,
  ) async {
    await pumpEditor(tester, PlanDoc.empty);
    await tester.tap(find.text('BEAM'));
    await tester.pumpAndSettle();

    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-70, 20));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(70, 20));
    await tester.pumpAndSettle();

    final members = projectBeams() ?? const <BeamInput>[];
    expect(
      members,
      hasLength(1),
      reason: 'the member is written as it is drawn',
    );
    expect(members.single.id, 'D1');
    expect(members.single.lengthM, greaterThan(0.5));
    expect(projectWalls(), isNull, reason: 'a beam is not a wall row');

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('the counter follows the drawing, it is not read once', (
    tester,
  ) async {
    // The numbers over the sheet are read from the drawing on every build. A
    // count taken when the screen opened says 0W while two walls are on the
    // sheet, and a count that lags is a count nobody trusts.
    await pumpEditor(tester, PlanDoc.empty);
    expect(find.text('0W · 0C'), findsOneWidget);

    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-80, 40));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(80, 40));
    await tester.pumpAndSettle();
    expect(find.text('1W · 0C'), findsOneWidget);

    await tester.tap(find.text('BEAM'));
    await tester.pumpAndSettle();
    final box2 = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box2.center + const Offset(-80, -60));
    await tester.pumpAndSettle();
    await tester.tapAt(box2.center + const Offset(80, -60));
    await tester.pumpAndSettle();
    expect(find.text('1W · 1B · 0C'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('a hole deleted outside the drawing stays deleted', (
    tester,
  ) async {
    // The drawing does not keep its own copy of the holes and write the list
    // back. A user who deletes a hole on the slabs screen and finds it on the
    // plan again has deleted nothing, which is worse than not being able to
    // delete it.
    AppState.instance.setOpenings(const [
      SlabOpening(x0: 1, y0: 1, x1: 3, y1: 3),
      SlabOpening(x0: 5, y0: 5, x1: 7, y1: 6),
    ]);
    await pumpEditor(tester, PlanDoc.empty);
    expect(AppState.instance.openings, hasLength(2));

    // Somebody else's screen deletes the first hole while this one is open.
    AppState.instance.setOpenings(const [
      SlabOpening(x0: 5, y0: 5, x1: 7, y1: 6),
    ]);

    // The drawing draws: a wall, which writes the walls' list and nothing else.
    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-80, 40));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(80, 40));
    await tester.pumpAndSettle();

    // And now the drawing writes a hole of its own: the write is that one
    // change, not the list this screen remembered.
    await tester.tap(find.text('HOLE'));
    await tester.pumpAndSettle();
    final box2 = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box2.center + const Offset(-110, -90));
    await tester.pumpAndSettle();
    await tester.tapAt(box2.center + const Offset(90, 70));
    await tester.pumpAndSettle();

    final holes = AppState.instance.openings;
    expect(
      holes,
      hasLength(2),
      reason: 'the deleted hole did not come back, and the new one is there',
    );
    expect(holes.first.x0, 5, reason: 'the other hole is untouched and first');
    expect(holes.last.x0, isNot(1), reason: 'the hole that went is not back');

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('a hole drawn on the screen is a hole in the floor', (
    tester,
  ) async {
    await pumpEditor(tester, PlanDoc.empty);
    await tester.tap(find.text('HOLE'));
    await tester.pumpAndSettle();

    final box = tester.getRect(find.byType(CustomPaint).first);
    await tester.tapAt(box.center + const Offset(-110, -90));
    await tester.pumpAndSettle();
    await tester.tapAt(box.center + const Offset(90, 70));
    await tester.pumpAndSettle();

    final paint = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .firstWhere((c) => c.painter is PlanPainter);
    final d = (paint.painter! as PlanPainter).doc;
    expect(d.openings, hasLength(1), reason: 'the hole is on the drawing');
    expect(d.totalOpeningAreaM2, greaterThan(0.5));
    final holes = AppState.instance.openings;
    expect(holes, hasLength(1), reason: 'the hole is written as it is drawn');
    expect(holes.single.x1, greaterThan(holes.single.x0));
    expect(holes.single.y1, greaterThan(holes.single.y0));

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
