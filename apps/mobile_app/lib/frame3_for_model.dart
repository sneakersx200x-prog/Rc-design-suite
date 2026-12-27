import 'dart:math' as math;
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

/// Refused when the model carries no gravity load.
///
/// English here and Arabic in lib/l10n.dart under the same characters, which is
/// the pattern every refusal in this app follows: the engine hands the screen a
/// sentence, and the screen's dictionary turns it into the reader's language.
const String kFrameNoLoadRefusal =
    'The frame has no gravity load: the project holds no design load for its '
    'lines, so there is nothing to analyse. A frame solved without it answers '
    'a question nobody asked.';

/// A building in the space-frame solver's terms, with the map back.
class ModelFrame3 {
  const ModelFrame3({
    required this.frame,
    required this.storeys,
    required this.nodeOf,
    required this.memberOfColumn,
    required this.totalLoadKN,
    required this.columnStiffnessFactor,
    required this.beamStiffnessFactor,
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

  /// The stiffness the frame was solved on, as a fraction of the gross section
  /// per element. A column moment read off this frame is a moment from a frame
  /// of this stiffness, and a reader is owed that fact rather than a tooltip:
  /// it is the difference between a number he can defend and one he cannot.
  final double columnStiffnessFactor;
  final double beamStiffnessFactor;

  /// One line naming the stiffness, for a card or a report to print beside the
  /// moments it produced.
  String get stiffnessLine =>
      'ECP 201 8-7-1: columns ${columnStiffnessFactor.toStringAsFixed(2)} Ig, '
      'beams ${beamStiffnessFactor.toStringAsFixed(2)} Ig, A_eff = A_g';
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
  // No default. E is 4700*sqrt(fcu), so a frame built on the engine's own 30
  // has the wrong stiffness and hands every column a moment for another
  // building - and it looks exactly like a result. The caller passes the
  // project's grade or does not build the frame.
  required double fcuMpa,

  /// ECP 201 cl 8-7-1 stiffness for the columns, as a fraction of the gross
  /// section. The clause's 0.70 unless the project declares its own.
  double columnStiffnessFactor = kColumnStiffnessFactor,

  /// The same for the beams, with the slab contributing: 0.50 in the clause.
  double beamStiffnessFactor = kBeamStiffnessFactor,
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

  /// How much of a span's live load this case carries, 0 to 1. Null is the
  /// all-spans-loaded case. A patterned case puts 1 on the spans it loads and
  /// 0 on the rest, which is the only way an interior joint sees a moment at
  /// all under gravity: with every span loaded the two hogging moments cancel.
  double Function(String lineName, int span)? spanLiveFactor,

  /// The beam's grades. Left null, they are the project's, which is what a
  /// running app wants; a test with no project passes them so the beam can be
  /// designed at all, since a beam without grades has no section and no load.
  double? fcuForBeams,
  double? fyForBeams,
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
        side =
            (model.columnSectionsMm['C${c.id}']?.$1 ??
                model.columnSideM * 1000) /
            1000;
      }
      // The clause's stiffness, not the gross section: a frame solved on the
      // section the drawing shows is the frame of a building that never cracks.
      final inertia = side * side * side * side / 12 * columnStiffnessFactor;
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
    final design = designBeamLineWithLoads(
      model,
      line,
      fcu: fcuForBeams,
      fy: fyForBeams,
    );
    // A line with no design has no load to give the frame. It is skipped rather
    // than given zero: a beam carrying nothing is a beam that is not there, and
    // the column design refuses the whole model on that input anyway.
    if (design == null) continue;
    // His Q, not P: the frame carries weight, and P is a moment envelope.
    //
    // The live part is the shear share split by the live fraction of the
    // design load, his Loads C37; the dead part is the rest. A patterned case
    // scales only the live part, so its dead load is the same on every span -
    // which is what makes the two hogging moments at an interior joint unequal
    // and the column's moment real.
    final lm = model.loads;
    final liveShare = lm.liveKnm2;
    final fullLoad = design.frameLoadKNm;
    final livePart = (liveShare == null || fullLoad <= 0)
        ? 0.0
        : (design.shearLoadKNm *
                  (lm.liveFactor *
                      liveShare /
                      (design.slabLoadKNm <= 0 ? 1 : design.slabLoadKNm)))
              .clamp(0.0, design.shearLoadKNm);
    final deadPart = fullLoad - livePart;
    double wFor(int spanIndex) {
      final f = spanLiveFactor?.call(line.name, spanIndex) ?? 1.0;
      return deadPart + livePart * f;
    }

    final depth = (depthMm[line.name] ?? model.beamDepthM * 1000) / 1000;
    // The clause's 0.50 for a beam with the slab contributing. A tee beam's
    // slab is not free: it is the flange that makes the beam stiffer than its
    // web, and the clause already allows for it in the 0.50.
    final inertia = beamB * depth * depth * depth / 12 * beamStiffnessFactor;
    final alongX = line.axis.toLowerCase().contains('x');
    final fixedIndex = alongX
        ? int.tryParse(line.name.substring(1)) ?? 1
        : int.tryParse(line.name.substring(1)) ?? 1;
    for (var s = 0; s < line.beams.length; s++) {
      final span = line.beams[s].spanM;
      final w = wFor(s);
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

  // A frame with no gravity is not a frame: it is a stiffness skeleton the
  // solver will happily answer, and the answer looks like a result. The load
  // comes from the project, so a caller that has none - no project open, or a
  // model whose lines carry no design load - gets a refusal by name instead of
  // a frame that solves to nothing.
  //
  // This is not a safety net for the screens: every screen that builds this
  // frame has a project. It is here because a test that forgets the project
  // silently checks arithmetic about an unloaded structure, which is exactly
  // how a hand check was read as a solver defect.
  if (totalLoad <= 0) {
    throw StateError(kFrameNoLoadRefusal);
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
    columnStiffnessFactor: columnStiffnessFactor,
    beamStiffnessFactor: beamStiffnessFactor,
  );
}

/// The index in [columns] of the column at (i, j), or null.
int? _columnAt(List<ColumnNode> columns, bool alongX, int fixed, int moving) {
  for (var k = 0; k < columns.length; k++) {
    final c = columns[k];
    if (alongX
        ? (c.j == fixed && c.i == moving)
        : (c.i == fixed && c.j == moving)) {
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
    required this.momentXBottomKNm,
    required this.momentYBottomKNm,
    required this.axialKN,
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

  /// The same two at the column's lower end, |M_z| and |M_y| of the I end.
  ///
  /// The solver always computed them - a member carries a moment at both ends -
  /// and this adapter kept only the upper one. The column design needs the pair:
  /// cl 6-5-1-2 [6-39] sizes the section on 0.4 M1 + 0.6 M2 with M1 the smaller
  /// end moment, and a single number cannot tell which end is which.
  final double momentXBottomKNm;
  final double momentYBottomKNm;

  /// The axial force in the member, kN, as the solver reports it at the lower
  /// end. It travels with the moments because a column is designed on a pair:
  /// an axial from one case and a moment from another is a state the building
  /// never sees.
  final double axialKN;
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
          momentXBottomKNm: m.momentZI.abs(),
          momentYBottomKNm: m.momentYI.abs(),
          axialKN: m.axialI,
          momentYKNm: m.momentYJ.abs(),
        ),
      );
    }
  }
  return out;
}

