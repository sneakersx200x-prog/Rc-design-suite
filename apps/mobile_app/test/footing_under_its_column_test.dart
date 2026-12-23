import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/model_footings.dart';

// Every footing is drawn under the column it carries, and every column has one.
//
// A picture of the model showed what read like a pad slipped outside the column
// line, and a reading of a picture is exactly the kind of evidence that has been
// wrong before. This counts instead: the box the view draws for a pad must have
// the same centre in plan as the box it draws for the column, to the millimetre,
// and a pad with no column, or a column with no pad, fails by name.

/// A model of the app's own shape: a grid of columns with a pad under each.
BuildingModel _modelWithPads() {
  final base = BuildingModel(floors: 3);
  return BuildingModel(
    floors: 3,
    xSpans: base.xSpans,
    ySpans: base.ySpans,
    footings: [
      for (final c in base.columns)
        FootingNode(
          id: c.id,
          // A pad is placed at its column, by its own centre: that is the rule
          // the drawing is allowed to assume.
          xM: c.xM,
          yM: c.yM,
          widthM: 2.2,
          lengthM: 2.6,
          depthM: 0.6,
          columnId: c.id,
        ),
    ],
  );
}

void main() {
  test('every pad the view draws is centred on its column', () {
    final model = _modelWithPads();
    final boxes = buildBuildingBoxes(model);
    final pads = boxes.where((b) => b.kind == 'footing').toList();
    final columns = boxes.where((b) => b.kind == 'column').toList();

    expect(pads.length, model.footings!.length);
    expect(columns.length, greaterThanOrEqualTo(pads.length));

    final byId = {for (final c in model.columns) c.id: c};
    for (final f in model.footings!) {
      final column = byId[f.columnId ?? f.id];
      expect(column, isNotNull, reason: 'pad ${f.id} names no column');
      // The pad's own centre and the column's own centre, in metres.
      expect(
        f.xM,
        closeTo(column!.xM, 1e-9),
        reason: 'pad ${f.id} is off its column in X',
      );
      expect(
        f.yM,
        closeTo(column.yM, 1e-9),
        reason: 'pad ${f.id} is off its column in Y',
      );
    }

    // And the boxes themselves: each pad's plan centre is a column's centre.
    final columnCentres = [
      for (final c in model.columns)
        '${c.xM.toStringAsFixed(6)},${c.yM.toStringAsFixed(6)}',
    ];
    for (final b in pads) {
      final cx = (b.x0 + b.x1) / 2;
      final cy = (b.y0 + b.y1) / 2;
      expect(
        columnCentres,
        contains('${cx.toStringAsFixed(6)},${cy.toStringAsFixed(6)}'),
        reason:
            'a pad is drawn at ($cx, $cy), which is no column centre in this '
            'model',
      );
    }
  });

  test('no pad is drawn for a column the model does not have', () {
    // A pad whose code names a column that is not there has no place to be
    // drawn: it must not appear at a guessed position.
    final model = BuildingModel(
      floors: 3,
      footings: const [
        FootingNode(
          id: 'C99',
          xM: 0,
          yM: 0,
          widthM: 2.2,
          lengthM: 2.6,
          depthM: 0.6,
        ),
      ],
    );
    final pads = buildBuildingBoxes(model)
        .where((b) => b.kind == 'footing')
        .toList();
    expect(pads, isEmpty, reason: 'a pad with no column was drawn anyway');
  });

  test('the picture in the goldens carries no footing at all', () {
    // The default model the 3D screen is photographed with holds no footings,
    // so no block in that picture can be one. Said here so the next reading of
    // the picture starts from the model rather than from the eye.
    final bare = BuildingModel(floors: 5);
    expect(bare.footings, isNull);
    final pads = buildBuildingBoxes(bare)
        .where((b) => b.kind == 'footing')
        .toList();
    expect(pads, isEmpty);
  });

  test('the app own placement puts every designed pad on its column', () {
    // This is the path the app takes: the footings are designed, then placed by
    // footingsOnModel, and the drawing reads that placement.
    final model = BuildingModel(floors: 3);
    final design = footingsForModel(model);
    final placed = footingsOnModel(model, design);
    expect(
      placed.unresolved,
      isEmpty,
      reason: 'a pad names a column that is not in the model',
    );
    expect(placed.shared, isEmpty, reason: 'two pads claim one column');
    final byId = {for (final c in model.columns) c.id: c};
    for (final pad in placed.pads) {
      final column = byId[pad.columnId];
      expect(column, isNotNull, reason: 'pad ${pad.id} resolved to no column');
      expect(
        pad.xM,
        closeTo(column!.xM, 1e-9),
        reason: 'pad ${pad.id} off in X',
      );
      expect(
        pad.yM,
        closeTo(column.yM, 1e-9),
        reason: 'pad ${pad.id} off in Y',
      );
    }
  });
}
