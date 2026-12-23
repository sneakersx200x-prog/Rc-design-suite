import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/design/site_geometry.dart';

/// The site is the polygon; everything else is computed from it.
///
/// Five cases, one per thing that could be wrong: the rectangle the app already
/// draws must come out identical, an L and an irregular outline must both work,
/// a setback that breaks the outline must be refused by name, and the grid must
/// be clipped to the buildable polygon and not to the site.
void main() {
  test('the rectangle he has always drawn is the same rectangle', () {
    // 5 + 5 + 5 across, 6 + 6 back: the model's own default.
    final site = SiteModel.rectangle(widthM: 15, depthM: 12);
    final g = SiteGeometry.of(site)!;
    expect(g.areaM2, closeTo(180, 1e-9));
    expect(g.buildableAreaM2, closeTo(180, 1e-9));
    expect(g.perimeterM, closeTo(54, 1e-9));
    expect(g.contains(0, 0), isTrue, reason: 'a corner column is inside');
    expect(g.contains(15, 12), isTrue, reason: 'the far corner too');
    expect(g.contains(15.01, 12), isFalse);
    expect(g.widthM, closeTo(15, 1e-9));
    expect(g.depthM, closeTo(12, 1e-9));
  });

  test('an L is the two rectangles it is made of', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0),
        SitePoint(18, 0),
        SitePoint(18, 12),
        SitePoint(11, 12),
        SitePoint(11, 20),
        SitePoint(0, 20),
      ],
    );
    final g = SiteGeometry.of(site)!;
    // 18 x 12 plus 11 x 8.
    expect(g.areaM2, closeTo(18 * 12 + 11 * 8, 1e-9));
    expect(g.contains(17, 11), isTrue);
    expect(g.contains(10, 19), isTrue);
    expect(g.contains(17, 19), isFalse, reason: 'the notch is outside the L');
  });

  test('levels sit on the vertices and the slopes come from them', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0.00),
        SitePoint(18, 0, 0.35),
        SitePoint(18, 12, 0.35),
        SitePoint(0, 12, 0.00),
      ],
    );
    final g = SiteGeometry.of(site)!;
    // The first edge falls 0.35 m over 18 m.
    expect(g.edges[0].slope, closeTo(0.35 / 18, 1e-12));
    expect(g.edges[1].slope, closeTo(0, 1e-12));
    expect(g.datumZ, closeTo(0.00, 1e-12), reason: 'lowest by default');
    // The corners of the buildable polygon keep the level of their vertex.
    expect(g.buildable[0].z, closeTo(0.00, 1e-12));
    expect(g.buildable[1].z, closeTo(0.35, 1e-12));
  });

  test('a setback that leaves no area is refused, and it names the edge', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0),
        SitePoint(6, 0),
        SitePoint(6, 4),
        SitePoint(0, 4),
      ],
      setbacks: const [SiteSetback(0, 2.5), SiteSetback(2, 2.5)],
    );
    expect(SiteGeometry.of(site), isNull);
    final r = SiteGeometry.refusedBy(site)!;
    expect(r.distance, 2.5);
    expect(r.edge, anyOf(0, 2));
    expect(r.reason, contains('no area'));
  });

  test('the grid is clipped to the buildable polygon, not to the site', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0),
        SitePoint(18, 0),
        SitePoint(18, 12),
        SitePoint(0, 12),
      ],
      setbacks: const [SiteSetback(0, 3.0)],
    );
    final g = SiteGeometry.of(site)!;
    // 1 m inside the front edge: on his site, inside the setback.
    expect(g.onSite(9, 1), isTrue);
    expect(
      g.contains(9, 1),
      isFalse,
      reason: 'a column in the setback is in the street',
    );
    expect(g.contains(9, 4), isTrue);
    expect(g.buildableAreaM2, closeTo(18 * 9, 1e-9));
  });

  test('a clockwise outline comes back counter-clockwise, same area', () {
    final cw = SiteModel(
      outline: const [
        SitePoint(0, 0),
        SitePoint(0, 12),
        SitePoint(18, 12),
        SitePoint(18, 0),
      ],
    );
    final ccw = SiteModel(
      outline: const [
        SitePoint(0, 0),
        SitePoint(18, 0),
        SitePoint(18, 12),
        SitePoint(0, 12),
      ],
    );
    final g = SiteGeometry.of(cw)!;
    expect(g.areaM2, closeTo(SiteGeometry.of(ccw)!.areaM2, 1e-9));
    // Counter-clockwise: the shoelace of the corners is positive whatever order
    // it came in, so "inward" is one side for every edge.
    var shoelace = 0.0;
    for (var i = 0; i < g.buildable.length; i++) {
      final a = g.buildable[i];
      final b = g.buildable[(i + 1) % g.buildable.length];
      shoelace += a.x * b.y - b.x * a.y;
    }
    expect(shoelace, greaterThan(0));
  });

  test('a site with a benchmark datum measures from the benchmark', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 1.20),
        SitePoint(10, 0, 1.35),
        SitePoint(10, 8, 1.35),
        SitePoint(0, 8, 1.20),
      ],
      datumKind: SiteDatumKind.benchmark,
      datumValue: 1.10,
      datumName: 'BM-3',
    );
    final g = SiteGeometry.of(site)!;
    expect(g.datumZ, closeTo(1.10, 1e-12));
    expect(g.datumKind, SiteDatumKind.benchmark);
  });

  test('zAt returns each vertex its own level, exactly', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0.00),
        SitePoint(18, 0, 0.35),
        SitePoint(18, 12, 0.35),
        SitePoint(0, 12, 0.00),
      ],
    );
    final g = SiteGeometry.of(site)!;
    for (final v in site.outline) {
      expect(
        g.zAt(v.x, v.y),
        v.z,
        reason: 'the corner at (${v.x}, ${v.y}) must answer with its own level',
      );
    }
  });

  test('zAt interpolates a plane: a sloped site is linear across it', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0.00),
        SitePoint(10, 0, 0.50),
        SitePoint(10, 10, 1.00),
        SitePoint(0, 10, 0.50),
      ],
    );
    final g = SiteGeometry.of(site)!;
    expect(g.zAt(5, 5), closeTo(0.50, 1e-9));
    expect(g.zAt(5, 0), closeTo(0.25, 1e-9));
    expect(g.zAt(0, 5), closeTo(0.25, 1e-9));
  });

  test('zAt is null outside his site, and reads the ground in the setback', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0.00),
        SitePoint(10, 0, 0.30),
        SitePoint(10, 8, 0.30),
        SitePoint(0, 8, 0.00),
      ],
      setbacks: const [SiteSetback(0, 3.0)],
    );
    final g = SiteGeometry.of(site)!;
    expect(g.zAt(11, 4), isNull, reason: 'off his site is not a level');
    expect(g.contains(5, 1), isFalse, reason: 'inside the setback');
    expect(
      g.zAt(5, 1),
      isNotNull,
      reason:
          'the ground exists in the setback even though the building does not',
    );
    expect(g.zAt(5, 1), closeTo(0.15, 1e-9));
  });

  test('zAt walks the L: the notch answers null, the arms answer a level', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0.0),
        SitePoint(18, 0, 0.4),
        SitePoint(18, 12, 0.4),
        SitePoint(11, 12, 0.4),
        SitePoint(11, 20, 0.2),
        SitePoint(0, 20, 0.0),
      ],
    );
    final g = SiteGeometry.of(site)!;
    expect(g.zAt(17, 19), isNull, reason: 'the notch is not his ground');
    expect(g.zAt(5, 19), isNotNull);
    expect(g.zAt(17, 6), closeTo(0.4, 1e-9));
  });

  test('a site round-trips through the project as JSON', () {
    final site = SiteModel(
      outline: const [
        SitePoint(0, 0, 0),
        SitePoint(6, 0, 0.2),
        SitePoint(6, 4, 0.2),
      ],
      setbacks: const [SiteSetback(1, 0.5)],
      datumKind: SiteDatumKind.number,
      datumValue: 0.15,
    );
    final back = SiteModel.decode(site.encode());
    expect(back.outline.length, 3);
    expect(back.outline[1].z, closeTo(0.2, 1e-12));
    expect(back.setbacks.single.edge, 1);
    expect(back.setbacks.single.d, closeTo(0.5, 1e-12));
    expect(back.datumKind, SiteDatumKind.number);
    expect(back.datumValue, closeTo(0.15, 1e-12));
  });
}