/// The stiffness a joint holds, in the two planes, from the members that meet
/// there.
///
/// cl 6-5-1-2 [6-35] asks for `alpha = sum(Ec Ic / H0) / sum(Ec Ib / Lb)` - the
/// columns' stiffness over the beams' at one joint - and the frame had the
/// pieces but never put them side by side: each member carries its modulus and
/// its second moment, and its length comes off the nodes.
///
/// The sums are kept apart by plane because a column bends in one plane at a
/// time: the members whose inertia about the local z axis resist a push along
/// X, and the ones about y resist a push along Y. A caller that adds the two
/// planes together is asking a different question, and it is not this one.
///
/// Nothing here divides: the ratio is the column engine's, and a ratio computed
/// in two places is a ratio that disagrees with itself.
class JointStiffness {
  const JointStiffness({
    required this.sumEcIcOverHZ,
    required this.sumEcIbOverLbZ,
    required this.sumEcIcOverHY,
    required this.sumEcIbOverLbY,
  });

  /// Columns, in the plane whose bending is about the local z axis (a push
  /// along X), kN m per m.
  final double sumEcIcOverHZ;

  /// Beams, in the same plane.
  final double sumEcIbOverLbZ;

  /// The same two for a push along Y.
  final double sumEcIcOverHY;
  final double sumEcIbOverLbY;

