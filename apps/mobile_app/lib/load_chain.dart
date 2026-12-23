// The load chain: what carries what, and how much of it.
//
// Every element in the building stands on something else. A panel of slab
// delivers its load to the four beams around it, a beam delivers half of what
// it carries to each of the two columns it frames into, a column delivers its
// whole base load to the footing under it, and the footing delivers it to the
// soil. Until now each of those steps lived in a different screen and none of
// them was joined to the next: the slab was designed on an areal load, the beam
// on a line load typed beside it, the column on a tributary area the model
// worked out, and the footing on a Pu somebody typed. Four numbers for one
// load, and no screen could say whether the fourth was the first.
//
// This is the join. It is one graph, built once from the model, with the area
// and the force written on every edge, and it holds the one condition that
// makes the whole thing worth reading: what leaves the slabs equals what
// reaches the soil, or the difference is named. A load that is lost is as wrong
// as a load counted twice, and neither is visible in a total that looks
// plausible.
//
// The split of a panel between its four beams is the 45 degree yield line, and
// a panel longer than twice its short side is a one-way strip that spans the
// short way. Both conserve the panel's area exactly, which is what lets the
// graph be checked rather than trusted.
//
// Pure Dart: no Flutter, no file.

import 'building_model.dart';

enum ChainKind { panel, beam, column, footing, soil }

class ChainElement {
  const ChainElement({
    required this.id,
    required this.kind,
    required this.label,
  });

  final String id;
  final ChainKind kind;

  /// The name a reader sees: 'S1', 'B7', 'C3', 'F-C3', 'SOIL'.
  final String label;
}

/// One edge: [from] carries [loadKN] to [to]. For a panel the edge also carries
/// the area of panel that travels along it, because a reader asks "how many
/// square metres of S1 lands on C3", not only how many kN.
class ChainLink {
  const ChainLink({
    required this.from,
    required this.to,
    required this.areaM2,
    required this.loadKN,
    required this.basis,
  });

  final String from;
  final String to;
  final double areaM2;

  /// Per floor for the slab-to-beam and beam-to-column edges; the base load for
  /// the column-to-footing and footing-to-soil edges.
  final double loadKN;

  /// How the share was made, in the words the screen prints.
  final String basis;
}

/// One complete route from a panel to a column: the slab area and the force
/// that reaches the column through one beam.
class ChainPath {
  const ChainPath({
    required this.panelId,
    required this.beamId,
    required this.columnId,
    required this.areaM2,
    required this.loadKN,
  });

  final String panelId, beamId, columnId;
  final double areaM2;
  final double loadKN;
}

/// A footing as the chain needs it: which column it is under, its footprint,
/// and the Pu the footings screen designed it on. The chain does not design;
/// it checks that the design was given the load the chain computes.
class ChainFooting {
  const ChainFooting({
    required this.code,
    required this.columnId,
    required this.sizeBM,
    required this.sizeLM,
    required this.designedPuKN,
  });

  final String code;
  final String columnId;
  final double sizeBM, sizeLM;
  final double designedPuKN;

  double get areaM2 => sizeBM * sizeLM;
}

/// A check on one element: what came in, what went out, and whether the two
/// agree.
class ChainCheck {
  const ChainCheck({
    required this.elementId,
    required this.inKN,
    required this.outKN,
    required this.note,
  });

  final String elementId;
  final double inKN;
  final double outKN;
  final String note;

  double get differenceKN => inKN - outKN;
  bool get ok => differenceKN.abs() <= LoadChain.toleranceKN;
}

class LoadChain {
  LoadChain._({
    required this.elements,
    required this.links,
    required this.paths,
    required this.floors,
    required this.arealKNm2,
    required this.panelAreaM2,
    required this.footings,
  });

  /// The largest difference treated as arithmetic noise rather than a leak. A
  /// kilonewton in ten million is far below anything a design can notice and
  /// far above double-precision rounding on these sums.
  static const double toleranceKN = 1e-6;

  final List<ChainElement> elements;
  final List<ChainLink> links;
  final List<ChainPath> paths;
  final int floors;
  final double arealKNm2;
  final double panelAreaM2;
  final List<ChainFooting> footings;

