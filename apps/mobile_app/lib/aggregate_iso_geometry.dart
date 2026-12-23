// The geometry behind the aggregate picture, kept out of the painter so it can
// be checked without a screen.
//
// The picture has one job: show a grain of the chosen size next to a cube of a
// known size, so the engineer reads a proportion instead of a word. Nothing
// here draws: it returns points, and the painter joins them.
import 'dart:math' as math;

/// A point in the drawing's own space: millimetres, z up, the corner of the
/// reference cube at the origin.
class IsoVec {
  const IsoVec(this.x, this.y, this.z);
  final double x, y, z;

  IsoVec operator +(IsoVec o) => IsoVec(x + o.x, y + o.y, z + o.z);
}

/// A point on the page.
class IsoPoint {
  const IsoPoint(this.x, this.y);
  final double x, y;

  @override
  String toString() =>
      'IsoPoint(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)})';
}

/// True isometric projection: the x axis runs right and down, y left and down,
/// z straight up. A millimetre is the same length on every axis, so a cube
/// reads as a cube and a grain's size can be compared with it directly.
IsoPoint project(IsoVec v,
    {double scale = 1, IsoPoint origin = const IsoPoint(0, 0)}) {
  const c = 0.8660254037844386; // cos 30
  const s = 0.5; // sin 30
  final sx = (v.x - v.y) * c * scale;
  final sy = (v.x + v.y) * s * scale - v.z * scale;
  return IsoPoint(origin.x + sx, origin.y + sy);
}

/// How many pixels one millimetre takes, given the reference cube's side in mm
/// and the pixels it is drawn at. This is the only place a size becomes a
/// length on the page.
double mmToPx(double mm, {required double cubeMm, required double cubePx}) =>
    cubeMm <= 0 ? 0 : mm * cubePx / cubeMm;

/// The eight corners of a cube standing on the origin, in millimetres.
List<IsoVec> cubeCorners(double sideMm) => [
      const IsoVec(0, 0, 0),
      IsoVec(sideMm, 0, 0),
      IsoVec(sideMm, sideMm, 0),
      IsoVec(0, sideMm, 0),
      IsoVec(0, 0, sideMm),
      IsoVec(sideMm, 0, sideMm),
      IsoVec(sideMm, sideMm, sideMm),
      IsoVec(0, sideMm, sideMm),
    ];

/// The cube's twelve edges as index pairs into [cubeCorners].
const List<List<int>> cubeEdges = [
  [0, 1],
  [1, 2],
  [2, 3],
  [3, 0],
  [4, 5],
  [5, 6],
  [6, 7],
  [7, 4],
  [0, 4],
  [1, 5],
  [2, 6],
  [3, 7],
];

/// The three faces of the cube that face the reader, as index quads. Drawn in
/// this order so the top reads above the two sides.
const List<List<int>> cubeVisibleFaces = [
  [4, 5, 6, 7], // top
  [1, 2, 6, 5], // right
  [3, 2, 6, 7], // left
];

/// A deterministic pseudo random in [0, 1) from an integer seed: the same seed
/// draws the same grain every time the screen is opened.
double seededUnit(int seed, int salt) {
  var x = (seed * 1103515245 + salt * 12345 + 12345) & 0x7fffffff;
  x ^= x >> 13;
  x = (x * 1274126177) & 0x7fffffff;
  return (x & 0xffff) / 65536.0;
}

/// One grain: a ring of points in millimetres, plus the facet that catches the
/// light. An angular grain has sharp corners and a broken outline; a rounded
/// one is close to a circle.
class IsoGrain {
  const IsoGrain({required this.outline, required this.facet});

  /// The silhouette, in millimetres, on the drawing's plane.
  final List<IsoVec> outline;

  /// The lit facet, a triangle that gives the grain its body.
  final List<IsoVec> facet;
}

/// A grain of [sizeMm] at [at], drawn with [corners] corners. The number of
/// corners is what separates crushed from rounded: a crushed grain is angular
/// and uneven, a rounded one is close to a circle.
IsoGrain grain({
  required double sizeMm,
  required IsoVec at,
  required bool angular,
  int seed = 1,
}) {
  final corners = angular ? 7 : 12;
  final r = sizeMm / 2;
  final outline = <IsoVec>[];
  for (var i = 0; i < corners; i++) {
    final a = 2 * math.pi * i / corners;
    // A crushed grain is uneven; a rounded one is nearly even.
    final wobble = angular
        ? 0.72 + 0.5 * seededUnit(seed, i)
        : 0.94 + 0.12 * seededUnit(seed, i);
    outline.add(IsoVec(
      at.x + r * wobble * math.cos(a),
      at.y + r * wobble * math.sin(a),
      at.z,
    ));
  }
  final facet = <IsoVec>[
    at + IsoVec(0, 0, r * (angular ? 0.42 : 0.30)),
    outline[0],
    outline[1],
  ];
  return IsoGrain(outline: outline, facet: facet);
}

/// How many grains of [sizeMm] are drawn beside the reference cube. A smaller
/// aggregate shows more grains, because the point of the picture is that the
/// same volume is filled with more of them.
int grainCountFor(double sizeMm, {double referenceMm = 20}) {
  if (sizeMm <= 0) return 0;
  final ratio = referenceMm / sizeMm;
  final n = (6 * ratio * ratio).round();
  return n.clamp(3, 60);
}
