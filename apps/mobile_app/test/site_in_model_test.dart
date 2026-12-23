// The model stands on the site's buildable area, not on the plot's outline.
//
// Every number below is worked by hand from the site, not read back from the
// code: a 12 x 18 m plot is 216 m2, and a 1 m setback on its 12 m street edge
// takes 12 m2 off it, so the plan is 204 m2 and the row of columns that stood
// on that edge is not in the model.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/site_geometry.dart';

/// The plot, counter-clockwise from the origin, flat at zero.
const _plot = [
  SitePoint(0, 0),
  SitePoint(12, 0),
  SitePoint(12, 18),
  SitePoint(0, 18),
];

SiteModel _site({List<SiteSetback> setbacks = const []}) =>
    SiteModel(outline: _plot, setbacks: setbacks);

void main() {
  test('no setback: the plan is the whole plot', () {
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      site: _site(),
    );
    expect(model.planAreaM2, closeTo(12 * 18, 1e-6)); // 216
    expect(model.columns.length, 16); // 4 x 4 grid lines
  });

  test(
    '1 m on the 12 m street edge: 204 m2, and that row of columns is gone',
    () {
      final site = _site(setbacks: const [SiteSetback(0, 1)]);
      final g = SiteGeometry.of(site);
      expect(g, isNotNull);
      expect(g!.buildableAreaM2, closeTo(216 - 12 * 1, 1e-6)); // 204

      final model = BuildingModel(
        xSpans: const [4, 4, 4],
        ySpans: const [6, 6, 6],
        site: site,
      );
      expect(model.planAreaM2, closeTo(204, 1e-6));
      // The row on y = 0 is inside the plot and outside the buildable area.
      expect(model.columns.where((c) => c.yM.abs() < 1e-9), isEmpty);
      expect(model.columns.length, 16 - 4); // the other three rows of four
      expect(model.columns.every((c) => c.yM >= 1 - 1e-9), isTrue);
    },
  );

  test('an opening comes off the buildable area, not off the plot', () {
    const opening = [
      SitePoint(4, 4),
      SitePoint(8, 4),
      SitePoint(8, 8),
      SitePoint(4, 8),
    ];
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      site: _site(setbacks: const [SiteSetback(0, 1)]),
      openings: const [opening],
    );
    expect(model.planAreaM2, closeTo(204 - 4 * 4, 1e-6)); // 188
  });

  test('the polygon is the site outline, so one model has one plot', () {
    final model = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
      site: _site(),
    );
    expect(model.site?.outline, same(_plot));
    final none = BuildingModel(
      xSpans: const [4, 4, 4],
      ySpans: const [6, 6, 6],
    );
    expect(none.site, isNull);
    // No site: the rectangle his spans make, which is what the app always drew.
    expect(none.planAreaM2, closeTo(12 * 18, 1e-6));
  });

  test('a corner keeps the level of the vertex it came from', () {
    const sloped = [
      SitePoint(0, 0, 10),
      SitePoint(12, 0, 10),
      SitePoint(12, 18, 8),
      SitePoint(0, 18, 8),
    ];
    final g = SiteGeometry.of(
      const SiteModel(outline: sloped, setbacks: [SiteSetback(0, 1)]),
    );
    expect(g, isNotNull);
    // The buildable corners at the low edge sit 1 m in, still at the level of
    // the edge they came from: a setback does not invent a level.
    final ys = g!.buildable.map((p) => p.y).toList();
    expect(ys.reduce((a, b) => a < b ? a : b), closeTo(1, 1e-6));
    expect(
      g.buildable.where((p) => (p.y - 1).abs() < 1e-6).map((p) => p.z).toSet(),
      {10.0},
    );
    expect(
      g.buildable.where((p) => (p.y - 18).abs() < 1e-6).map((p) => p.z).toSet(),
      {8.0},
    );
  });
}