  ChainElement? element(String id) {
    for (final e in elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// What arrives at [id]: the edges that end on it.
  List<ChainLink> arrivingAt(String id) => [
    for (final l in links)
      if (l.to == id) l,
  ];

  /// What [id] sends on: the edges that leave it.
  List<ChainLink> leavingFrom(String id) => [
    for (final l in links)
      if (l.from == id) l,
  ];

  /// Every route from a panel to a column, optionally narrowed.
  List<ChainPath> pathsTo(String columnId) => [
    for (final p in paths)
      if (p.columnId == columnId) p,
  ];

  List<ChainPath> pathsFrom(String panelId) => [
    for (final p in paths)
      if (p.panelId == panelId) p,
  ];

  /// The area of one panel that reaches one column, through one beam. Null when
  /// the beam carries no part of that panel, which is a different answer from
  /// zero and is printed as such.
  ChainPath? pathOf({
    required String panelId,
    required String beamId,
    required String columnId,
  }) {
    for (final p in paths) {
      if (p.panelId == panelId &&
          p.beamId == beamId &&
          p.columnId == columnId) {
        return p;
      }
    }
    return null;
  }

  /// The panel load for one floor: every panel's area times the areal load.
  double get panelTotalKN => panelAreaM2 * arealKNm2;

  /// What the columns take, per floor. Equal to [panelTotalKN] when the chain
  /// is closed, and the whole point of the module is that it is computed from
  /// the edges rather than set equal to it.
  double get columnTotalPerFloorKN => _sum([
    for (final e in elements)
      if (e.kind == ChainKind.column) e.id,
  ]);

  /// The base load in the columns: every floor's share, once.
  double get columnTotalBaseKN => columnTotalPerFloorKN * floors;

  /// What reaches the soil, over every footing in the chain.
  double get soilTotalKN => _sum([kSoil]);

  /// The base load that has no footing under it: columns the footings screen
  /// does not cover. It is a real quantity, and printing it is the honest
  /// alternative to a total that quietly leaves it out.
  double get noPathKN {
    var out = 0.0;
    for (final e in elements) {
      if (e.kind != ChainKind.column) continue;
      final downstream = leavingFrom(e.id);
      // The column's own edges are per floor; what lands on the ground is the
      // base load, so the floors are multiplied in here once.
      if (downstream.isEmpty) out += _sum([e.id]) * floors;
    }
    return out;
  }

  /// The whole chain's one number: what the slabs put in, less what the soil
  /// takes, in kN, at base level.
  double get differenceKN => panelTotalKN * floors - soilTotalKN - noPathKN;

  /// True when every edge's source holds as much as it sends, and the base
  /// total is accounted for.
  bool get conserved =>
      differenceKN.abs() <= toleranceKN && checks.every((c) => c.ok);

  /// True when the arithmetic closes and every column has something under it.
  /// [conserved] is the arithmetic alone: a chain whose columns stand on
  /// nothing is still balanced, and saying only that would be the wrong
  /// impression.
  bool get closed => conserved && noPathKN <= toleranceKN;

  /// One line per element that has something arriving and something leaving:
  /// the beam that takes from four panels and gives to two columns, the column
  /// that takes from four beams and gives to one footing.
  List<ChainCheck> get checks {
    final out = <ChainCheck>[];
    for (final e in elements) {
      // A panel is where the load starts and the soil is where it ends: neither
      // has a side to compare. Every element in between does.
      if (e.kind == ChainKind.panel || e.kind == ChainKind.soil) continue;
      final inKN = _sum([e.id]);
      final leaving = leavingFrom(e.id);
      if (leaving.isEmpty) continue;
      final outKN = leaving.fold(0.0, (a, l) => a + l.loadKN);
      // The column's incoming edges are per floor and its outgoing edge is the
      // base, so the base is compared with the per-floor total times floors.
      final expected = e.kind == ChainKind.column ? inKN * floors : inKN;
      out.add(
        ChainCheck(
          elementId: e.id,
          inKN: expected,
          outKN: outKN,
          note: e.kind == ChainKind.column
              ? 'per floor ${_f(inKN)} kN over $floors floors'
              : '${leaving.length} edge${leaving.length == 1 ? '' : 's'} out',
        ),
      );
    }
    return out;
  }

  double _sum(List<String> ids) {
    var total = 0.0;
    for (final l in links) {
      if (ids.contains(l.to)) total += l.loadKN;
    }
    return total;
  }

  static String _f(double v) => v.toStringAsFixed(2);

  static const String kSoil = 'SOIL';

  /// The chain for a model, with the footings the project has under it.
  ///
  /// Beam and column ids are the model's own, so a row on the screen names the
  /// same member the Beams and Columns screens do.
  static LoadChain build(
    BuildingModel model, {
    List<ChainFooting> footings = const [],
  }) {
    final xs = model.xLines, ys = model.yLines;
    final nx = model.xSpans.length, ny = model.ySpans.length;
    final w = model.designLoadKnm2;

    final elements = <ChainElement>[];
    final links = <ChainLink>[];
    final paths = <ChainPath>[];

    // The model numbers its columns over the grid lines, not the bays: there
    // are ny + 1 lines in Y, so a column's number strides by that. Panels
    // stride by the bay count. The two are not the same number and reading one
    // as the other puts a beam's load on the wrong column.
    String columnId(int i, int j) => 'C${i * (ny + 1) + j + 1}';
    String xBeamId(int i, int j) => 'B${j * nx + i + 1}';
    // The X-running beams come first in the model's own list, one per Y line
    // (ny + 1 of them), so the Y-running beams start after that block.
    String yBeamId(int i, int j) => 'B${nx * (ny + 1) + i * ny + j + 1}';

    // Panels first: one per bay, with the area the model already holds.
    var panelArea = 0.0;
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < ny; j++) {
        final id = 'S${i * ny + j + 1}';
        final area = model.xSpans[i] * model.ySpans[j];
        panelArea += area;
        elements.add(
          ChainElement(
            id: id,
            kind: ChainKind.panel,
            label:
                '$id  (${model.xSpans[i].toStringAsFixed(2)} x '
                '${model.ySpans[j].toStringAsFixed(2)} m)',
          ),
        );
      }
    }

    for (var j = 0; j < ys.length; j++) {
      for (var i = 0; i < nx; i++) {
        elements.add(
          ChainElement(
            id: xBeamId(i, j),
            kind: ChainKind.beam,
            label: '${xBeamId(i, j)}  (along X, on Y line ${j + 1})',
          ),
        );
      }
    }
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ny; j++) {
        elements.add(
          ChainElement(
            id: yBeamId(i, j),
            kind: ChainKind.beam,
            label: '${yBeamId(i, j)}  (along Y, on X line ${i + 1})',
          ),
        );
      }
    }
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ys.length; j++) {
        final id = columnId(i, j);
        elements.add(
          ChainElement(
            id: id,
            kind: ChainKind.column,
            label:
                '$id  (at ${xs[i].toStringAsFixed(2)}, '
                '${ys[j].toStringAsFixed(2)} m)',
          ),
        );
      }
    }

    // The split of every panel between its four beams.
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < ny; j++) {
        final panel = 'S${i * ny + j + 1}';
        final a = model.xSpans[i], b = model.ySpans[j];
        final area = a * b;
        final shortIsX = a <= b;
        final shortSide = shortIsX ? a : b;
        final longSide = shortIsX ? b : a;
        final twoWay = longSide / shortSide <= 2.0;

        // The share that goes to each of the four bounding beams.
        // Two-way: a triangle of base a and height a/2 at each short side, a
        // trapezoid of area (a/4)(2b - a) at each long side, with a the short
        // side. One-way: half the panel to each of the two supports that carry
        // the short span, and nothing to the other two.
        final triangle = shortSide * shortSide / 4.0;
        final trapezoid = shortSide * (2 * longSide - shortSide) / 4.0;
        final strip = area / 2.0;

        // The beams on the short sides carry the triangle; the ones on the long
        // sides carry the trapezoid. A beam running in X sits on a Y line, so it
        // bounds the panel along a side of length a (the X extent): it is a
        // short-side beam when a is the short side.
        // A one-way panel spans its short direction, and the supports that
        // carry that span are the beams across it: when x is the short side,
        // they are the beams running in Y.
        final shareXBeam = !twoWay
            ? (shortIsX ? 0.0 : strip)
            : (shortIsX ? triangle : trapezoid);
        final shareYBeam = !twoWay
            ? (shortIsX ? strip : 0.0)
            : (shortIsX ? trapezoid : triangle);
        final basisX = !twoWay
            ? 'one-way strip ${_f(shareXBeam)} m2'
            : (shortIsX
                  ? '45 deg triangle ${_f(shareXBeam)} m2'
                  : '45 deg trapezoid ${_f(shareXBeam)} m2');
        final basisY = !twoWay
            ? 'one-way strip ${_f(shareYBeam)} m2'
            : (shortIsX
                  ? '45 deg trapezoid ${_f(shareYBeam)} m2'
                  : '45 deg triangle ${_f(shareYBeam)} m2');

        void addPanelShare(String beam, double areaShare, String basis) {
          if (areaShare <= 0) return;
          links.add(
            ChainLink(
              from: panel,
              to: beam,
              areaM2: areaShare,
              loadKN: areaShare * w,
              basis: basis,
            ),
          );
        }

        // Two X beams bound the panel: on Y lines j and j+1.
        addPanelShare(xBeamId(i, j), shareXBeam, basisX);
        addPanelShare(xBeamId(i, j + 1), shareXBeam, basisX);
        // Two Y beams bound it: on X lines i and i+1.
        addPanelShare(yBeamId(i, j), shareYBeam, basisY);
        addPanelShare(yBeamId(i + 1, j), shareYBeam, basisY);
      }
    }

    // Each beam gives half of what it carries to each of the two columns it
    // frames into, which is what a simple span does.
    for (var j = 0; j < ys.length; j++) {
      for (var i = 0; i < nx; i++) {
        final beam = xBeamId(i, j);
        final carried = links
            .where((l) => l.to == beam)
            .fold(0.0, (a, l) => a + l.loadKN);
        final half = carried / 2.0;
        for (final c in [columnId(i, j), columnId(i + 1, j)]) {
          links.add(
            ChainLink(
              from: beam,
              to: c,
              areaM2: 0,
              loadKN: half,
              basis: 'half of ${_f(carried)} kN, one end of the span',
            ),
          );
        }
      }
    }
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ny; j++) {
        final beam = yBeamId(i, j);
        final carried = links
            .where((l) => l.to == beam)
            .fold(0.0, (a, l) => a + l.loadKN);
        final half = carried / 2.0;
        for (final c in [columnId(i, j), columnId(i, j + 1)]) {
          links.add(
            ChainLink(
              from: beam,
              to: c,
              areaM2: 0,
              loadKN: half,
              basis: 'half of ${_f(carried)} kN, one end of the span',
            ),
          );
        }
      }
    }

    // The routes a reader asks about: which panel, through which beam, into
    // which column, and how much of it.
    for (final l in links) {
      if (!l.from.startsWith('S')) continue;
      final beam = l.to;
      final panelAreaShare = l.areaM2;
      final panelLoadShare = l.loadKN;
      final ends = [
        for (final k in links)
          if (k.from == beam) k.to,
      ];
      for (final c in ends) {
        paths.add(
          ChainPath(
            panelId: l.from,
            beamId: beam,
            columnId: c,
            areaM2: panelAreaShare / 2.0,
            loadKN: panelLoadShare / 2.0,
          ),
        );
      }
    }

    // The footings, under the columns their code names.
    final placed = <String, ChainFooting>{};
    for (final f in footings) {
      if (placed.containsKey(f.columnId)) continue;
      placed[f.columnId] = f;
      final footingId = 'F-${f.code}';
      elements.add(
        ChainElement(
          id: footingId,
          kind: ChainKind.footing,
          label:
              '${f.code}  (${f.sizeBM.toStringAsFixed(2)} x '
              '${f.sizeLM.toStringAsFixed(2)} m under ${f.columnId})',
        ),
      );
      final base = links
          .where((l) => l.to == f.columnId)
          .fold(0.0, (a, l) => a + l.loadKN);
      links.add(
        ChainLink(
          from: f.columnId,
          to: footingId,
          areaM2: f.areaM2,
          loadKN: base * model.floors,
          basis: '${_f(base)} kN per floor over ${model.floors} floors',
        ),
      );
    }

    // The soil, under every footing.
    if (placed.isNotEmpty) {
      elements.add(
        const ChainElement(id: kSoil, kind: ChainKind.soil, label: 'Soil'),
      );
      for (final f in placed.values) {
        final load = links
            .where((l) => l.to == 'F-${f.code}')
            .fold(0.0, (a, l) => a + l.loadKN);
        links.add(
          ChainLink(
            from: 'F-${f.code}',
            to: kSoil,
            areaM2: f.areaM2,
            loadKN: load,
            basis:
                'bearing pressure ${_f(load / (f.areaM2 == 0 ? 1 : f.areaM2))} '
                'kN/m2 over ${_f(f.areaM2)} m2',
          ),
        );
      }
    }

    return LoadChain._(
      elements: elements,
      links: links,
      paths: paths,
      floors: model.floors,
      arealKNm2: w,
      panelAreaM2: panelArea,
      footings: footings,
    );
  }

  /// The base load on one column, and the Pu the footings screen designed its
  /// footing on, side by side. A footing sized on a number the chain does not
  /// reproduce is a footing sized on the wrong number, and this is where that
  /// is visible.
  double designedPuFor(String columnId) {
    for (final f in footings) {
      if (f.columnId == columnId) return f.designedPuKN;
    }
    return 0;
  }
}
