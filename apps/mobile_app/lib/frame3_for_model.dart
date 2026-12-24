import 'beam_loads.dart';
import 'building_model.dart';
import 'column_sections.dart';
import 'frame3d.dart';

// The whole building as one 3D frame.
//
// frame3d.dart solves a space frame and has done since the frame work landed:
// six degrees a node, member span loads with fixed-end forces, a rigid floor
// per level. Nothing built one from a BuildingModel, so a solver that was
// finished and tested changed nothing in the app. This is the missing half -
// the model, its sections and its loads, in the form that solver takes.
//
// What it does NOT yet do, said here rather than discovered later: it carries
// gravity only, because the model has no lateral load to give it yet. The
// diaphragms are built, so a lateral load applied at a floor will reach every
// column on it the moment there is one.

/// A building in the space-frame solver's terms, with the map back.
class ModelFrame3 {
  const ModelFrame3({
    required this.frame,
    required this.storeys,
    required this.nodeOf,
    required this.memberOfColumn,
    required this.totalLoadKN,
  });

  final Frame3 frame;

  /// The number of storeys the frame was built with.
  final int storeys;

  /// The node index for a column at a level: `nodeOf[level][k]`, where `k` is
  /// the column's position in `model.columns`. Level 0 is the base.
  final List<List<int>> nodeOf;

  /// The member index of a column: `memberOfColumn[level][k]`, the same `k` as
  /// [nodeOf]. Level 0 is the storey between the base and the first floor.
  final List<List<int>> memberOfColumn;

  /// The gravity load the frame was given: every beam's design load over its
  /// own length, at every storey. The reactions have to add up to it.
  final double totalLoadKN;
}

/// Build the space frame for a building.
///
/// Nodes sit at every grid intersection at every level, one per column per
/// level. Columns are vertical members between consecutive levels; beams run
/// between neighbouring intersections along each line, carrying that line's own
/// design load - the same number the beam is designed for and the column is
/// sized on, so the frame stands for the building rather than for a share of
/// it. The base is held against translation at every column and left free to
/// rotate, which is what a pad footing on soil is.
ModelFrame3 frame3ForModel(
  BuildingModel model, {
  double fcuMpa = 30,
  double gRatio = 2.4,
  List<Frame3Load> loads = const [],
  /// The column sections the design is converging on, keyed the way the plane
  /// frame keys them: `C3-G2`, column C3 in storey band 2, cut by
  /// [floorsPerGroup]. Passed in, they are the sections this frame is solved
  /// with, and a band that is missing is refused by name: a frame solved on the
  /// model's default section while the design converges on another one is a
  /// frame that is not the frame it is designing.
  Map<String, int>? columnSideMmByCode,
  int floorsPerGroup = 3,
}) {
  final columns = model.columns;
  final levels = model.floors + 1;
  final heights = model.storeyHeights;
  final eModulus = 4700 * _sqrt(fcuMpa) * 1000; // MPa -> kN/m2
  final gModulus = eModulus / gRatio;

  // Level heights, base at 0.
  final levelY = List<double>.filled(levels, 0);
  for (var l = 1; l < levels; l++) {
    final h = heights != null && heights.length >= l
        ? heights[l - 1]
        : model.storeyHeightM;
    levelY[l] = levelY[l - 1] + h;
  }

  final nodes = <Frame3Node>[];
  final nodeOf = <List<int>>[];
  for (var l = 0; l < levels; l++) {
    final row = <int>[];
    for (final c in columns) {
      row.add(nodes.length);
      nodes.add(
        Frame3Node(
          x: c.xM,
          y: levelY[l],
          z: c.yM,
          // The base does not translate. Rotations stay free: a pad footing
          // resists moment by bearing pressure, not by a fixed end.
          fixX: l == 0,
          fixY: l == 0,
          fixZ: l == 0,
        ),
      );
    }
    nodeOf.add(row);
  }

  final members = <Frame3Member>[];
  final memberOfColumn = <List<int>>[];
  final lines = model.beamLines;
  final depthMm = model.beamDepthPerLine;
  final beamB = model.beamWidthM;

  // Columns: one member per column per storey.
  for (var l = 0; l + 1 < levels; l++) {
    final row = <int>[];
    for (var k = 0; k < columns.length; k++) {
      final c = columns[k];
      final double side;
      if (columnSideMmByCode != null) {
        // The design's own sections, per storey band. The key comes from
        // column_sections.dart, the same function the plane frame reads, so the
        // two frames cannot look up different sections for one column.
        final key = columnSectionKey(c.id, l, floorsPerGroup);
        final mm = columnSideMmByCode[key];
        if (mm == null || mm <= 0) {
          throw StateError(
            'column ${c.id}, storey ${l + 1} (band key "$key"): the section '
            'map has no size for it. A frame solved on the default section '
            'while the design converges on another is a frame that is not the '
            'building being designed, so it is refused rather than guessed.',
          );
        }
        side = mm / 1000.0;
      } else {
        side = (model.columnSectionsMm['C${c.id}']?.$1 ??
                model.columnSideM * 1000) /
            1000;
      }
      final inertia = side * side * side * side / 12;
      row.add(members.length);
      members.add(
        Frame3Member(
          i: nodeOf[l][k],
          j: nodeOf[l + 1][k],
          eModulusKNm2: eModulus,
          gModulusKNm2: gModulus,
          areaM2: side * side,
          inertiaY: inertia,
          inertiaZ: inertia,
          torsionJ: 0.141 * side * side * side * side,
        ),
      );
    }
    memberOfColumn.add(row);
  }

  // Beams: along each line, between neighbouring intersections, at every level
  // above the base.
  var totalLoad = 0.0;
  for (final line in lines) {
    final design = designBeamLineWithLoads(model, line);
    // A line with no design has no load to give the frame. It is skipped rather
    // than given zero: a beam carrying nothing is a beam that is not there, and
    // the column design refuses the whole model on that input anyway.
    if (design == null) continue;
    // His Q, not P: the frame carries weight, and P is a moment envelope.
    final w = design.frameLoadKNm;
    final depth = (depthMm[line.name] ?? model.beamDepthM * 1000) / 1000;
    final inertia = beamB * depth * depth * depth / 12;
    final alongX = line.axis.toLowerCase().contains('x');
    final fixedIndex = alongX
        ? int.tryParse(line.name.substring(1)) ?? 1
        : int.tryParse(line.name.substring(1)) ?? 1;
    for (var s = 0; s < line.beams.length; s++) {
      final span = line.beams[s].spanM;
      totalLoad += w * span * (levels - 1);
      // The two columns this span joins.
      final a = _columnAt(columns, alongX, fixedIndex - 1, s);
      final b = _columnAt(columns, alongX, fixedIndex - 1, s + 1);
      if (a == null || b == null) continue;
      for (var l = 1; l < levels; l++) {
        members.add(
          Frame3Member(
            i: nodeOf[l][a],
            j: nodeOf[l][b],
            eModulusKNm2: eModulus,
            gModulusKNm2: gModulus,
            areaM2: beamB * depth,
            // Gravity only: the section that resists vertical bending is
            // b d^3 / 12, and both local axes take it so a beam is equally
            // stiff whichever way the solver's local axes fall.
            inertiaY: inertia,
            inertiaZ: inertia,
            torsionJ: 0.141 * beamB * depth * depth * depth,
            wDownKNm: w,
          ),
        );
      }
    }
  }

  // One rigid floor per level above the base.
  final diaphragms = <Frame3Diaphragm>[
    for (var l = 1; l < levels; l++) Frame3Diaphragm(nodes: nodeOf[l]),
  ];

  return ModelFrame3(
    frame: Frame3(
      nodes: nodes,
      members: members,
      loads: loads,
      diaphragms: diaphragms,
    ),
    storeys: levels - 1,
    nodeOf: nodeOf,
    memberOfColumn: memberOfColumn,
    totalLoadKN: totalLoad,
  );
}