  bool get isEmpty =>
      sumEcIcOverHZ == 0 &&
      sumEcIbOverLbZ == 0 &&
      sumEcIcOverHY == 0 &&
      sumEcIbOverLbY == 0;
}

/// Every node's joint stiffness, from the members that meet it.
///
/// A vertical member is a column and a horizontal one is a beam, decided by the
/// nodes' own coordinates rather than by a label: a label is a name somebody
/// typed, and the geometry is what the solver solved.
List<JointStiffness> jointStiffness(ModelFrame3 mf) {
  final nodes = mf.frame.nodes;
  final zc = List<double>.filled(nodes.length, 0);
  final zb = List<double>.filled(nodes.length, 0);
  final yc = List<double>.filled(nodes.length, 0);
  final yb = List<double>.filled(nodes.length, 0);
  for (final m in mf.frame.members) {
    final a = nodes[m.i];
    final b = nodes[m.j];
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final dz = b.z - a.z;
    final length = math.sqrt(dx * dx + dy * dy + dz * dz);
    if (length <= 0) continue;
    final vertical = dy.abs() > (dx.abs() + dz.abs());
    for (final n in [m.i, m.j]) {
      if (vertical) {
        zc[n] += m.eModulusKNm2 * m.inertiaZ / length;
        yc[n] += m.eModulusKNm2 * m.inertiaY / length;
      } else {
        zb[n] += m.eModulusKNm2 * m.inertiaZ / length;
        yb[n] += m.eModulusKNm2 * m.inertiaY / length;
      }
    }
  }
  return [
    for (var n = 0; n < nodes.length; n++)
      JointStiffness(
        sumEcIcOverHZ: zc[n],
        sumEcIbOverLbZ: zb[n],
        sumEcIcOverHY: yc[n],
        sumEcIbOverLbY: yb[n],
      ),
  ];
}

/// One column's governing moment at one storey, and the case that produced it.
class ColumnEnvelopeMoment {
  const ColumnEnvelopeMoment({
    required this.columnId,
    required this.storey,
    required this.momentXKNm,
    required this.momentYKNm,
    required this.governingCaseX,
    required this.governingCaseY,
    required this.momentXBottomKNm,
    required this.momentYBottomKNm,
    required this.governingCaseXBottom,
    required this.governingCaseYBottom,
  });

  final String columnId;
  final int storey;

  /// The largest |M| in each plane over every case solved, and the name of the
  /// case it came from, so a card can say "governed by live on span 2" rather
  /// than printing a number nobody can trace.
  final double momentXKNm;
  final double momentYKNm;
  final String governingCaseX;
  final String governingCaseY;

  /// The same two planes at the column's lower end, each with its own case.
  ///
  /// The upper and lower ends can be governed by different cases - a live
  /// pattern that bends a column one way at the top and the other way at the
  /// bottom - so a design that reads M1 and M2 has to know that, and a design
  /// that pairs a top from one case with a bottom from another is designing a
  /// state the building never sees.
  final double momentXBottomKNm;
  final double momentYBottomKNm;
  final String governingCaseXBottom;
  final String governingCaseYBottom;
}

/// One column's moments and axial at one storey, under one case.
class ColumnCaseMoment {
  const ColumnCaseMoment({
    required this.columnId,
    required this.storey,
    required this.caseName,
    required this.momentXTopKNm,
    required this.momentXBottomKNm,
    required this.momentYKTopKNm,
    required this.momentYBottomKNm,
    required this.axialKN,
  });

  final String columnId;
  final int storey;
  final String caseName;

  /// |M| at the member's two ends, in each plane, all from this case.
  final double momentXTopKNm;
  final double momentXBottomKNm;
  final double momentYKTopKNm;
  final double momentYBottomKNm;

  /// The axial in the same member under the same case, kN.
  final double axialKN;
}

/// What the envelope could and could not compute.
class Frame3Envelope {
  const Frame3Envelope({
    required this.moments,
    required this.casesSolved,
    required this.casesMissing,
    this.perCase = const [],
  });

  final List<ColumnEnvelopeMoment> moments;

