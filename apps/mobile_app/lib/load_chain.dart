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

import 'dart:math' as math;

import 'building_model.dart';
import 'continuous_beam.dart';
import 'load_model.dart';
import 'l10n.dart';

enum ChainKind { panel, beam, column, footing, pile, soil, selfWeight }

/// A hole in a floor: a skylight, a stair well, a duct. It takes its area out
/// of the panel it sits in, and the load that would have stood on it never
/// reaches the beams - which is the whole point of carrying it in the model
/// rather than assuming a solid plate.
class SlabOpening {
  const SlabOpening({
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    this.label = 'opening',
    this.level = 0,
  });

  final double x0, y0, x1, y1;
  final String label;

  /// The storey whose floor this hole is in. The chain applies the holes to
  /// the slab it solves; the storey is carried so a hole on the fourth floor
  /// is not silently a hole in the ground floor's slab.
  final int level;

  double get areaM2 => (x1 - x0).abs() * (y1 - y0).abs();

  /// The part of this opening inside the rectangle given, in m2.
  double areaWithin(double left, double bottom, double right, double top) {
    final w = (math.min(x1, right) - math.max(x0, left)).clamp(0.0, 1e9);
    final h = (math.min(y1, top) - math.max(y0, bottom)).clamp(0.0, 1e9);
    return w * h;
  }
}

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
/// Where a stage's number came from: something the engineer typed, or a
/// number the element above it produced.
enum ChainSource { input, derived, clause }

/// One level of the chain: its total, and the sentence that says what the
/// total is made of.
class ChainStage {
  const ChainStage({
    required this.name,
    required this.perFloorKN,
    required this.totalKN,
    required this.source,
    required this.kind,
    this.notComputed,
  });

  final String name;

  /// Null when the stage could not be computed: an input it needs is not
  /// entered. A stage with no number is not a stage with a zero - a zero is a
  /// number an engineer reads as "nothing arrives here", and the whole point of
  /// the chain is that nothing arrives here by accident.
  final double? perFloorKN;
  final double? totalKN;

  /// Why there is no number, in the words the screen prints. Null when the
  /// stage has one.
  final String? notComputed;

  final String source;
  final ChainSource kind;