/// The index in [columns] of the column at (i, j), or null.
int? _columnAt(
  List<ColumnNode> columns,
  bool alongX,
  int fixed,
  int moving,
) {
  for (var k = 0; k < columns.length; k++) {
    final c = columns[k];
    if (alongX ? (c.j == fixed && c.i == moving) : (c.i == fixed && c.j == moving)) {
      return k;
    }
  }
  return null;
}

double _sqrt(double v) {
  if (v <= 0) return 0;
  var x = v;
  for (var i = 0; i < 40; i++) {
    x = 0.5 * (x + v / x);
  }
  return x;
}

/// One column's joint moments at one storey, from the space frame.
class SpaceColumnMoment {
  const SpaceColumnMoment({
    required this.columnId,
    required this.storey,
    required this.momentXKNm,
    required this.momentYKNm,
  });

  final String columnId;

  /// 1 for the first storey above the base, in the same order as
  /// [ModelFrame3.memberOfColumn].
  final int storey;

  /// The moment in the X plane at the top of this column, |M_z| of its upper
  /// end: the same quantity the plane frame reports for an X line, so the two
  /// can be put side by side.
  final double momentXKNm;

  /// The moment in the Y plane at the top of this column, |M_y|.
  final double momentYKNm;
}

/// Every column's joint moment per storey, from the one space-frame solve.
///
/// This exists because the column design needs it and it did not: the screen
/// built the 3D moments per line, for display, and the design read the plane
/// frame per line. Two readers of one structure have to read one solve.
///
/// [result] must be the solve of [mf].frame: passing another frame's result
/// would index members that are not these members, so the length is checked
/// rather than trusted.
List<SpaceColumnMoment> spaceColumnMoments(
  ModelFrame3 mf,
  Frame3Result result,
  BuildingModel model,
) {
  if (result.memberForces.length != mf.frame.members.length) {
    throw ArgumentError(
      'spaceColumnMoments: the result has ${result.memberForces.length} '
      'members and the frame has ${mf.frame.members.length}; the moments '
      'would be read off the wrong members.',
    );
  }
  final out = <SpaceColumnMoment>[];
  for (var k = 0; k < model.columns.length; k++) {
    for (var level = 0; level < mf.memberOfColumn.length; level++) {
      final m = result.memberForces[mf.memberOfColumn[level][k]];
      out.add(
        SpaceColumnMoment(
          columnId: model.columns[k].id,
          storey: level + 1,
          momentXKNm: m.momentZJ.abs(),
          momentYKNm: m.momentYJ.abs(),
        ),
      );
    }
  }
  return out;
}
