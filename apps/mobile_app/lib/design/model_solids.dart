import '../building_model.dart';

// The building as closed solids, in the order the assembly rules give:
//
//   a slab's top is at its floor level and its thickness goes down;
//   a beam's top is at that slab's soffit and its depth goes down from there;
//   a beam stops at the face of every column it meets;
//   a column runs from the slab top below to the slab soffit above.
//
// The renderer draws exactly these boxes, and the test suite checks that no two
// of them share volume, so the picture cannot drift from the geometry.

enum SolidKind { column, beam, slab }

class Solid {
  const Solid(this.kind, this.x0, this.x1, this.y0, this.y1, this.z0, this.z1);
  final SolidKind kind;
  final double x0, x1, y0, y1, z0, z1;

  double get volumeM3 => (x1 - x0) * (y1 - y0) * (z1 - z0);

  /// Volume shared with another solid. Touching faces share none.
  double overlapWith(Solid o) {
    final dx = _overlap(x0, x1, o.x0, o.x1);
    final dy = _overlap(y0, y1, o.y0, o.y1);
    final dz = _overlap(z0, z1, o.z0, o.z1);
    return dx * dy * dz;
  }

  static double _overlap(double a0, double a1, double b0, double b1) {
    final lo = a0 > b0 ? a0 : b0;
    final hi = a1 < b1 ? a1 : b1;
    return hi > lo ? hi - lo : 0;
  }
}

List<Solid> buildSolids(BuildingModel model, {int? onlyFloor}) {
  final out = <Solid>[];
  final w = model.widthM, d = model.depthM;
  final xs = model.xLines, ys = model.yLines;
  final levels = [
    for (var f = 1; f <= model.floors; f++) f * model.storeyHeightM,
  ];
  final half = model.columnSideM / 2;
  final slabZ = model.slabThicknessM;
  final bw = model.beamWidthM / 2;
  final depths = model.beamDepthPerLine;
  double depthOf(String line) =>
      (depths[line] ?? model.beamDepthM * 1000) / 1000;

  for (var f = 0; f < levels.length; f++) {
    if (onlyFloor == -2) {
      if (f < model.floors - 2) continue;
    } else if (onlyFloor != null && onlyFloor != f) {
      continue;
    }
    final top = levels[f];
    final soffit = top - slabZ;
    final below = f == 0 ? 0.0 : levels[f - 1];

    if (soffit > below) {
      for (final x in xs) {
        for (final y in ys) {
          out.add(
            Solid(
              SolidKind.column,
              x - half,
              x + half,
              y - half,
              y + half,
              below,
              soffit,
            ),
          );
        }
      }
    }

    out.add(Solid(SolidKind.slab, 0, w, 0, d, soffit, top));

    for (var j = 0; j < ys.length; j++) {
      final y = ys[j];
      final dep = depthOf('X${j + 1}');
      for (var i = 0; i < xs.length - 1; i++) {
        final xa = xs[i] + half, xb = xs[i + 1] - half;
        if (xb <= xa) continue;
        out.add(
          Solid(SolidKind.beam, xa, xb, y - bw, y + bw, soffit - dep, soffit),
        );
      }
    }
    for (var i = 0; i < xs.length; i++) {
      final x = xs[i];
      final dep = depthOf('Y${i + 1}');
      for (var j = 0; j < ys.length - 1; j++) {
        final ya = ys[j] + half, yb = ys[j + 1] - half;
        if (yb <= ya) continue;
        out.add(
          Solid(SolidKind.beam, x - bw, x + bw, ya, yb, soffit - dep, soffit),
        );
      }
    }
  }
  return out;
}
