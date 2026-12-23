import 'dart:convert';
import 'dart:math' as math;

/// The site, as the one model both the building and the layout read.
///
/// The outline is the source: ordered vertices in metres, each with its own
/// level. Everything else - the side lengths, the angles, the slopes, the area,
/// the perimeter, the buildable polygon inside the setbacks - is computed from
/// those vertices and never stored beside them. A stored angle loses its
/// right angle the first time it round-trips through a double, and a stored
/// length and a stored vertex disagree the first time one of them is edited.
///
/// This is the shape the layout work and the 3D both read. Nobody derives the
/// boundary a second time: a second derivation is a second site.
class SitePoint {
  const SitePoint(this.x, this.y, [this.z = 0]);

  final double x;
  final double y;
  final double z;

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'z': z};

  static SitePoint fromJson(Map<String, dynamic> j) => SitePoint(
    (j['x'] as num).toDouble(),
    (j['y'] as num).toDouble(),
    (j['z'] as num?)?.toDouble() ?? 0,
  );

  @override
  String toString() => '($x, $y, $z)';
}

/// A setback is a distance on one edge, stored on that edge.
///
/// It is not a default kept somewhere and applied to the rest at run time: a
/// single default means editing one edge moves every other one with it.
class SiteSetback {
  const SiteSetback(this.edge, this.d);

  /// The edge from vertex [edge] to vertex [edge] + 1, counted from zero.
  final int edge;
  final double d;

  Map<String, dynamic> toJson() => {'edge': edge, 'd': d};

  static SiteSetback fromJson(Map<String, dynamic> j) =>
      SiteSetback((j['edge'] as num).toInt(), (j['d'] as num).toDouble());
}

/// Where the storey levels are measured from.
///
/// [lowest] is the lowest vertex of the outline, [number] is a level the man
/// typed, and [benchmark] is a level carried from a survey mark. The last one
/// is here from the first version even though no screen offers it yet: adding a
/// value to a stored model later is a migration, and adding it now is a line.
enum SiteDatumKind { lowest, number, benchmark }

/// The site as the project stores it, under the `site` module.
class SiteModel {
  const SiteModel({
    this.version = 1,
    this.outline = const [],
    this.setbacks = const [],
    this.datumKind = SiteDatumKind.lowest,
    this.datumValue = 0,
    this.datumName,
  });

  final int version;
  final List<SitePoint> outline;
  final List<SiteSetback> setbacks;
  final SiteDatumKind datumKind;
  final double datumValue;
  final String? datumName;

  bool get isEmpty => outline.length < 3;

  /// The rectangle the app has always drawn, as a site: the spans he typed,
  /// from (0, 0) to (width, depth), flat at zero. A project that has never
  /// been given an outline still has one, and it is the rectangle it was
  /// designed on - in memory, not on disk, until he edits it.
  static SiteModel rectangle({
    required double widthM,
    required double depthM,
    double z = 0,
  }) => SiteModel(
    outline: [
      SitePoint(0, 0, z),
      SitePoint(widthM, 0, z),
      SitePoint(widthM, depthM, z),
      SitePoint(0, depthM, z),
    ],
  );

  Map<String, dynamic> toJson() => {
    'version': version,
    'outline': [for (final p in outline) p.toJson()],
    'setbacks': [for (final s in setbacks) s.toJson()],
    'datum': {'at': datumKind.name, 'value': datumValue, 'name': datumName},
  };

