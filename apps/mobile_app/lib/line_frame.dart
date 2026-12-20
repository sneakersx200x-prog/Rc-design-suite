import 'building_model.dart';
import 'beam_loads.dart';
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
  });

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
  final loads = computeBeamLineLoads(model, line, model.designLoadKnm2);
  final design = designBeamLineWithLoads(model, line);
  final wall = design.wallKNm;
  final self = design.selfWeightKNm;
  final w = [
    for (var i = 0; i < spans.length; i++)
      loads.momentKNm[i] + model.deadFactor * (wall + self),
  ];

  final height = model.storeyHeightM;
  final columnWidth = model.columnSideM;
  // A 500 square column: A and I from the section the model draws.
  final area = columnWidth * columnWidth;
  final inertia = columnWidth * columnWidth * columnWidth * columnWidth / 12;
  const eModulus = 30000.0; // kN/m2, ECP's secant modulus for fcu 25 to 30
  final beamWidth = model.beamWidthM;
  final beamDepth = design.design.depthMm > 0 ? design.design.depthMm / 1000 : 0.6;
  final beamInertia = beamWidth * beamDepth * beamDepth * beamDepth / 12;

  // Nodes: a column base and a column top at every support.
  final nodes = <FrameNode>[];
  final supports = spans.length + 1;
  var x = 0.0;
  for (var i = 0; i < supports; i++) {
    nodes.add(FrameNode(x: x, y: 0, fixX: true, fixY: true, fixR: true));
    nodes.add(FrameNode(x: x, y: height));
    if (i < spans.length) x += spans[i];
  }

  final members = <FrameMember>[];
  // Columns first, so their indices are known.
  for (var i = 0; i < supports; i++) {
    members.add(FrameMember(
      i: i * 2,
      j: i * 2 + 1,
      eModulusKNm2: eModulus,
      areaM2: area,
      inertiaM4: inertia,
    ));
  }
  final firstBeam = members.length;
  for (var i = 0; i < spans.length; i++) {
    members.add(FrameMember(
      i: i * 2 + 1,
      j: (i + 1) * 2 + 1,
      eModulusKNm2: eModulus,
      areaM2: beamWidth * beamDepth,
      inertiaM4: beamInertia,
      wKNm: w[i],
    ));
  }

  final result = Frame(nodes: nodes, members: members).solve();

  final columnTop = <double>[];
  final columnBase = <double>[];
  final columnAxial = <double>[];
  for (var i = 0; i < supports; i++) {
    final f = result.memberEndForces[i];
    columnBase.add(f[2]);
    columnTop.add(f[5]);
    // The axial in a vertical member is its local axial force; compression is
    // positive in this report, and the solver's end force is the force the
    // member applies to the joint.
    columnAxial.add(-f[1]);
  }
  final beamEnds = <double>[
    for (var i = 0; i < spans.length; i++) result.memberEndForces[firstBeam + i][2],
  ];

  // The load is each span's own w times its own length, not the sum of the
  // loads times the sum of the lengths: that mistake made the equilibrium check
  // read three times the truth on a three-span line.
  var totalLoad = 0.0;
  for (var i = 0; i < spans.length; i++) {
    totalLoad += w[i] * spans[i];
  }
  final totalReaction =
      result.reactions.values.fold(0.0, (a, r) => a + r[1]);

  return LineFrameResult(
    columnTopMomentsKNm: columnTop,
    columnBaseMomentsKNm: columnBase,
    columnAxialKN: columnAxial,
    beamEndMomentsKNm: beamEnds,
    totalLoadKN: totalLoad,
    totalReactionKN: totalReaction,
  );
}
