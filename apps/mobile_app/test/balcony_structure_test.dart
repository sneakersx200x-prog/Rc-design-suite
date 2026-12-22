import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';

// A cantilever is drawn with the beam that carries it and the corbels it sits
// on, both from the model. A balcony slab alone reads as a plate in the air.

void main() {
  test('each balcony carries an edge beam on three sides and two corbels', () {
    final m = BuildingModel();
    final boxes = buildBuildingBoxes(m);
    final balconies = boxes.where((b) => b.kind == 'balcony').toList();
    expect(balconies.length, m.floors, reason: 'one per storey');

    for (final bal in balconies) {
      // The three edge-beam pieces sit under this balcony's slab, inside its
      // own footprint.
      final edges = boxes.where(
        (b) =>
            b.kind == 'beam' &&
            (b.z1 - bal.z0).abs() < 1e-6 &&
            b.x0 >= bal.x0 - 1e-6 &&
            b.x1 <= bal.x1 + 1e-6 &&
            b.y0 >= bal.y0 - 1e-6 &&
            b.y1 <= bal.y1 + 1e-6,
      );
      expect(edges.length, 3, reason: 'front and two sides at z ${bal.z0}');
      // The corbels hang under the edge beam at the two column faces, and their
      // width is the model's own column size.
      final corbels = boxes.where(
        (b) =>
            b.kind == 'column' &&
            (b.z1 - (bal.z0 - 0.20)).abs() < 1e-6 &&
            b.x0 >= bal.x0 - m.columnSideM &&
            b.x1 <= bal.x1 + m.columnSideM,
      );
      expect(corbels.length, 2);
      for (final c in corbels) {
        expect(
          c.x1 - c.x0,
          closeTo(m.columnSideM, 1e-9),
          reason: 'the corbel is the column wide, not a guessed number',
        );
      }
    }
  });
}