  static SiteModel fromJson(Map<String, dynamic> j) {
    final datum = (j['datum'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SiteModel(
      version: (j['version'] as num?)?.toInt() ?? 1,
      outline: [
        for (final p in (j['outline'] as List? ?? const []))
          SitePoint.fromJson((p as Map).cast<String, dynamic>()),
      ],
      setbacks: [
        for (final s in (j['setbacks'] as List? ?? const []))
          SiteSetback.fromJson((s as Map).cast<String, dynamic>()),
      ],
      datumKind: switch (datum['at']) {
        'number' => SiteDatumKind.number,
        'benchmark' => SiteDatumKind.benchmark,
        _ => SiteDatumKind.lowest,
      },
      datumValue: (datum['value'] as num?)?.toDouble() ?? 0,
      datumName: datum['name'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static SiteModel decode(String s) =>
      fromJson((jsonDecode(s) as Map).cast<String, dynamic>());
}

/// Why a site could not be built, naming the edge that broke it.
///
/// A refusal that does not say which edge and which distance leaves a man
/// hunting: the site is his drawing, and the message has to be about his edge.
class SiteRefusal {
  const SiteRefusal(this.edge, this.distance, this.reason);

  final int edge;
  final double distance;
  final String reason;

  @override
  String toString() => 'edge $edge, setback ${distance}m: $reason';
}

/// One edge of the outline, as the drawing reads it.
class SiteEdge {
  const SiteEdge({
    required this.index,
    required this.from,
    required this.to,
    required this.lengthM,
    required this.slope,
    required this.setbackM,
  });

  final int index;
  final SitePoint from;
  final SitePoint to;
  final double lengthM;

  /// Rise over run along the edge, computed from its two vertices.
  final double slope;
  final double setbackM;

  /// The edge in plan, as a segment.
  double get x0 => from.x;
  double get y0 => from.y;
  double get x1 => to.x;
  double get y1 => to.y;
}

/// The site, computed once, read by the 3D, the plan, the DXF, the reports and
/// the layout work.
class SiteGeometry {
  SiteGeometry._({
    required this.outline,
    required this.buildable,
    required this.edges,
    required this.areaM2,
    required this.buildableAreaM2,
    required this.perimeterM,
    required this.datumZ,
    required this.datumKind,
  });

  /// The outline as given, turned counter-clockwise if it came the other way.
  final List<SitePoint> outline;

  /// The outline pulled in by every edge's own setback. This is the polygon the
  /// building stands on and the polygon the grid is clipped to: a column
  /// outside the setback does not exist in the real building, and a grid that
  /// crosses it puts a column in the street.
  final List<SitePoint> buildable;

  final List<SiteEdge> edges;
  final double areaM2;
  final double buildableAreaM2;
  final double perimeterM;
  final double datumZ;
  final SiteDatumKind datumKind;

  /// The refusal, when the site could not be built. Null when it could.
  static SiteRefusal? refusedBy(SiteModel site) {
    final r = _compute(site);
    return r.refusal;
  }

  /// The site, or a refusal that names the edge that broke it.
  static SiteGeometry? of(SiteModel site) => _compute(site).geometry;

  static _Result _compute(SiteModel site) {
    if (site.isEmpty) {
      return const _Result(
        refusal: SiteRefusal(0, 0, 'fewer than three vertices'),
      );
    }
    final pts = List<SitePoint>.from(site.outline);
    // Counter-clockwise, so "inward" is one side for every edge and not a
    // per-edge guess.
    final signed = _signedArea(pts);
    if (signed.abs() < 1e-9) {
      return const _Result(
        refusal: SiteRefusal(0, 0, 'the vertices cover no area'),
      );
    }
    final ccw = signed > 0 ? pts : pts.reversed.toList();

    for (var i = 0; i < ccw.length; i++) {
      final a = ccw[i];
      final b = ccw[(i + 1) % ccw.length];
      if ((a.x - b.x).abs() < 1e-9 && (a.y - b.y).abs() < 1e-9) {
        return _Result(
          refusal: SiteRefusal(i, 0, 'two vertices sit on the same point'),
        );
      }
    }
    final crossing = _selfIntersection(ccw);
    if (crossing != null) {
      return _Result(
        refusal: SiteRefusal(crossing, 0, 'two edges cross each other'),
      );
    }

    final setbacks = {for (final s in site.setbacks) s.edge: s.d};
    final edges = <SiteEdge>[];
    for (var i = 0; i < ccw.length; i++) {
      final a = ccw[i];
      final b = ccw[(i + 1) % ccw.length];
      final len = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
      edges.add(
        SiteEdge(
          index: i,
          from: a,
          to: b,
          lengthM: len,
          slope: len < 1e-12 ? 0 : (b.z - a.z) / len,
          setbackM: setbacks[i] ?? 0,
        ),
      );
    }

    // The buildable polygon: every edge pushed inward by its own distance, then
    // consecutive pushed edges intersected.
    final lines = <_Line>[];
    for (var i = 0; i < ccw.length; i++) {
      final a = ccw[i];
      final b = ccw[(i + 1) % ccw.length];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      // Inward normal of a counter-clockwise edge is (-dy, dx) / len.
      final nx = -dy / len;
      final ny = dx / len;
      final d = setbacks[i] ?? 0;
      if (d < -1e-9) {
        return _Result(
          refusal: SiteRefusal(i, d, 'a setback cannot be negative'),
        );
      }
      lines.add(_Line(a.x + nx * d, a.y + ny * d, dx, dy));
    }
    final buildable = <SitePoint>[];
    for (var i = 0; i < lines.length; i++) {
      // The corner at vertex i is where the edge before it meets the edge after
      // it, so the corner carries vertex i's own level and its own index.
      final p = _intersect(
        lines[(i - 1 + lines.length) % lines.length],
        lines[i],
      );
      if (p == null) {
        return _Result(
          refusal: SiteRefusal(
            i,
            edges[i].setbackM,
            'the pushed edge is parallel to the next one, so the corner has no '
            'place to be',
          ),
        );
      }
      // The corner keeps the level of the vertex it came from: the site's
      // levels are his survey, and a setback does not invent a new one.
      buildable.add(SitePoint(p.$1, p.$2, ccw[i].z));
    }

    final buildableArea = _signedArea(buildable);
    // Too big a setback shows up either as no area left or as an outline that
    // turned inside out, and both mean the same thing to the man reading it:
    // his setbacks do not fit on his site.
    final flipped = buildableArea.sign != _signedArea(ccw).sign;
    if (buildableArea.abs() < 1e-9 ||
        flipped ||
        _selfIntersection(buildable) != null) {
      final worst = edges.reduce((a, b) => a.setbackM >= b.setbackM ? a : b);
      return _Result(
        refusal: SiteRefusal(
          worst.index,
          worst.setbackM,
          'the setbacks leave no area to build on',
        ),
      );
    }

    final datum = switch (site.datumKind) {
      SiteDatumKind.lowest => ccw.map((p) => p.z).reduce(math.min),
      SiteDatumKind.number => site.datumValue,
      SiteDatumKind.benchmark => site.datumValue,
    };

    return _Result(
      geometry: SiteGeometry._(
        outline: ccw,
        buildable: buildable,
        edges: edges,
        areaM2: _signedArea(ccw).abs(),
        buildableAreaM2: buildableArea.abs(),
        perimeterM: edges.fold(0.0, (s, e) => s + e.lengthM),
        datumZ: datum,
        datumKind: site.datumKind,
      ),
    );
  }

  /// The ground level at a point, from the outline's own vertices.
  ///
  /// The outline is triangulated once (a TIN over its vertices) and the level
  /// inside a triangle is interpolated linearly on its three corners. That is
  /// what a survey gives: the levels are read at the corners, and a footing's
  /// level between two of them is the plane through them, not a guess.
  ///
  /// At a vertex it returns that vertex's own level exactly, not a value near
  /// it. Outside the outline it returns null - zero would mean a footing on the
  /// sea, which is a number and not an answer. It reads the outline, not the
  /// buildable polygon: the ground exists in the setback, the building does not.
  double? zAt(double x, double y) {
    for (final p in outline) {
      if ((p.x - x).abs() < 1e-9 && (p.y - y).abs() < 1e-9) return p.z;
    }
    if (!onSite(x, y)) return null;
    for (final t in _triangles) {
      final a = outline[t[0]], b = outline[t[1]], c = outline[t[2]];
      final v0x = b.x - a.x, v0y = b.y - a.y;
      final v1x = c.x - a.x, v1y = c.y - a.y;
      final v2x = x - a.x, v2y = y - a.y;
      final den = v0x * v1y - v1x * v0y;
      if (den.abs() < 1e-12) continue;
      final u = (v2x * v1y - v1x * v2y) / den;
      final v = (v0x * v2y - v2x * v0y) / den;
      const eps = -1e-9;
      if (u >= eps && v >= eps && u + v <= 1 - eps) {
        return a.z + u * (b.z - a.z) + v * (c.z - a.z);
      }
    }
    return null;
  }

  /// The triangles the outline was broken into, by vertex index.
  late final List<List<int>> _triangles = _triangulate(outline);

  /// The outline as triangles, for a painter that fills a surface: a polygon
  /// filled as one path takes the winding of its vertices and can come out
  /// inside out, while triangles carry their own.
  List<List<SitePoint>> get triangles => [
    for (final t in _triangles) [outline[t[0]], outline[t[1]], outline[t[2]]],
  ];

  /// Whether a point is on the buildable polygon. Inclusive on the edge, so a
  /// column on the setback line is inside the building and not dropped.
  bool contains(double x, double y) => _inPolygon(buildable, x, y);

  /// Whether a point is anywhere on his site, setback or not.
  bool onSite(double x, double y) => _inPolygon(outline, x, y);

  double get minX => outline.map((p) => p.x).reduce(math.min);
  double get maxX => outline.map((p) => p.x).reduce(math.max);
  double get minY => outline.map((p) => p.y).reduce(math.min);
  double get maxY => outline.map((p) => p.y).reduce(math.max);
  double get widthM => maxX - minX;
  double get depthM => maxY - minY;
}

class _Result {
  const _Result({this.geometry, this.refusal});
  final SiteGeometry? geometry;
  final SiteRefusal? refusal;
}

class _Line {
  const _Line(this.x, this.y, this.dx, this.dy);
  final double x, y, dx, dy;
}

(double, double)? _intersect(_Line a, _Line b) {
  final den = a.dx * b.dy - a.dy * b.dx;
  if (den.abs() < 1e-12) return null;
  final t = ((b.x - a.x) * b.dy - (b.y - a.y) * b.dx) / den;
  return (a.x + a.dx * t, a.y + a.dy * t);
}

double _signedArea(List<SitePoint> p) {
  var s = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i];
    final b = p[(i + 1) % p.length];
    s += a.x * b.y - b.x * a.y;
  }
  return s / 2;
}

bool _inPolygon(List<SitePoint> poly, double x, double y) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i];
    final b = poly[j];
    final cross = (a.x - x) * (b.y - y) - (b.x - x) * (a.y - y);
    if (cross.abs() < 1e-9 &&
        x >= math.min(a.x, b.x) - 1e-9 &&
        x <= math.max(a.x, b.x) + 1e-9 &&
        y >= math.min(a.y, b.y) - 1e-9 &&
        y <= math.max(a.y, b.y) + 1e-9) {
      return true; // on an edge counts as inside, as PlanRect does
    }
    if ((a.y > y) != (b.y > y) &&
        x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

/// The index of the first edge that crosses a later one, or null.
int? _selfIntersection(List<SitePoint> p) {
  for (var i = 0; i < p.length; i++) {
    for (var j = i + 1; j < p.length; j++) {
      if (j == i || (j + 1) % p.length == i || (i + 1) % p.length == j)
        continue;
      if (_segmentsCross(
        p[i],
        p[(i + 1) % p.length],
        p[j],
        p[(j + 1) % p.length],
      )) {
        return i;
      }
    }
  }
  return null;
}

bool _segmentsCross(SitePoint a, SitePoint b, SitePoint c, SitePoint d) {
  double cross(SitePoint o, SitePoint p, SitePoint q) =>
      (p.x - o.x) * (q.y - o.y) - (p.y - o.y) * (q.x - o.x);
  final d1 = cross(a, b, c);
  final d2 = cross(a, b, d);
  final d3 = cross(c, d, a);
  final d4 = cross(c, d, b);
  return ((d1 > 1e-9 && d2 < -1e-9) || (d1 < -1e-9 && d2 > 1e-9)) &&
      ((d3 > 1e-9 && d4 < -1e-9) || (d3 < -1e-9 && d4 > 1e-9));
}

/// Ear clipping: the outline broken into triangles by vertex index, in the
/// outline's counter-clockwise order. A simple polygon always has an ear, and
/// the outline has already been checked for crossings before this runs.
List<List<int>> _triangulate(List<SitePoint> p) {
  final n = p.length;
  if (n < 3) return const [];
  final idx = [for (var i = 0; i < n; i++) i];
  final out = <List<int>>[];
  var guard = 0;
  while (idx.length > 3 && guard++ < 4 * n * n) {
    var clipped = false;
    for (var i = 0; i < idx.length; i++) {
      final i0 = idx[(i - 1 + idx.length) % idx.length];
      final i1 = idx[i];
      final i2 = idx[(i + 1) % idx.length];
      final a = p[i0], b = p[i1], c = p[i2];
      final cross = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
      if (cross <= 1e-12) continue;
      var containsOther = false;
      for (final j in idx) {
        if (j == i0 || j == i1 || j == i2) continue;
        if (_inTriangle(p[j], a, b, c)) {
          containsOther = true;
          break;
        }
      }
      if (containsOther) continue;
      out.add([i0, i1, i2]);
      idx.removeAt(i);
      clipped = true;
      break;
    }
    if (!clipped) break;
  }
  if (idx.length == 3) out.add([idx[0], idx[1], idx[2]]);
  return out;
}

bool _inTriangle(SitePoint p, SitePoint a, SitePoint b, SitePoint c) {
  double cross(SitePoint o, SitePoint u, SitePoint v) =>
      (u.x - o.x) * (v.y - o.y) - (u.y - o.y) * (v.x - o.x);
  final d1 = cross(a, b, p);
  final d2 = cross(b, c, p);
  final d3 = cross(c, a, p);
  final hasNeg = d1 < -1e-12 || d2 < -1e-12 || d3 < -1e-12;
  final hasPos = d1 > 1e-12 || d2 > 1e-12 || d3 > 1e-12;
  return !(hasNeg && hasPos);
}
