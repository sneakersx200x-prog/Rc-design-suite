import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// Can a man SEE the flights, or only the wall that was opened for them?
//
// The wall test answers the wrong question: it holds that exactly one tower wall
// is drawn open, which stays true while the flights sit behind a beam or the
// slab band of the floor above and nobody can see them. This one asks the
// question that matters on the screen: in the order the painter draws, is
// anything drawn over the stair?
//
// It fails if the ordering is removed. That is deliberate: at 210 degrees the
// line of sight from the lowest flight crosses a beam of the entry side at
// storey one, so no opening in the tower's walls clears it, and the flights are
// only visible because the stair is drawn last, through the structure.

bool _isStair(B3Box b) => b.kind == 'stair' || b.kind == 'landing';

void main() {
  test('nothing is drawn over the flights at any angle', () {
    final model = BuildingModel();
    for (var deg = 0; deg < 360; deg += 15) {
      final yaw = deg * math.pi / 180;
      final boxes = buildBuildingBoxes(model, yaw: yaw);
      final order = painterOrder(boxes, yaw);
      final lastOther = order.lastIndexWhere((b) => !_isStair(b));
      final firstStair = order.indexWhere(_isStair);
      expect(
        firstStair,
        greaterThan(lastOther),
        reason: 'at $deg degrees something is painted over the flights',
      );
    }
  });

  test(
    'with the cut-away off the stair is not lifted, so the test can fail',
    () {
      final model = BuildingModel();
      final solid = [
        for (final b in buildBuildingBoxes(model, yaw: 0))
          if (b.cutAway)
            B3Box(b.kind, b.x0, b.x1, b.y0, b.y1, b.z0, b.z1)
          else
            b,
      ];
      final order = painterOrder(solid, 0);
      final lastOther = order.lastIndexWhere((b) => !_isStair(b));
      final firstStair = order.indexWhere(_isStair);
      expect(
        firstStair,
        lessThan(lastOther),
        reason: 'with every wall solid the stair must sort among the rest',
      );
    },
  );
}
