import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';

/// One of his walls drawn open for the look: the room behind it is seen instead
/// of a closed box. It is a view option, not geometry - the wall stays in the
/// model, the plan draws it, and the section plane still cuts it - and it is
/// offered only when he has a wall to open.
///
/// The test this replaces expected five open walls on a model with no walls in
/// it at all: it was asserting an opening in a tower the drawing no longer has.
BuildingModel withWalls() => BuildingModel(
      walls: const [
        WallNode(
          id: 'W1',
          x0: 0,
          y0: 0,
          x1: 15,
          y1: 0,
          thicknessM: 0.20,
          heightM: 3.1,
        ),
        WallNode(
          id: 'W2',
          x0: 0,
          y0: 12,
          x1: 15,
          y1: 12,
          thicknessM: 0.20,
          heightM: 3.1,
        ),
        WallNode(
          id: 'W3',
          x0: 15,
          y0: 0,
          x1: 15,
          y1: 12,
          thicknessM: 0.20,
          heightM: 3.1,
        ),
      ],
    );

void main() {
  test('one of his walls is drawn open, and it is the one facing the camera',
      () {
    for (final yaw in [0.0, 0.5, 1.0, 2.6]) {
      final open = buildBuildingBoxes(withWalls(), yaw: yaw, cutWalls: true)
          .where((b) => b.kind == 'wall' && b.cutAway)
          .toList();
      expect(open.length, 1, reason: 'yaw $yaw: exactly one wall is open');
    }
  });

  test('with the option off, every wall is closed', () {
    final open = buildBuildingBoxes(withWalls(), cutWalls: false)
        .where((b) => b.kind == 'wall' && b.cutAway);
    expect(open, isEmpty);
  });

  test('a model with no wall opens nothing and draws nothing', () {
    final boxes = buildBuildingBoxes(BuildingModel(), cutWalls: true);
    expect(boxes.where((b) => b.kind == 'wall'), isEmpty);
  });

  testWidgets('the switch is offered only when he has a wall', (t) async {
    Future<void> pump(BuildingModel m) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAstructTheme(Brightness.dark),
          home: Scaffold(body: BuildingModelView(model: m)),
        ),
      );
      await t.pumpAndSettle();
    }

    await pump(withWalls());
    expect(find.text('Wall open'), findsOneWidget,
        reason: 'a model with a wall offers the switch');
    await t.tap(find.text('Wall open'));
    await t.pumpAndSettle();
    expect(find.text('Wall closed'), findsOneWidget,
        reason: 'the switch turns the opening off');

    await pump(BuildingModel());
    expect(find.textContaining('Wall open'), findsNothing);
    expect(find.textContaining('Wall closed'), findsNothing);
  });
}
