import 'beam_loads.dart';
import 'building_model.dart';
import 'frame_loads.dart';
import 'frame_solver.dart';

// One beam line and the columns under it, as a plane frame.
//
// This is the smallest frame that answers the question the app could not: what
// moment does a column actually receive at a joint. The line's own spans are the
// beams, a column stands at every support, the columns are fixed at the base
// and continuous with the beam at the top, and the beam carries the load the
// beam engine already computes for it.
//
// What it is not: a building frame. There is no bracing between the parallel
// lines and no slab diaphragm, so the moments here are the ones one line shares
// with its own columns, not a three-dimensional distribution. The card says
// which one it is showing.

class LineFrameResult {
  const LineFrameResult({
    required this.columnTopMomentsKNm,
    required this.columnBaseMomentsKNm,
    required this.columnAxialKN,
    required this.beamEndMomentsKNm,
    required this.totalLoadKN,
    required this.totalReactionKN,
    required this.storeys,
    required this.momentByStoreyKNm,
    required this.axialByStoreyKN,
    required this.beamEndMomentsByStoreyKNm,
  });

  /// The number of storeys the frame was solved with.
  final int storeys;

  /// The column moment at a joint, per storey: [storey][support], storey 0 the
  /// bottom one. A column at the base does not carry the same moment as the
  /// same column four floors up, and the card has to say which one it shows.
  final List<List<double>> momentByStoreyKNm;
  final List<List<double>> axialByStoreyKN;
  final List<List<double>> beamEndMomentsByStoreyKNm;

  /// The moment each column takes at the joint, in kN.m, one per support.
  final List<double> columnTopMomentsKNm;
  final List<double> columnBaseMomentsKNm;

  /// The axial each column carries, in kN, positive in compression.
  final List<double> columnAxialKN;
  final List<double> beamEndMomentsKNm;

  /// Equilibrium: the load put on the frame against the reactions it gives.
  final double totalLoadKN;
  final double totalReactionKN;
}

LineFrameResult solveLineFrame(BuildingModel model, BeamLine line) {
  final spans = [for (final b in line.beams) b.spanM];
  final supports = spans.length + 1;
  final storeys = model.floors.clamp(1, 20);
  final height = model.storeyHeightM;

  // The loads on the frame are the ones the frame-load screen computes: each
  // span's own w from the yield-line share, dead and live combined with the
  // factors. The solver is fed by that calculation, not by a second one.
  final frameLoads = computeFrameLoads(model, FrameLoadInputs.fromLoads(model.loads));
  final prefix = line.name;
  final w = <double>[
    for (var i = 0; i < spans.length; i++)
      frameLoads.lines
              .firstWhere((l) => l.name == '$prefix-${i + 1}',
                  orElse: () => frameLoads.lines.first)
              .factoredKnm(frameLoads.inputs),
  ];

  final columnWidth = model.columnSideM;
  final area = columnWidth * columnWidth;
  final inertia = columnWidth * columnWidth * columnWidth * columnWidth / 12;
  const eModulus = 30000.0; // kN/m2, ECP's secant modulus for fcu 25 to 30
  final beamWidth = model.beamWidthM;
  final design = designDepthOf(model, line);
  final beamDepth = design;
  final beamInertia = beamWidth * beamDepth * beamDepth * beamDepth / 12;

  int node(int support, int level) => support * (storeys + 1) + level;

  final nodes = <FrameNode>[];
  for (var i = 0; i < supports; i++) {
    for (var l = 0; l <= storeys; l++) {
      nodes.add(FrameNode(
        x: () {
          var x = 0.0;
          for (var k = 0; k < i; k++) {
            x += spans[k];
          }
          return x;
        }(),
        y: l * height,
        fixX: l == 0,
        fixY: l == 0,
        fixR: l == 0,
      ));
    }
  }

  final members = <FrameMember>[];
  // Columns first, storey by storey, so their indices are known.
  for (var l = 0; l < storeys; l++) {
    for (var i = 0; i < supports; i++) {
      members.add(FrameMember(
        i: node(i, l),
        j: node(i, l + 1),
        eModulusKNm2: eModulus,
        areaM2: area,
        inertiaM4: inertia,
      ));
    }
  }
  final firstBeam = members.length;
  for (var l = 1; l <= storeys; l++) {
    for (var i = 0; i < spans.length; i++) {
      members.add(FrameMember(
        i: node(i, l),
        j: node(i + 1, l),
        eModulusKNm2: eModulus,
        areaM2: beamWidth * beamDepth,
        inertiaM4: beamInertia,
        wKNm: w[i],
      ));
    }
  }

  final result = Frame(nodes: nodes, members: members).solve();

  final momentByStorey = <List<double>>[];
  final baseByStorey = <List<double>>[];
  final axialByStorey = <List<double>>[];
  for (var l = 0; l < storeys; l++) {
    final top = <double>[], base = <double>[], axial = <double>[];
    for (var i = 0; i < supports; i++) {
      final f = result.memberEndForces[l * supports + i];
      base.add(f[2]);
      top.add(f[5]);
      axial.add(-f[1]);
    }
    momentByStorey.add(top);
    baseByStorey.add(base);
    axialByStorey.add(axial);
  }
  final beamByStorey = <List<double>>[];
  for (var l = 0; l < storeys; l++) {
    beamByStorey.add([
      for (var i = 0; i < spans.length; i++)
        result.memberEndForces[firstBeam + l * spans.length + i][2],
    ]);
  }

  var totalLoad = 0.0;
  for (var i = 0; i < spans.length; i++) {
    totalLoad += w[i] * spans[i] * storeys;
  }
  final totalReaction = result.reactions.values.fold(0.0, (a, r) => a + r[1]);

  return LineFrameResult(
    columnTopMomentsKNm: momentByStorey.first,
    columnBaseMomentsKNm: baseByStorey.first,
    columnAxialKN: axialByStorey.first,
    beamEndMomentsKNm: beamByStorey.first,
    totalLoadKN: totalLoad,
    totalReactionKN: totalReaction,
    storeys: storeys,
    momentByStoreyKNm: momentByStorey,
    axialByStoreyKN: axialByStorey,
    beamEndMomentsByStoreyKNm: beamByStorey,
  );
}

/// The beam depth the line designs to, in metres, so the frame's stiffness is
/// the stiffness of the section the app actually chose.
double designDepthOf(BuildingModel model, BeamLine line) {
  final d = designBeamLineWithLoads(model, line);
  return d.design.depthMm > 0 ? d.design.depthMm / 1000 : 0.6;
}
