import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/plan_screen.dart';

// The sentence under the column rows is a label, and a label that prints two
// numbers and leaves the reader to subtract them is a label that gets read
// wrong. The difference is computed here, in the test, from the model.

ColumnNode _column(String id, double area) => ColumnNode(
  id: id,
  i: 0,
  j: 0,
  xM: 0,
  yM: 0,
  tributaryM2: area,
  kind: 'interior',
);

void main() {
  test('a grid that tiles says every square metre belongs to one column', () {
    // 15 m by 12 m on a 3 by 2 grid: twelve columns, and the areas tile it.
    final m = BuildingModel(xSpans: [5, 5, 5], ySpans: [6, 6]);
    final cols = m.columns;
    expect(cols, hasLength(12));
    expect(m.planAreaM2, closeTo(180, 1e-9));
    final sentence = tributarySentence(m, cols);
    expect(
      sentence,
      'Tributary areas sum to 180.00 m² against a plan of 180.00 m²: '
      'every square metre of the plan belongs to one column.',
    );
  });

  test('a sum short of the plan names the ground no column carries', () {
    final m = BuildingModel(
      xSpans: [5, 5, 5],
      ySpans: [6, 6],
      explicitColumns: [
        ColumnNode(
          id: 'C1',
          i: 0,
          j: 0,
          xM: 0,
          yM: 0,
          tributaryM2: 50,
          kind: 'corner',
        ),
        ColumnNode(
          id: 'C2',
          i: 1,
          j: 0,
          xM: 5,
          yM: 0,
          tributaryM2: 50,
          kind: 'edge',
        ),
      ],
    );
    expect(
      tributarySentence(m, m.columns),
      'Tributary areas sum to 100.00 m² against a plan of 180.00 m²: '
      '80.00 m² belongs to no column.',
    );
  });

  test('a sum over the plan names the ground claimed twice', () {
    final m = BuildingModel(
      xSpans: [5, 5, 5],
      ySpans: [6, 6],
      explicitColumns: [
        ColumnNode(
          id: 'C1',
          i: 0,
          j: 0,
          xM: 0,
          yM: 0,
          tributaryM2: 70,
          kind: 'corner',
        ),
        ColumnNode(
          id: 'C2',
          i: 1,
          j: 0,
          xM: 5,
          yM: 0,
          tributaryM2: 70,
          kind: 'edge',
        ),
        ColumnNode(
          id: 'C3',
          i: 2,
          j: 0,
          xM: 10,
          yM: 0,
          tributaryM2: 70,
          kind: 'edge',
        ),
      ],
    );
    expect(
      tributarySentence(m, m.columns),
      'Tributary areas sum to 210.00 m² against a plan of 180.00 m²: '
      '30.00 m² is counted twice.',
    );
  });

  test('the numbers are the columns it was given, not a second list', () {
    final m = BuildingModel(xSpans: [4, 4], ySpans: [4, 4]);
    final cols = m.columns;
    final sum = cols.fold(0.0, (a, c) => a + c.tributaryM2);
    expect(sum, closeTo(m.planAreaM2, 1e-9));
    expect(
      tributarySentence(m, cols),
      contains('64.00 m² against a plan of 64.00 m²'),
    );
    // A column taken out of the list is a column the sentence no longer counts.
    final fewer = tributarySentence(m, cols.sublist(1));
    expect(fewer, contains('belongs to no column'));
    expect(fewer, isNot(contains('every square metre')));
  });
}