  /// Every case's own numbers, one row per case per column per storey.
  ///
  /// [moments] is a maximum, and a maximum is not a state: a design that reads
  /// the largest top moment and the largest bottom moment is designing the pair
  /// they make, which the building never produces. cl 6-5-1-2 [6-39] reads
  /// 0.4 M1 + 0.6 M2 off one moment diagram under one case, so the cases are
  /// kept here and the design takes the largest result over them.
  final List<ColumnCaseMoment> perCase;

  /// The case names that were solved, in the order they were solved.
  final List<String> casesSolved;

  /// The cases that were NOT solved, each with the reason. A case in here is
  /// not a zero: a column designed on the cases that happen to be present is a
  /// column designed on an accident, so the design refuses when this is not
  /// empty rather than taking what it has.
  final Map<String, String> casesMissing;

  bool get complete => casesMissing.isEmpty;
}

/// One lateral case: a storey force at every level, in one horizontal axis.
///
/// The wind and seismic engines both produce exactly this shape - a force per
/// storey - and the space frame takes it as a nodal load at each column on the
/// level above. The force is shared equally between the columns of a level,
/// which is the rigid diaphragm a floor slab gives: a building whose plan
/// nobody has entered has no other defensible distribution, and an equal share
/// is stated rather than hidden.
class LateralCase {
  const LateralCase({
    required this.name,
    required this.axis,
    required this.storeyForcesKN,
    this.storeyTorsionKNm = const [],
  }) : assert(axis == 'x' || axis == 'y', "axis is 'x' or 'y'");

  /// The name the envelope prints beside the moment it governs.
  final String name;

  /// 'x' or 'y': which horizontal direction the force pushes in.
  final String axis;

  /// The force at each storey, index 0 being the first storey above the base,
  /// in kN. A storey that carries nothing is 0.0 and stays in the list: the
  /// list is the building's height, not the loads.
  final List<double> storeyForcesKN;

  /// The torsional moment at each storey, in kNm about the vertical, when the
  /// plan is eccentric. Empty is a case that carries none.
  ///
  /// The wind and the seismic modules both compute it - e times the storey
  /// force, or the code's accidental eccentricity - and a frame that takes only
  /// the central force is a frame that misses the push a corner column gets
  /// when the building twists. It is applied as a force pair, not as a nodal
  /// moment: the columns are connected at their tops by a slab that turns as a
  /// rigid body, and the frame has no diaphragm constraint to say so.
  final List<double> storeyTorsionKNm;

  bool get isSeismic => name.toLowerCase().contains('seismic');
}

/// The analysis stiffness of each element, from ECP 201 cl 8-7-1, printed p.134.
///
/// The clause gives the stiffness a frame analysis is run on, not the gross
/// section the drawing shows: 0.70 Ig for columns and uncracked walls, 0.35 Ig
/// for cracked walls, 0.50 Ig for beams with the slab contributing, 0.25 Ig for
/// ribs and flat slabs, and A_eff = A_g with no reduction of the area.
///
/// These are the defaults because the clause is the project's code. A project
/// may declare its own - whether a wall is cracked is a fact about the building
/// and not about the code - and passes them to [frame3ForModel].
///
/// Before this, the frame was built on gross inertia everywhere, and the only
/// reduction in it was one half on a wall's stiffness with no clause behind it.
/// The seismic module meanwhile told the engineer to analyse on the clause's
/// factors, so the app held two stiffnesses for one building.
const double kColumnStiffnessFactor = 0.70;
const double kBeamStiffnessFactor = 0.50;
const double kWallStiffnessFactorUncracked = 0.70;
const double kWallStiffnessFactorCracked = 0.35;

/// The clause's 0.25 for ribs and flat slabs. No member in this frame is a slab
/// - the floors are rigid diaphragms and the slabs are not analysed here - so
/// this constant exists for the one place that quotes the clause's list, the
/// seismic module's P-Delta note, to read the number rather than retype it.
const double kSlabStiffnessFactor = 0.25;