  bool get computed => totalKN != null;
}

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
    required this.openingAreaM2,
    required this.selfWeightKN,
    this.beamWeightKN = 0,
    this.wallKN = 0,
    this.pilesPerFooting = 0,
    this.pileCapacityKN,
    this.columnsWithoutLength = const [],
    this.loads,
    this.lineBalances = const [],
  });

  /// The largest difference treated as arithmetic noise rather than a leak. A
  /// kilonewton in ten million is far below anything a design can notice and
  /// far above double-precision rounding on these sums.
  static const double toleranceKN = 1e-6;

  final List<ChainElement> elements;
  final List<ChainLink> links;
  final List<ChainPath> paths;
  final int floors;

  /// The design load the chain is built on, or null while the project has no
  /// design load: a chain on a number nobody entered carries that number to the
  /// soil with every check passing.
  final double? arealKNm2;
  final double panelAreaM2;
  final List<ChainFooting> footings;

  /// The area the holes took out of the floors, and the columns' own weight.
  final double openingAreaM2;
  final double selfWeightKN;

  /// The beams' own weight over one floor, in kN: every segment's section below
  /// the slab, over its own length, at the concrete's density. The part of the
  /// beam inside the slab is not counted again - the slab's weight is already
  /// in the areal load, and a full depth would put it in twice.
  final double beamWeightKN;

  /// The walls the beams carry over one floor, in kN: the exterior lines' wall
  /// height at the wall's own weight per square metre. Zero when the project
  /// has no walls.
  final double wallKN;

  /// How many piles stand under each footing, and what one pile may carry. Zero
  /// and null are the ordinary footing-on-soil case.
  final int pilesPerFooting;
  final double? pileCapacityKN;

  /// The columns the levels gave no length. Their own weight is not in the
  /// chain, so the base the soil takes is short by exactly those columns, and
  /// the stages that depend on it say so instead of printing a total that is
  /// quietly missing a part.
  final List<String> columnsWithoutLength;

  /// Every pile whose share is over the capacity it was given, with the share
  /// and the capacity. Empty when no pile is over, and empty when no capacity
  /// was given at all - a pile without a capacity is not a pile that passes.
  List<(String, double, double)> get pilesOverCapacity {
    final capacity = pileCapacityKN;
    if (capacity == null || pilesPerFooting <= 0) return const [];
    final out = <(String, double, double)>[];
    for (final e in elements) {
      if (e.kind != ChainKind.pile) continue;
      final share = _sum([e.id]) / pilesPerFooting;
      if (share > capacity + toleranceKN) out.add((e.id, share, capacity));
    }
    return out;
  }

  /// The loads the areal figure is built from: the slab's self weight, the
  /// finishes, and the live load. Null when the chain was given only a total.
  final LoadModel? loads;

  /// One balance per beam line: the load its segments carry against the
  /// reactions its supports give. The reactions are the solver's, so a segment
  /// on its own need not balance - the line does, and that is what is checked.
  final List<ChainCheck> lineBalances;

  ChainElement? element(String id) {
    for (final e in elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// What arrives at [id]: the edges that end on it.
  /// The chain's own base load at a column: the floors' share once per floor,
  /// and the column's own weight once.
  ///
  /// The one expression for it. It was written out at each call site - in the
  /// footing rows, in the chain screen's base row, in the add-footings action -
  /// and a number that is written out three times is a number that will one day
  /// be three numbers.
  double baseLoadOf(String columnId) {
    final perFloor = arrivingAt(columnId)
        .where((l) => l.from != kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final own = arrivingAt(columnId)
        .where((l) => l.from == kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    return perFloor * floors + own;
  }

  List<ChainLink> arrivingAt(String id) => [
    for (final l in links)
      if (l.to == id) l,
  ];

  /// What [id] sends on: the edges that leave it.
  /// What arrives at an element, in kN: the sum of every edge into it.
  double loadInto(String id) => _sum([id]);

  /// The element's own weight, in kN: the self-weight edge into it, and nothing
  /// else. Zero when the element is not a solid the chain weighs.
  double selfWeightOf(String id) => _sumFrom(kSelfWeight, id);

  List<ChainLink> leavingFrom(String id) => [
    for (final l in links)
      if (l.from == id) l,
  ];

  /// Every route from a panel to a column, optionally narrowed.
  /// What one floor's load at this column is made of, so a screen can print an
  /// equation that produces the number beside it.
  ///
  /// The column's floor load is the slab the panels hand it plus the beams' own
  /// weight and the wall that arrive on the same routes. Printing "area x the
  /// areal load" against the total was an equation that gave 96.40 kN for a
  /// number of 237.89: true of the slab's share and of nothing else.
  ({double areaM2, double panelShareKN, double arrivingKN, double gapKN})
  floorSplitFor(String columnId) {
    final area = pathsTo(columnId).fold(0.0, (a, p) => a + p.areaM2);
    final arriving = arrivingAt(columnId).fold(0.0, (a, l) => a + l.loadKN);
    final panel = arealKNm2 == null ? 0.0 : area * arealKNm2!;
    return (
      areaM2: area,
      panelShareKN: panel,
      arrivingKN: arriving,
      gapKN: arriving - panel,
    );
  }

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
  /// The chain, level by level, with what each level's number is made of and
  /// where it came from.
  ///
  /// A chain that cannot say where each number came from is a list of numbers
  /// standing beside each other. Every stage below names its source: an input,
  /// a total of the stage above it, or the element that produced it.
  List<ChainStage> get stages {
    final perFloor = panelTotalKN;
    final beamsPerFloor = _sum([
      for (final e in elements)
        if (e.kind == ChainKind.beam) e.id,
    ]);

    // A stage with no number is null, not zero. The two inputs the first stage
    // needs are the slab's area and the load on it; without either there is no
    // chain to follow, and a zero at the top would carry a zero to the soil
    // with every check passing.
    final w = arealKNm2;
    final slabMissing = w == null
        ? 'no design load: a load on the Loads screen is not entered'
        : panelAreaM2 <= 0
        ? 'no panel area: the grid has no bay'
        : w <= 0
        ? 'no areal load: the Loads screen has none'
        : null;
    final noFootings = footings.isEmpty
        ? 'no footing is designed, so nothing stands on the soil'
        : null;
    final noSelfWeight = columnsWithoutLength.isNotEmpty
        ? 'no length for ${columnsWithoutLength.length} column'
              '${columnsWithoutLength.length == 1 ? '' : 's'}: the levels give '
              'none, so their own weight is not in the chain'
        : selfWeightKN <= 0
        ? 'no column length: the levels give none, so the columns weigh nothing here'
        : null;

    final out = <ChainStage>[
      ChainStage(
        name: 'Slab',
        perFloorKN: slabMissing == null ? perFloor : null,
        totalKN: slabMissing == null ? (perFloor ?? 0) * floors : null,
        // perFloor is the slab's own share; it is only built when the load is
        // there, so a null here means the stage is not computed, not zero.
        notComputed: slabMissing,
        source:
            '${_f(panelAreaM2)} m2 of net slab x '
            '${w == null ? 'no design load' : '${w.toStringAsFixed(3)} kN/m2'}, '
            'over $floors floors',
        kind: ChainSource.input,
      ),
      ChainStage(
        name: 'Beams',
        perFloorKN: slabMissing == null ? beamsPerFloor : null,
        totalKN: slabMissing == null ? beamsPerFloor * floors : null,
        notComputed: slabMissing,
        source:
            'the panels\' share by the 45 degree yield line, every beam, '
            'every line',
        kind: ChainSource.derived,
      ),
      ChainStage(
        name: 'Beams\' own weight',
        perFloorKN: beamWeightKN,
        totalKN: beamWeightKN * floors,
        source:
            'each segment, its width x the net depth below the slab, over '
            'its own length at the concrete density',
        kind: ChainSource.derived,
      ),
      ChainStage(
        name: 'Walls',
        perFloorKN: wallKN,
        totalKN: wallKN * floors,
        source: 'the exterior lines only, the wall height at the wall weight',
        kind: ChainSource.derived,
      ),
      ChainStage(
        name: 'Columns',
        perFloorKN: slabMissing == null ? columnTotalPerFloorKN : null,
        totalKN: slabMissing == null ? columnTotalPerFloorKN * floors : null,
        notComputed: slabMissing,
        source: 'the continuous beams\' reactions at their supports',
        kind: ChainSource.derived,
      ),
      ChainStage(
        name: 'Columns\' own weight',
        perFloorKN: 0,
        totalKN: noSelfWeight == null ? selfWeightKN : null,
        notComputed: noSelfWeight,
        source: 'each column, its section over its own length at 25 kN/m3',
        kind: ChainSource.derived,
      ),
      ChainStage(
        name: 'Footings',
        perFloorKN: 0,
        totalKN: noFootings != null || noSelfWeight != null
            ? null
            : columnTotalBaseKN + selfWeightKN,
        notComputed: noFootings ?? noSelfWeight,
        source: 'each column\'s floors plus the column itself',
        kind: ChainSource.derived,
      ),
      if (pilesPerFooting > 0)
        ChainStage(
          name: 'Piles',
          perFloorKN: 0,
          totalKN: soilTotalKN,
          source:
              '$pilesPerFooting under each footing, the same load through a '
              'narrower point',
          kind: ChainSource.derived,
        ),
      ChainStage(
        name: 'Soil',
        perFloorKN: 0,
        totalKN: noFootings != null || noSelfWeight != null
            ? null
            : soilTotalKN,
        notComputed: noFootings ?? noSelfWeight,
        source: 'the bearing pressure under every footing',
        kind: ChainSource.derived,
      ),
    ];
    return out;
  }

  /// What the columns that have no footing under them take, at the base. It is
  /// the one line that makes the first and the last stage differ.
  double get unfoundedBaseKN => noPathKN;

  /// The first stage's total against the last one's, in kN.
  /// Null when either end has no number: a difference against a missing stage
  /// is not a difference, it is a hole with a number drawn over it.
  double? get firstToLastKN {
    final s = stages;
    if (s.isEmpty) return null;
    final first = s.first.totalKN;
    final last = s.last.totalKN;
    if (first == null || last == null) return null;
    return last - first;
  }

  /// The slabs' total, or null while there is no design load.
  double? get panelTotalKN {
    final w = arealKNm2;
    return w == null ? null : panelAreaM2 * w;
  }

  /// What the columns take, per floor. Equal to [panelTotalKN] when the chain
  /// is closed, and the whole point of the module is that it is computed from
  /// the edges rather than set equal to it.
  double get columnTotalPerFloorKN {
    // The columns' own weight is not a floor's load: it is added once, at the
    // base, so it is left out of this total and reported on its own.
    var total = 0.0;
    for (final e in elements) {
      if (e.kind != ChainKind.column) continue;
      total += _sum([e.id]) - _sumFrom(kSelfWeight, e.id);
    }
    return total;
  }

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
      // The column's own edges are per floor except its own weight, which is
      // one solid counted once: multiplying every edge by the floors would
      // count the column five times.
      if (downstream.isEmpty) {
        final own = _sumFrom(kSelfWeight, e.id);
        out += (_sum([e.id]) - own) * floors + own;
      }
    }
    return out;
  }

  /// The whole chain's one number: what the slabs put in, less what the soil
  /// takes, in kN, at base level. Null while a stage it needs is missing.
  double? get differenceKN {
    final panels = panelTotalKN;
    if (panels == null) return null;
    return panels * floors +
        beamWeightKN * floors +
        wallKN * floors +
        selfWeightKN -
        soilTotalKN -
        noPathKN;
  }

  /// True when every edge's source holds as much as it sends, and the base
  /// total is accounted for.
  /// True only when every stage has a number and the arithmetic closes. A
  /// chain with a hole in it is not conserved: the missing stage is the thing
  /// to look at, and a zero difference across a hole is arithmetic, not a
  /// result.
  bool get complete => stages.every((s) => s.computed);

  /// Null while the chain has a hole in it: a conservation check that passes
  /// on two unknowns is worse than no check, and one that says "not conserved"
  /// about a chain it could not finish is a false accusation. Neither answer is
  /// true of an incomplete chain, so it has none.
  bool? get conserved {
    if (!complete) return null;
    final d = differenceKN;
    if (d == null) return null;
    return d.abs() <= toleranceKN && checks.every((c) => c.ok);
  }

  /// True when the arithmetic closes and every column has something under it.
  /// [conserved] is the arithmetic alone: a chain whose columns stand on
  /// nothing is still balanced, and saying only that would be the wrong
  /// impression.
  bool? get closed {
    final c = conserved;
    return c == null ? null : c && noPathKN <= toleranceKN;
  }

  /// One line per element that has something arriving and something leaving:
  /// the beam that takes from four panels and gives to two columns, the column
  /// that takes from four beams and gives to one footing.
  List<ChainCheck> get checks {
    final out = <ChainCheck>[];
    for (final e in elements) {
      // A panel is where the load starts and the soil is where it ends: neither
      // has a side to compare. Every element in between does.
      if (e.kind == ChainKind.panel ||
          e.kind == ChainKind.soil ||
          e.kind == ChainKind.selfWeight ||
          // A beam segment's edges are the line's reactions attributed back to
          // it; the line balances and the segments are shares of it.
          e.kind == ChainKind.beam) {
        continue;
      }
      final inKN = _sum([e.id]);
      final leaving = leavingFrom(e.id);
      if (leaving.isEmpty) continue;
      final outKN = leaving.fold(0.0, (a, l) => a + l.loadKN);
      // The column's incoming edges are per floor except its own weight, which
      // is one solid and is counted once. So the base is the floors' share
      // times the floors, plus the column itself.
      final own = _sumFrom(kSelfWeight, e.id);
      final expected = e.kind == ChainKind.column
          ? (inKN - own) * floors + own
          : inKN;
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

  /// What one named source sends to [id].
  double _sumFrom(String from, String id) {
    var total = 0.0;
    for (final l in links) {
      if (l.from == from && l.to == id) total += l.loadKN;
    }
    return total;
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
  static const String kSelfWeight = 'SELF-WEIGHT';
  static const String kBeamWeight = 'BEAM-WEIGHT';
  static const String kWalls = 'WALLS';

  /// The chain for a model, with the footings the project has under it.
  ///
  /// Beam and column ids are the model's own, so a row on the screen names the
  /// same member the Beams and Columns screens do.
  static LoadChain build(
    BuildingModel model, {
    List<ChainFooting> footings = const [],
    List<SlabOpening> openings = const [],

    /// The storey whose slab this chain solves. A hole on the fourth floor is
    /// not a hole in the ground floor's slab, and counting it there solves a
    /// slab nobody drew - in the direction that matters, a slab with a hole it
    /// does not have gets less steel.
    int level = 0,

    /// How many floors the chain multiplies one floor's frame by. Null is the
    /// model's own count, which is what a single-chain screen wants. A building
    /// chain passes 1 and stacks the storeys itself, so each storey's figures
    /// are that storey's own and nothing is multiplied twice.
    int? floorsOverride,

    /// The length of each column from the top of its footing to the floor it
    /// carries, by column id, in metres. Empty means the self weight is not
    /// counted, and the chain says so rather than adding a zero.
    Map<String, double> columnLengthsM = const {},
    double concreteKnm3 = 25,

    /// The wall on the exterior beam lines: its weight per square metre of
    /// elevation, and the clear height it stands in. Zero either one and no
    /// wall is counted, and the chain says so rather than adding a zero that
    /// reads like a wall that weighs nothing.
    double wallKnm2 = 0,
    double wallHeightM = 0,

    /// How many piles stand under each footing, and what one pile is allowed to
    /// carry. Zero piles means the footings bear on the soil directly, which is
    /// the ordinary case; a null capacity means the geotechnical report has not
    /// given one, and then the chain prints the share and refuses to call it
    /// within capacity instead of comparing it to a number nobody wrote.
    int pilesPerFooting = 0,
    double? pileCapacityKN,

    /// Whether the beams' own weight is counted. On, and it is what the app
    /// does: a beam is a solid the column carries. Off is only for a caller
    /// that needs the chain as it was before the weight was added, so the two
    /// can be compared.
    bool includeBeamWeight = true,

    /// The loads the areal figure is made of, so the screen can print the three
    /// lines separately instead of one total nobody can take apart.
    LoadModel? loads,

    /// The areal load to run the chain on, when it is not the design one.
    ///
    /// One use: the service chain. The floor's weight on a panel is the only
    /// part of this chain that carries factors - the beams' own weight and the
    /// wall are at 1.0 already - so handing in the unfactored areal load gives
    /// the unfactored load at every column, on the same links, by the same
    /// path. A crack width is a service-load question, and a number derived by
    /// dividing a factored one is a number nobody computed.
    double? arealKnm2Override,
  }) {
    final xs = model.xLines, ys = model.yLines;
    final nx = model.xSpans.length, ny = model.ySpans.length;
    final w = arealKnm2Override ?? model.designLoadKnm2;

    // No design load: there is no chain to follow, so none is built. Every
    // stage says so, and a chain of zeros would carry the zero to the soil
    // with every check passing.
    if (w == null) {
      return LoadChain._(
        elements: const [],
        links: const [],
        paths: const [],
        floors: floorsOverride ?? model.floors,
        arealKNm2: null,
        panelAreaM2: 0,
        footings: footings,
        openingAreaM2: 0,
        selfWeightKN: 0,
        pilesPerFooting: pilesPerFooting,
        pileCapacityKN: pileCapacityKN,
        loads: loads,
      );
    }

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

    // Panels first: one per bay, with the area the model already holds, less
    // whatever hole stands in it.
    var panelArea = 0.0;
    var openingArea = 0.0;
    final netAreaOf = <String, double>{};
    final onThisLevel = [
      for (final o in openings)
        if (o.level == level) o,
    ];
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < ny; j++) {
        final id = 'S${i * ny + j + 1}';
        final gross = model.xSpans[i] * model.ySpans[j];
        var holes = 0.0;
        for (final o in onThisLevel) {
          holes += o.areaWithin(xs[i], ys[j], xs[i + 1], ys[j + 1]);
        }
        if (holes > gross) holes = gross;
        final area = gross - holes;
        netAreaOf[id] = area;
        openingArea += holes;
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
        // The basis is a sentence the reader meets beside the area, so it is
        // translated where it is built: the screen cannot translate a string
        // that already carries the number.
        final basisX = !twoWay
            ? trf('one-way strip {0} m2', [_f(shareXBeam)])
            : (shortIsX
                  ? trf('45 deg triangle {0} m2', [_f(shareXBeam)])
                  : trf('45 deg trapezoid {0} m2', [_f(shareXBeam)]));
        final basisY = !twoWay
            ? trf('one-way strip {0} m2', [_f(shareYBeam)])
            : (shortIsX
                  ? trf('45 deg trapezoid {0} m2', [_f(shareYBeam)])
                  : trf('45 deg triangle {0} m2', [_f(shareYBeam)]));

        // A hole takes its area out of every share in proportion, so the four
        // shares still add up to the panel's own net area. Stated in the basis
        // so the reader knows a hole was taken out and how big it was.
        final net = netAreaOf[panel] ?? area;
        final scale = area == 0 ? 0.0 : net / area;
        final holeNote = openings.isEmpty
            ? ''
            : trf(' of {0} m2 net, {1} m2 opening', [_f(net), _f(area - net)]);

        void addPanelShare(String beam, double grossShare, String basis) {
          final areaShare = grossShare * scale;
          if (areaShare <= 0) return;
          final wLoad = w;
          links.add(
            ChainLink(
              from: panel,
              to: beam,
              areaM2: areaShare,
              loadKN: areaShare * wLoad,
              basis: '$basis$holeNote',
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

    // The beams' own weight, and the walls standing on them.
    //
    // Both are loads on the member itself, so they arrive at the columns
    // through the same reactions the panels do - which is the whole point: a
    // footing sized without them is a footing sized on less than the building
    // weighs.
    //
    // The depth is the net depth below the slab. The slab's own weight is
    // already in the areal load, and the part of the beam that sits inside the
    // slab is slab: taking the full depth would put that concrete in twice.
    final depthPerLine = model.beamDepthPerLineM;
    var beamWeightTotal = 0.0;
    var wallTotal = 0.0;

    void addLineLoads(
      String beamId,
      String lineName,
      double spanM, {
      required bool exterior,
    }) {
      // One law for a beam's own weight, shared with the frame: the line's own
      // depth, the slab deducted. This used to be written out here as well.
      final knm = includeBeamWeight
          ? model.beamSelfWeightKnm(lineName, depthPerLineM: depthPerLine)
          : 0.0;
      final own = knm * spanM;
      final net = model.beamNetDepthM(lineName, depthPerLineM: depthPerLine);
      if (own > 0) {
        beamWeightTotal += own;
        links.add(
          ChainLink(
            from: kBeamWeight,
            to: beamId,
            areaM2: 0,
            loadKN: own,
            basis:
                '${_f(model.beamWidthM * 1000)} x ${_f(net * 1000)} mm net x '
                '${_f(spanM)} m at ${_f(concreteKnm3)} kN/m3',
          ),
        );
      }
      if (exterior && (wallKnm2 <= 0 || wallHeightM <= 0)) {
        // An exterior line with no wall in it is a fact the chain states, not a
        // row it drops: a missing row reads as "there is no wall here" when what
        // is true is "the wall's weight or its height is not entered". The row
        // stays and carries the reason, with a load of zero and no claim.
        links.add(
          ChainLink(
            from: kWalls,
            to: beamId,
            areaM2: 0,
            loadKN: 0,
            basis: wallKnm2 <= 0
                ? 'not counted: the wall weighs ${_f(wallKnm2)} kN/m2'
                : 'not counted: the wall is ${_f(wallHeightM)} m high',
          ),
        );
      } else if (exterior) {
        final load = wallKnm2 * wallHeightM * spanM;
        wallTotal += load;
        links.add(
          ChainLink(
            from: kWalls,
            to: beamId,
            areaM2: 0,
            loadKN: load,
            basis:
                '${_f(wallKnm2)} kN/m2 over ${_f(wallHeightM)} m of wall x '
                '${_f(spanM)} m, on an exterior line',
          ),
        );
      }
    }

    for (var j = 0; j < ys.length; j++) {
      for (var i = 0; i < nx; i++) {
        addLineLoads(
          xBeamId(i, j),
          'X${j + 1}',
          model.xSpans[i],
          exterior: j == 0 || j == ys.length - 1,
        );
      }
    }
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ny; j++) {
        addLineLoads(
          yBeamId(i, j),
          'Y${i + 1}',
          model.ySpans[j],
          exterior: i == 0 || i == xs.length - 1,
        );
      }
    }
    if (beamWeightTotal > 0) {
      elements.add(
        const ChainElement(
          id: kBeamWeight,
          kind: ChainKind.selfWeight,
          label: 'Beam self weight',
        ),
      );
    }
    if (wallTotal > 0) {
      elements.add(
        const ChainElement(
          id: kWalls,
          kind: ChainKind.selfWeight,
          label: 'Walls',
        ),
      );
    }

    // Each beam line is one continuous member over its columns, and its load
    // reaches them as the solver's reactions - not as half to each end. On an
    // interior span the two ends do not carry the same share, and a footing
    // sized on a half that was never there is the kind of number this module
    // exists to catch.
    //
    // The reactions are attributed back to the segments so that every segment
    // still balances: a support's reaction is split between the two segments
    // that meet there in proportion to what each of them carries.
    final lineBalances = <ChainCheck>[];

    void runLine(
      List<String> segmentIds,
      List<String> supportColumns,
      List<double> spanLengths,
    ) {
      final carried = [
        for (final id in segmentIds)
          links.where((l) => l.to == id).fold(0.0, (a, l) => a + l.loadKN),
      ];
      final spans = [
        for (var i = 0; i < segmentIds.length; i++)
          BeamSpan(lengthM: spanLengths[i], wKnm: carried[i] / spanLengths[i]),
      ];
      final reactions = ContinuousBeam(spans).solve().reactions;
      // The line's own balance, which is the one that means something now that
      // the reactions come from the solver: its segments' load against what
      // its supports take.
      lineBalances.add(
        ChainCheck(
          elementId: segmentIds.first,
          inKN: carried.fold(0.0, (a, b) => a + b),
          outKN: reactions.fold(0.0, (a, b) => a + b),
          note:
              'one line: ${segmentIds.length} spans, ${reactions.length} '
              'supports',
        ),
      );

      for (var k = 0; k < reactions.length; k++) {
        final left = k - 1;
        final right = k;
        final hasLeft = left >= 0;
        final hasRight = right < segmentIds.length;
        final leftCarried = hasLeft ? carried[left] : 0.0;
        final rightCarried = hasRight ? carried[right] : 0.0;
        final sum = leftCarried + rightCarried;
        if (sum <= 0) continue;
        for (final side in [left, right]) {
          final isLeft = side == left;
          if (isLeft && !hasLeft) continue;
          if (!isLeft && !hasRight) continue;
          final share = (isLeft ? leftCarried : rightCarried) / sum;
          links.add(
            ChainLink(
              from: segmentIds[side],
              to: supportColumns[k],
              areaM2: 0,
              loadKN: reactions[k] * share,
              basis:
                  'reaction at support ${k + 1} of ${reactions.length}, '
                  '${(share * 100).toStringAsFixed(0)}% of it',
            ),
          );
        }
      }
    }

    for (var j = 0; j < ys.length; j++) {
      runLine(
        [for (var i = 0; i < nx; i++) xBeamId(i, j)],
        [for (var i = 0; i <= nx; i++) columnId(i, j)],
        [for (var i = 0; i < nx; i++) model.xSpans[i]],
      );
    }
    for (var i = 0; i < xs.length; i++) {
      runLine(
        [for (var j = 0; j < ny; j++) yBeamId(i, j)],
        [for (var j = 0; j <= ny; j++) columnId(i, j)],
        [for (var j = 0; j < ny; j++) model.ySpans[j]],
      );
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

    // The columns' own weight: a column is a solid the ground carries, and it
    // is longer when the ground falls away, so its weight follows the length
    // the levels give it.
    final selfWeight = <String, double>{};
    final noLength = <String>[];
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ys.length; j++) {
        final id = columnId(i, j);
        final length = columnLengthsM[id];
        if (length == null || length <= 0) {
          noLength.add(id);
          continue;
        }
        final kn =
            model.columnSideM * model.columnSideM * length * concreteKnm3;
        if (kn <= 0) continue;
        selfWeight[id] = kn;
      }
    }
    if (selfWeight.isNotEmpty) {
      elements.add(
        const ChainElement(
          id: kSelfWeight,
          kind: ChainKind.selfWeight,
          label: 'Column self weight',
        ),
      );
      selfWeight.forEach((column, kn) {
        links.add(
          ChainLink(
            from: kSelfWeight,
            to: column,
            areaM2: 0,
            loadKN: kn,
            basis:
                '${_f(model.columnSideM * 1000)} x '
                '${_f(model.columnSideM * 1000)} mm over '
                '${_f(columnLengthsM[column]!)} m at '
                '${_f(concreteKnm3)} kN/m3',
          ),
        );
      });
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
      final perFloor = links
          .where((l) => l.to == f.columnId && l.from != kSelfWeight)
          .fold(0.0, (a, l) => a + l.loadKN);
      final own = selfWeight[f.columnId] ?? 0.0;
      links.add(
        ChainLink(
          from: f.columnId,
          to: footingId,
          areaM2: f.areaM2,
          loadKN: perFloor * model.floors + own,
          basis:
              '${_f(perFloor)} kN per floor over ${model.floors} floors'
              '${own > 0 ? " + ${_f(own)} kN of column" : ""}',
        ),
      );
    }

    // The piles, when the footings stand on them: the same load, divided by
    // the number of piles under that footing, and each pile's share is what the
    // geotechnical report's capacity is checked against. The load does not
    // change on the way through - a pile does not create load - it only arrives
    // at the soil through a narrower point.
    final pileOf = <String, String>{};
    if (pilesPerFooting > 0) {
      for (final f in placed.values) {
        final footingId = 'F-${f.code}';
        final load = links
            .where((l) => l.to == footingId)
            .fold(0.0, (a, l) => a + l.loadKN);
        final each = load / pilesPerFooting;
        final id = 'P-${f.code}';
        pileOf[footingId] = id;
        elements.add(
          ChainElement(
            id: id,
            kind: ChainKind.pile,
            label:
                '${f.code} on $pilesPerFooting piles, ${_f(each)} kN each'
                '${pileCapacityKN == null ? " (no capacity given)" : ""}',
          ),
        );
        links.add(
          ChainLink(
            from: footingId,
            to: id,
            areaM2: 0,
            loadKN: load,
            basis: '$pilesPerFooting piles, ${_f(each)} kN each',
          ),
        );
      }
    }

    // The soil, under every footing - or under its piles, when it has them.
    if (placed.isNotEmpty) {
      elements.add(
        const ChainElement(id: kSoil, kind: ChainKind.soil, label: 'Soil'),
      );
      for (final f in placed.values) {
        final from = pileOf['F-${f.code}'] ?? 'F-${f.code}';
        final load = links
            .where((l) => l.to == from)
            .fold(0.0, (a, l) => a + l.loadKN);
        links.add(
          ChainLink(
            from: from,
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
      floors: floorsOverride ?? model.floors,
      arealKNm2: w,
      panelAreaM2: panelArea,
      footings: footings,
      openingAreaM2: openingArea,
      selfWeightKN: selfWeight.values.fold(0.0, (a, b) => a + b),
      beamWeightKN: beamWeightTotal,
      wallKN: wallTotal,
      pilesPerFooting: pilesPerFooting,
      pileCapacityKN: pileCapacityKN,
      columnsWithoutLength: noLength,
      loads: loads,
      lineBalances: lineBalances,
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
