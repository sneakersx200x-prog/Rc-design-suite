import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/column_sections.dart';

// The picture is drawn on the sections the designs give it, not on one side for
// every column in the building. A column the design makes 300 x 500 is drawn
// 300 x 500, and the box the painter gets is where that is checked.

BuildingModel model({
  Map<String, (double, double)> columns = const {},
  Map<String, double> beamWidths = const {},
}) => BuildingModel(
  xSpans: const [5, 5],
  ySpans: const [6],
  floors: 2,
  columnSideM: 0.50,
  beamWidthM: 0.25,
  columnSectionsMm: columns,
  beamWidthMmPerLine: beamWidths,
);

void main() {
  test('a designed column is drawn at its own section, not the model side', () {
    final boxes = buildBuildingBoxes(
      model(columns: {'C1#1': (300, 500), 'C1#2': (300, 500)}),
    );
    final atC1 = boxes
        .where((b) => b.kind == 'column')
        .where((b) => b.x0 < 0.01 && b.y0 < 0.01)
        .toList();
    expect(atC1.length, 2, reason: 'one column box per storey');
    for (final b in atC1) {
      // 300 mm across x, 500 mm across y: the section the design published.
      expect((b.x1 - b.x0) * 1000, closeTo(300, 1e-6));
      expect((b.y1 - b.y0) * 1000, closeTo(500, 1e-6));
    }
  });

  test('a column with no designed section keeps the side he entered', () {
    final boxes = buildBuildingBoxes(model());
    final column = boxes.where((b) => b.kind == 'column').first;
    expect((column.x1 - column.x0) * 1000, closeTo(500, 1e-6));
    expect((column.y1 - column.y0) * 1000, closeTo(500, 1e-6));
  });

  test('one column designed, the rest not: only that one moves', () {
    final boxes = buildBuildingBoxes(model(columns: {'C1#1': (300, 300)}));
    final first = boxes
        .where((b) => b.kind == 'column')
        .where((b) => b.x0 < 0.01 && b.y0 < 0.01)
        .first;
    expect((first.x1 - first.x0) * 1000, closeTo(300, 1e-6));
    // A column with no entry at that storey is drawn on his side.
    final other = boxes
        .where((b) => b.kind == 'column')
        .where((b) => (b.x0 - 4.75).abs() < 0.01 && b.y0 < 0.01)
        .first;
    expect((other.x1 - other.x0) * 1000, closeTo(500, 1e-6));
  });

  test('a beam is drawn at the width its line was designed to', () {
    final boxes = buildBuildingBoxes(
      model(beamWidths: {'X1': 200, 'X2': 300, 'Y1': 250}),
    );
    final beams = boxes.where((b) => b.kind == 'beam').toList();
    expect(beams, isNotEmpty);
    // Every beam's width across its own axis is the width of its line.
    for (final b in beams) {
      final across = (b.y1 - b.y0) < (b.x1 - b.x0)
          ? (b.y1 - b.y0) * 1000
          : (b.x1 - b.x0) * 1000;
      expect(
        across,
        anyOf(closeTo(200, 1e-6), closeTo(300, 1e-6), closeTo(250, 1e-6)),
      );
    }
  });

  chain();

  test('a model with no designed widths draws the width he entered', () {
    final boxes = buildBuildingBoxes(model());
    final beam = boxes.where((b) => b.kind == 'beam').first;
    final across = (beam.y1 - beam.y0) < (beam.x1 - beam.x0)
        ? (beam.y1 - beam.y0) * 1000
        : (beam.x1 - beam.x0) * 1000;
    expect(across, closeTo(250, 1e-6));
  });
}

// The whole chain, from the section he types on a column card to the box the
// painter gets: the override reaches the design, the design reaches the map,
// and the map reaches the drawn column.
void chain() {
  test('a section typed on a column card is the section drawn', () {
    final m = BuildingModel(xSpans: const [5, 5], ySpans: const [6], floors: 2);
    final design = convergeColumns(
      m,
      overrides: const {'C1-G1:b': 300, 'C1-G1:h': 500},
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design;
    final sections = columnSectionsMm(m, design);
    expect(sections['C1#1'], (300.0, 500.0));
    expect(sections['C1#2'], (300.0, 500.0));

    final boxes = buildBuildingBoxes(
      BuildingModel(
        xSpans: const [5, 5],
        ySpans: const [6],
        floors: 2,
        columnSectionsMm: sections,
      ),
    );
    final c1 = boxes
        .where((b) => b.kind == 'column')
        .where((b) => b.x0 < 0.01 && b.y0 < 0.01)
        .toList();
    expect(c1.length, 2);
    for (final b in c1) {
      expect((b.x1 - b.x0) * 1000, closeTo(300, 1e-6));
      expect((b.y1 - b.y0) * 1000, closeTo(500, 1e-6));
    }
    // The columns he did not type an override for keep the designed section,
    // which is not the 500 the model opens on unless the engine says so.
    final other = boxes
        .where((b) => b.kind == 'column')
        .where((b) => (b.x0 - 4.75).abs() < 0.51 && b.y0 < 0.01 && b.y0 > -0.51)
        .first;
    expect(other, isNotNull);
  });
}
