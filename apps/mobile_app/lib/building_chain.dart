// The building's chain: one floor's chain per storey, and what each column
// carries down.
//
// The chain in load_chain.dart solves one floor's frame and multiplies it by
// the number of floors. That is right only while every floor is the same floor:
// the same slab, the same holes in it, the same wall on the same line. The
// moment a hole is drawn on the second storey and not on the first, the
// multiplication is a lie, and it is a lie in the direction that matters - the
// ground floor is designed for a slab it does not have.
//
// So this builds the chain once per storey, from that storey's own slab and its
// own holes, and stacks them: a column's base load is every floor's share that
// stands on it, plus the column itself once. The per-floor figures come from
// each storey's own chain, so a hole on the fourth floor takes its area out of
// the fourth floor and nowhere else.
//
// Pure Dart: no Flutter, no file.

import 'building_model.dart';
import 'load_chain.dart';
import 'load_model.dart';

/// The per-floor figures of one storey, read off that storey's own chain.
class StoreyLoads {
  const StoreyLoads({
    required this.level,
    required this.chain,
    required this.slabKN,
    required this.beamsKN,
    required this.wallsKN,
    required this.panelAreaM2,
    required this.openingAreaM2,
  });

  final int level;
  final LoadChain chain;

  /// What the storey's own slab, beams and walls weigh and carry, in kN. Null
  /// where the chain could not compute the figure: a project with no design
  /// load has no slab load, and a zero there would read as a slab that carries
  /// nothing.
  final double? slabKN;
  final double? beamsKN;
  final double? wallsKN;

  /// The storey's slab area after its own holes, and the area they took out.
  final double panelAreaM2;
  final double openingAreaM2;

  double? get totalKN {
    final s = slabKN;
    if (s == null) return null;
    return s + (beamsKN ?? 0) + (wallsKN ?? 0);
  }
}

class BuildingChain {
  BuildingChain._({
    required this.storeys,
    required this.floors,
    required this.selfWeightKN,
    required this.footings,
    required this.chainComputed,
  });

  /// Builds one chain per storey, from that storey's own slab and its own
  /// holes, and the walls the caller gives per storey.
  ///
  /// [openings] carries each hole's own level, so a hole is applied to the
  /// storey it was drawn on. [wallPerStorey] is the wall weight over one floor,
  /// by level: a building whose second storey has no wall does not weigh the
  /// ground floor's wall twice.
  static BuildingChain build(
    BuildingModel model, {
    List<ChainFooting> footings = const [],
    List<SlabOpening> openings = const [],
    Map<String, double> columnLengthsM = const {},
    double concreteKnm3 = 25,
    double wallKnm2 = 0,
    Map<int, double> wallHeightPerStorey = const {},
    int pilesPerFooting = 0,
    double? pileCapacityKN,
    LoadModel? loads,
  }) {
    final storeys = <StoreyLoads>[];
    var selfWeight = 0.0;
    for (var level = 0; level < model.floors; level++) {
      final chain = LoadChain.build(
        model,
        footings: footings,
        openings: openings,
        level: level,
        floorsOverride: 1,
        columnLengthsM: columnLengthsM,
        concreteKnm3: concreteKnm3,
        // The wall stands on the storeys it was drawn on, at that storey's
        // height. A storey with no wall gets none, and the chain says so by
        // counting nothing rather than by carrying the floor below's wall.
        wallKnm2: wallKnm2,
        wallHeightM: wallHeightPerStorey[level] ?? 0,
        pilesPerFooting: pilesPerFooting,
        pileCapacityKN: pileCapacityKN,
        loads: loads,
      );
      final stages = chain.stages;
      ChainStage? stage(String name) {
        for (final s in stages) {
          if (s.name == name) return s;
        }
        return null;
      }

      storeys.add(
        StoreyLoads(
          level: level,
          chain: chain,
          slabKN: stage('Slab')?.totalKN,
          beamsKN: stage('Beams')?.totalKN,
          wallsKN: stage('Walls')?.totalKN,
          panelAreaM2: chain.panelAreaM2,
          openingAreaM2: chain.openingAreaM2,
        ),
      );
      // The columns' own weight is one solid per column, counted once for the
      // building: every storey's chain reports its own, and adding them all
      // would weigh each column once per storey.
      if (level == 0) selfWeight = chain.selfWeightKN;
    }
    return BuildingChain._(
      storeys: storeys,
      floors: model.floors,
      selfWeightKN: selfWeight,
      footings: footings,
      chainComputed: loads != null && storeys.isNotEmpty,
    );
  }

  final List<StoreyLoads> storeys;
  final int floors;

  /// Whether this chain was built from the project's own load model.
  ///
  /// The flag is set here, by the code that does the computing, and read by
  /// whoever needs to know whether a footing has a real load behind it. It is
  /// not inferred from a number: the starter rows carry example loads on
  /// purpose, so "does any row have a Pu" answered yes before the chain had
  /// ever run - a ready flag that was ready for the wrong reason.
  final bool chainComputed;
  final double selfWeightKN;
  final List<ChainFooting> footings;

  /// The slab load over the whole building: every storey's own slab, with its
  /// own holes taken out. Null when any storey's figure is missing, because a
  /// total short by one storey is a total nobody can check.
  double? get slabKN {
    var total = 0.0;
    for (final s in storeys) {
      final v = s.slabKN;
      if (v == null) return null;
      total += v;
    }
    return total;
  }

  double? get beamsKN {
    var total = 0.0;
    for (final s in storeys) {
      total += s.beamsKN ?? 0;
    }
    return total;
  }

  double? get wallsKN {
    var total = 0.0;
    for (final s in storeys) {
      total += s.wallsKN ?? 0;
    }
    return total;
  }

  /// The slab area of the whole building after every storey's own holes, and
  /// the area they took out.
  double get panelAreaM2 => storeys.fold(0.0, (a, s) => a + s.panelAreaM2);

  double get openingAreaM2 => storeys.fold(0.0, (a, s) => a + s.openingAreaM2);

  /// What one column carries at its base: every storey's share that stands on
  /// it, plus the column itself once. A column on the ground floor carries the
  /// building; the same column on the top floor carries its roof.
  double baseLoadOf(String columnId) {
    var total = 0.0;
    for (final s in storeys) {
      final chain = s.chain;
      final own = chain.selfWeightOf(columnId);
      total += chain.loadInto(columnId) - own;
    }
    return total + selfWeightOf(columnId);
  }

  /// The column's own weight, from the storey chain that computed it.
  double selfWeightOf(String columnId) {
    for (final s in storeys) {
      final own = s.chain.selfWeightOf(columnId);
      if (own != 0) return own;
    }
    return 0;
  }

  /// What reaches the soil over the whole building: the ground floor's chain
  /// takes every storey's load, so the soil's figure is read there, not summed
  /// over the storeys - summing would count the footings once per storey.
  double get soilKN => storeys.fold(0.0, (a, s) => a + s.chain.soilTotalKN);

  /// The building's one number: what the storeys put in, less what the soil
  /// takes. Null while a storey's slab load is missing.
  double? get differenceKN {
    final slab = slabKN;
    if (slab == null) return null;
    return slab + (beamsKN ?? 0) + (wallsKN ?? 0) + selfWeightKN - soilKN;
  }
}