/// The column moments over the cases that break the symmetry.
///
/// Under full gravity every interior joint balances: the two hogging moments
/// either side of it are equal and opposite, so the column carries nothing.
/// What an interior column is designed on is the cases that load one span and
/// not its neighbour - the live load pattern - and, once they are wired, the
/// lateral cases.
///
/// The pattern here is the same shape the plane frame uses: the dead load on
/// every span, the live on one span at a time, plus the all-live case. That is
/// the set that produces the interior moment, and it is a subset of the cases
/// a column must be checked for: wind and seismic are named as missing rather
/// than silently omitted.
Frame3Envelope frame3Envelope(
  BuildingModel model, {
  // Required, not defaulted: a concrete grade is the project's, and a frame
  // solved on the engine's own 30 is a frame of another building whose numbers
  // look exactly like real ones. A caller that has no grade does not have a
  // frame, and it refuses by name before it gets here.
  required double fcuMpa,
  double gRatio = 2.4,
  Map<String, int>? columnSideMmByCode,
  int floorsPerGroup = 3,
  Map<String, String> extraMissingCases = const {},
  double? fcuForBeams,
  double? fyForBeams,

  /// The lateral cases: wind in each direction, and seismic where the project
  /// is seismic. Empty is not "no lateral load" - it is "nobody has applied
  /// them", and the envelope then names them missing rather than designing a
  /// column on gravity alone.
  List<LateralCase> lateralCases = const [],

  /// ECP 201 cl 8-7-1 stiffness for the columns and the beams, as fractions of
  /// the gross section. The clause's values unless the project declares its
  /// own; [ColumnsConfig] carries the same two and passes them here, so the
  /// frame the design reads is solved on the stiffness the design declares.
  double columnStiffnessFactor = kColumnStiffnessFactor,
  double beamStiffnessFactor = kBeamStiffnessFactor,

  /// How much of a wall's uncracked lateral stiffness it keeps when the centre
  /// of rigidity is worked out: ECP 201 cl 8-7-1's 0.70 for an uncracked wall.
  ///
  /// A project whose walls are cracked passes
  /// [kWallStiffnessFactorCracked] - 0.35, the clause's number for a cracked
  /// wall - because whether a wall has cracked is a fact about the building.
  /// Until 26 Dec 2026 this was a named half with no clause behind it; the
  /// clause was read that day and this is its number.
  double wallStiffnessFactor = kWallStiffnessFactorUncracked,
}) {
  final spans = <(String, int)>[
    for (final l in model.beamLines)
      for (var s = 0; s < l.beams.length; s++) (l.name, s),
  ];
  // The frame's nodes, once, so a lateral case can be put on the level it
  // belongs to. The node numbering comes off the model and the sections, both
  // of which every case here shares, so the same index is the same column and
  // the same storey in every solve below.
  final probe = frame3ForModel(
    model,
    fcuMpa: fcuMpa,
    gRatio: gRatio,
    columnSideMmByCode: columnSideMmByCode,
    floorsPerGroup: floorsPerGroup,
    fcuForBeams: fcuForBeams,
    fyForBeams: fyForBeams,
    columnStiffnessFactor: columnStiffnessFactor,
    beamStiffnessFactor: beamStiffnessFactor,
  );

  for (final c in lateralCases) {
    if (c.storeyTorsionKNm.length > model.floors) {
      throw ArgumentError.value(
        c.name,
        'lateralCases',
        'a case carries torsion at ${c.storeyTorsionKNm.length} storeys and the '
            'building has ${model.floors}',
      );
    }
    if (c.storeyForcesKN.length > model.floors) {
      throw ArgumentError.value(
        c.name,
        'lateralCases',
        'a case carries ${c.storeyForcesKN.length} storeys and the building has '
            '${model.floors}: a force above the roof is not this building',
      );
    }
  }

  // One storey's force, on the columns of the level above it. Equal shares:
  // the floor slab is the diaphragm, and a plan nobody has entered has no
  // better distribution to claim.
  List<Frame3Load> loadsForLateral(LateralCase c) {
    final out = <Frame3Load>[];
    for (var s = 0; s < c.storeyForcesKN.length; s++) {
      final level = s + 1;
      if (level >= probe.nodeOf.length) break;
      final nodes = probe.nodeOf[level];
      if (nodes.isEmpty) continue;
      final share = c.storeyForcesKN[s] / nodes.length;
      // The torsion turns the floor about its own centre of stiffness, which
      // for a plan of equal columns is the centroid of the columns. The force
      // on each column is the rotation's share: M times its lever arm over the
      // sum of the squares of the arms, which is what makes the pair's moment
      // come back to M and its net force come back to zero.
      // Null, not zero: a storey the case does not list is a storey nobody
      // gave a torque, and a torque of zero is a stated symmetric floor.
      final torsion = s < c.storeyTorsionKNm.length
          ? c.storeyTorsionKNm[s]
          : null;
      final arms = <double>[];
      if (torsion != null && torsion != 0) {
        // The lever of a rotation about the vertical: a turn displaces a point
        // along Z in proportion to how far it is along X, and along X in
        // proportion to how far it is along Z. The arm is therefore the
        // coordinate along the wind, not across it - the other one gives a pair
        // of forces that lean on each other instead of turning the floor.
        //
        // It is measured from the centre of rigidity, not from the geometric
        // centre: a floor turns about the point its stiff elements hold, and a
        // plan with unequal columns has that point away from the middle. Using
        // the middle understates the torsion on the stiff side and overstates
        // it on the flexible one.
        final columns = model.columns;
        final heights = model.storeyHeights;
        final h = heights != null && heights.length >= level
            ? heights[level - 1]
            : model.storeyHeightM;
        // Every element that resists a push in this direction, with the point
        // it holds: the columns, then the walls that run along the push.
        final holds = <(double position, double stiffness)>[];
        for (final col in columns) {
          final sideMm =
              columnSideMmByCode?[columnSectionKey(
                col.id,
                s,
                floorsPerGroup,
              )] ??
              model.columnSideM * 1000;
          final sideM = sideMm / 1000;
          // A column's lateral stiffness in one direction, fixed at both ends:
          // 12 E I / h^3. The modulus cancels in the centre of rigidity, so
          // only I/h^3 is needed.
          holds.add((
            c.axis == 'x' ? col.xM : col.yM,
            (sideM * sideM * sideM * sideM) / (12.0 * h * h * h),
          ));
        }
        for (final wall in model.walls ?? const <WallNode>[]) {
          final alongX = (wall.x1 - wall.x0).abs() >= (wall.y1 - wall.y0).abs();
          // A wall resists only the push in its own plane: one running along X
          // does nothing for a wind along Y, and counting it would put a stiff
          // element where the building has none.
          if (alongX != (c.axis == 'x')) continue;
          final length = alongX
              ? (wall.x1 - wall.x0).abs()
              : (wall.y1 - wall.y0).abs();
          if (length <= 0 || wall.thicknessM <= 0) continue;
          final wallH = wall.heightM > 0 ? wall.heightM : h;
          // In-plane bending of a wall: I = t L^3 / 12, and 12 E I / h^3 - on
          // the cracked section, because a wall that has cracked is not the
          // uncracked rectangle the drawing shows, and a torsion computed on
          // the uncracked one is slightly on the wrong side: it hands the stiff
          // side more of the push than it will take.
          holds.add((
            alongX ? (wall.y0 + wall.y1) / 2 : (wall.x0 + wall.x1) / 2,
            wallStiffnessFactor *
                wall.thicknessM *
                length *
                length *
                length /
                (wallH * wallH * wallH),
          ));
        }
        final total = holds.fold(0.0, (a, e) => a + e.$2);
        if (total <= 0) {
          // Nothing resists this direction: there is no point the floor turns
          // about, and a centre of zero would put the torsion somewhere real.
          throw StateError(
            '${c.name}: no element resists a push along ${c.axis} at storey '
            '$level, so the floor has no centre of rigidity',
          );
        }
        var centre = 0.0;
        for (final e in holds) {
          centre += e.$2 * e.$1;
        }
        centre = centre / total;
        for (final col in columns) {
          arms.add((c.axis == 'x' ? col.xM : col.yM) - centre);
        }
      }
      final sumSq = arms.fold(0.0, (a, r) => a + r * r);
      for (var k = 0; k < nodes.length; k++) {
        final n = nodes[k];
        var fx = c.axis == 'x' ? share : 0.0;
        var fz = c.axis == 'y' ? share : 0.0;
        if (torsion != null && torsion != 0 && sumSq > 0 && k < arms.length) {
          // A push along x turned about the vertical gives a force along z, and
          // the other way round. The sign is the arm's own.
          final f = torsion * arms[k] / sumSq;
          if (c.axis == 'x') {
            fz += f;
          } else {
            fx += f;
          }
        }
        out.add(Frame3Load(n, fx: fx, fz: fz));
      }
    }
    return out;
  }

  final cases =
      <
        ({
          String name,
          double Function(String, int) live,
          List<Frame3Load> loads,
        })
      >[
        (
          name: 'gravity, all spans loaded',
          live: (_, _) => 1.0,
          loads: const [],
        ),
        for (final (lineName, spanIndex) in spans)
          (
            name: 'live on $lineName span ${spanIndex + 1}',
            live: (String l, int s) =>
                (l == lineName && s == spanIndex) ? 1.0 : 0.0,
            loads: const <Frame3Load>[],
          ),
        // Gravity in full under each lateral case: a lateral case is a combination,
        // not a load by itself, and a column sized on the wind alone would be sized
        // on a building with no floors.
        for (final c in lateralCases)
          (
            name: c.name,
            live: (String _, int _) => 1.0,
            loads: loadsForLateral(c),
          ),
      ];

  final best = <String, ColumnEnvelopeMoment>{};
  final perCase = <ColumnCaseMoment>[];
  final solved = <String>[];
  for (final entry in cases) {
    final mf = frame3ForModel(
      model,
      fcuMpa: fcuMpa,
      gRatio: gRatio,
      columnSideMmByCode: columnSideMmByCode,
      floorsPerGroup: floorsPerGroup,
      spanLiveFactor: entry.live,
      loads: entry.loads,
      fcuForBeams: fcuForBeams,
      fyForBeams: fyForBeams,
    );
    final r = mf.frame.solve();
    solved.add(entry.name);
    for (final m in spaceColumnMoments(mf, r, model)) {
      perCase.add(
        ColumnCaseMoment(
          columnId: m.columnId,
          storey: m.storey,
          caseName: entry.name,
          momentXTopKNm: m.momentXKNm,
          momentXBottomKNm: m.momentXBottomKNm,
          momentYKTopKNm: m.momentYKNm,
          momentYBottomKNm: m.momentYBottomKNm,
          axialKN: m.axialKN,
        ),
      );
      final key = '${m.columnId}|${m.storey}';
      final prev = best[key];
      final xWins = prev == null || m.momentXKNm > prev.momentXKNm;
      final yWins = prev == null || m.momentYKNm > prev.momentYKNm;
      final xbWins = prev == null || m.momentXBottomKNm > prev.momentXBottomKNm;
      final ybWins = prev == null || m.momentYBottomKNm > prev.momentYBottomKNm;
      best[key] = ColumnEnvelopeMoment(
        columnId: m.columnId,
        storey: m.storey,
        momentXKNm: xWins ? m.momentXKNm : prev.momentXKNm,
        momentYKNm: yWins ? m.momentYKNm : prev.momentYKNm,
        governingCaseX: xWins ? entry.name : prev.governingCaseX,
        governingCaseY: yWins ? entry.name : prev.governingCaseY,
        momentXBottomKNm:
            xbWins ? m.momentXBottomKNm : prev.momentXBottomKNm,
        momentYBottomKNm:
            ybWins ? m.momentYBottomKNm : prev.momentYBottomKNm,
        governingCaseXBottom:
            xbWins ? entry.name : prev.governingCaseXBottom,
        governingCaseYBottom:
            ybWins ? entry.name : prev.governingCaseYBottom,
      );
    }
  }

  final moments = best.values.toList()
    ..sort(
      (a, b) => a.columnId == b.columnId
          ? a.storey.compareTo(b.storey)
          : a.columnId.compareTo(b.columnId),
    );

  return Frame3Envelope(
    perCase: perCase,
    moments: moments,
    casesSolved: solved,
    casesMissing: {
      // A lateral family that nobody supplied is named here, so the design
      // cannot take the gravity envelope and call it complete. A family that is
      // supplied is not named: the envelope over its cases is the answer, and
      // the case that governed is printed beside the moment.
      if (!lateralCases.any((c) => c.axis == 'x'))
        'wind, along X':
            'no lateral case pushes along X: the wind case for '
            'this direction has not been applied to the space frame',
      if (!lateralCases.any((c) => c.axis == 'y'))
        'wind, along Y':
            'no lateral case pushes along Y: the wind case for '
            'this direction has not been applied to the space frame',
      if (!lateralCases.any((c) => c.isSeismic))
        'seismic':
            'no seismic case has been applied to the space frame: a '
            'project that is seismic needs one, and a project that is not says '
            'so instead of leaving this empty',
      ...extraMissingCases,
    },
  );
}
