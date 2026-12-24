import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/columns_store.dart';
import 'package:astruct/design/site_geometry.dart';
import 'package:astruct/plan_columns.dart';

// The rule for a column's ground is one rule, and it is the one the grid already
// uses: the plot cut by the bisector to every neighbour.
//
// This is the test that decides whether the rule is right. The grid's areas are
// computed by the model from its spans - half the span to each side - and those
// are the numbers his designs already carry. If the bisector rule does not
// reproduce them to the last digit, the rule is wrong, not the old numbers.

void main() {
  List<SitePoint> rectangle(double w, double d) => [
    const SitePoint(0, 0),
    SitePoint(w, 0),
    SitePoint(w, d),
    SitePoint(0, d),
  ];

  test('the bisector rule gives the grid the spans already give', () {
    final m = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
    );
    final plot = rectangle(m.widthM, m.depthM);
    final all = [for (final c in m.columns) SitePoint(c.xM, c.yM)];

    var worst = 0.0;
    for (final c in m.columns) {
      final byRule = cellArea(SitePoint(c.xM, c.yM), all, plot);
      final bySpans = c.tributaryM2;
      final delta = (byRule - bySpans).abs();
      if (delta > worst) worst = delta;
      expect(
        byRule,
        closeTo(bySpans, 1e-9),
        reason:
            'the column at (${c.xM}, ${c.yM}) carries ${bySpans.toStringAsFixed(6)} '
            'm2 from the spans and ${byRule.toStringAsFixed(6)} m2 from the rule',
      );
    }
    // ignore: avoid_print
    print(
      'COLUMN RULE grid=${m.columns.length} columns, worst delta '
      '${worst.toStringAsExponential(2)} m2',
    );
  });

  test('the cells tile the plot: they are a partition, not an estimate', () {
    final m = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
    );
    final plot = rectangle(m.widthM, m.depthM);
    final all = [
      for (final c in m.columns) SitePoint(c.xM, c.yM),
      const SitePoint(7.5, 3.0), // a column placed inside a bay
    ];
    var sum = 0.0;
    for (final p in all) {
      sum += cellArea(p, all, plot);
    }
    // ignore: avoid_print
    print(
      'COLUMN RULE cells=${all.length} sum=${sum.toStringAsFixed(6)} '
      'plot=${(m.widthM * m.depthM).toStringAsFixed(6)}',
    );
    expect(sum, closeTo(m.widthM * m.depthM, 1e-9));
  });

  test(
    'a column placed on a grid point is the grid column, not a second one',
    () {
      final m = BuildingModel(
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 3,
      );
      final plot = rectangle(m.widthM, m.depthM);
      final set = planColumns(
        const [ColumnInput(id: 'P1', x: 5.02, y: 6.0)],
        grid: m.columns,
        plot: plot,
      );
      expect(set, isNotNull);
      expect(set!.columns, isEmpty);
      expect(set.onGrid, ['P1']);
      expect(set.added, isEmpty);
    },
  );

  test('a column placed off the grid carries the ground nearer it', () {
    final m = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
    );
    final plot = rectangle(m.widthM, m.depthM);
    final set = planColumns(
      const [ColumnInput(id: 'P1', x: 7.5, y: 3.0)],
      grid: m.columns,
      plot: plot,
    )!;
    expect(set.columns, hasLength(1));
    final c = set.columns.single;
    expect(c.xM, 7.5);
    expect(c.yM, 3.0);
    // In the middle of a bay, so it is an interior column and its cell is the
    // ground no other column is nearer to: 2.5 m each way is the bay's middle.
    expect(c.kind, 'interior');
    expect(c.cellM2, greaterThan(0));
    // The cell cannot be larger than the plot, and it is smaller than a bay.
    expect(c.cellM2, lessThan(30.0));
  });

  test('a column placed on the plot edge is on the plot, and called an edge', () {
    final m = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
    );
    final plot = rectangle(m.widthM, m.depthM);
    final set = planColumns(
      const [ColumnInput(id: 'P1', x: 0.0, y: 3.0)],
      grid: m.columns,
      plot: plot,
    )!;
    // The grid has columns at (0, 0) and (0, 6) on that edge and none between:
    // this one is a column of its own, standing on the line, and not a column
    // placed in the street.
    expect(set.outside, isEmpty);
    expect(set.columns, hasLength(1));
    expect(set.columns.single.kind, 'edge');
    expect(set.columns.single.cellM2, greaterThan(0));
  });

  test('no column placed means no list, so the grid stands alone', () {
    final m = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
    );
    expect(
      planColumns(null, grid: m.columns, plot: rectangle(m.widthM, m.depthM)),
      isNull,
    );
    expect(
      planColumns(
        const [],
        grid: m.columns,
        plot: rectangle(m.widthM, m.depthM),
      ),
      isNull,
    );
  });
}
