// The frame load calculation: every load that reaches the frame, on its own
// line, before anything is combined.
//
// This is the calculation the frame analysis is fed by, so nothing downstream
// takes a typed number. Each beam line gets four separate loads: the slab it
// carries through its tributary width, its own weight, the wall where there is
// one, and the live load. Dead and live are kept apart, the combination is
// built from them with its factors shown, and the joint loads are the half-span
// reactions of the beams that meet at each column.
//
// Pure Dart: no Flutter, no file, no screen state.

import 'building_model.dart';
import 'load_model.dart';

/// The loads themselves, as the engineer sets them. Every one of these is
/// editable on the screen and stored on the project.
class FrameLoadInputs {
  const FrameLoadInputs({
    this.slabDeadKnm2 = 3.500,
    this.finishesDeadKnm2 = 3.395,
    this.liveKnm2 = 2.000,
    this.wallKnm = 11.024,
    this.deadFactor = 1.400,
    this.liveFactor = 1.600,
  });

  /// The same loads the rest of the app designs on: one load model, no second
  /// set of numbers on this screen.
  factory FrameLoadInputs.fromLoads(LoadModel l) => FrameLoadInputs(
        slabDeadKnm2: l.slabSelfKnm2,
        finishesDeadKnm2: l.sdlKnm2,
        liveKnm2: l.liveKnm2,
        wallKnm: l.wallKnm,
        deadFactor: l.deadFactor,
        liveFactor: l.liveFactor,
      );

  /// The slab's own weight, from its thickness and concrete density.
  final double slabDeadKnm2;

  /// Screed, tiles, ceiling and services, as one areal dead load.
  final double finishesDeadKnm2;

  final double liveKnm2;

  /// The wall line load on an exterior beam line. His Loads C43 gives 11.024.
  final double wallKnm;

  final double deadFactor;
  final double liveFactor;

  double get totalDeadKnm2 => slabDeadKnm2 + finishesDeadKnm2;

  FrameLoadInputs copyWith({
    double? slabDeadKnm2,
    double? finishesDeadKnm2,
    double? liveKnm2,
    double? wallKnm,
    double? deadFactor,
    double? liveFactor,
  }) =>
      FrameLoadInputs(
        slabDeadKnm2: slabDeadKnm2 ?? this.slabDeadKnm2,
        finishesDeadKnm2: finishesDeadKnm2 ?? this.finishesDeadKnm2,
        liveKnm2: liveKnm2 ?? this.liveKnm2,
        wallKnm: wallKnm ?? this.wallKnm,
        deadFactor: deadFactor ?? this.deadFactor,
        liveFactor: liveFactor ?? this.liveFactor,
      );
}

/// One beam line's loads, each on its own line and in kN/m.
class FrameLoadLine {
  const FrameLoadLine({
    required this.name,
    required this.axis,
    required this.alongX,
    required this.gridIndex,
    required this.spanIndex,
    required this.startM,
    required this.spanM,
    required this.tributaryWidthM,
    required this.slabDeadKnm,
    required this.selfWeightKnm,
    required this.wallKnm,
    required this.liveKnm,
  });

  final String name;
  final String axis;

  /// True for a line running along X, false for one along Y.
  final bool alongX;

  /// The grid line the beam sits on: an index into the other direction's lines.
  final int gridIndex;

  /// Which span of that line this beam is, and where it starts, in metres.
  final int spanIndex;
  final double startM;

  final double spanM;

  /// The width of slab the line carries: half the span to each side.
  final double tributaryWidthM;

  final double slabDeadKnm;
  final double selfWeightKnm;
  final double wallKnm;
  final double liveKnm;

  double get deadKnm => slabDeadKnm + selfWeightKnm + wallKnm;

  /// The factored load per metre that goes to the frame.
  double factoredKnm(FrameLoadInputs i) => i.deadFactor * deadKnm + i.liveFactor * liveKnm;

  /// The reaction this line puts on each of its two supports, factored.
  double endReactionKN(FrameLoadInputs i) => factoredKnm(i) * spanM / 2;

  bool get hasWall => wallKnm > 0;
}

/// One joint of the frame: the column, and the beams that meet it.
class FrameLoadJoint {
  const FrameLoadJoint({required this.name, required this.xM, required this.yM, required this.loadKN});
  final String name;

  /// Where the joint sits on the grid, in metres from the origin.
  final double xM;
  final double yM;

  /// The factored load arriving at the joint from the beams that meet there.
  final double loadKN;
}

class FrameLoadResult {
  const FrameLoadResult({required this.lines, required this.joints, required this.inputs});

  final List<FrameLoadLine> lines;
  final List<FrameLoadJoint> joints;
  final FrameLoadInputs inputs;

  double get totalDeadKnm => lines.fold(0.0, (a, l) => a + l.deadKnm);
  double get totalLiveKnm => lines.fold(0.0, (a, l) => a + l.liveKnm);
  double get totalFactoredKnm => lines.fold(0.0, (a, l) => a + l.factoredKnm(inputs));

  /// The load arriving at the heaviest joint, which is the number a column
  /// design starts from.
  FrameLoadJoint? get heaviestJoint {
    if (joints.isEmpty) return null;
    var worst = joints.first;
    for (final j in joints) {
      if (j.loadKN > worst.loadKN) worst = j;
    }
    return worst;
  }
}

/// Half the distance to the neighbouring grid line, on each side, added
/// together: the slab width a beam line actually carries.
double _tributary(double here, List<double> lines) {
  var total = 0.0;
  final i = lines.indexOf(here);
  if (i < 0) return 0.0;
  if (i > 0) total += (here - lines[i - 1]) / 2;
  if (i < lines.length - 1) total += (lines[i + 1] - here) / 2;
  return total;
}

/// The whole calculation, from the model's own geometry.
FrameLoadResult computeFrameLoads(BuildingModel model, FrameLoadInputs inputs) {
  final xs = model.xLines, ys = model.yLines;
  final beamSelfKnm = model.beamWidthM * model.beamDepthM * 25.0;
  final lines = <FrameLoadLine>[];

  for (var j = 0; j < ys.length; j++) {
    final trib = _tributary(ys[j], ys);
    final exterior = j == 0 || j == ys.length - 1;
    var start = 0.0;
    for (var k = 0; k < model.xSpans.length; k++) {
      lines.add(FrameLoadLine(
        name: 'X${j + 1}-${k + 1}',
        axis: 'along X, on grid line ${ys[j].toStringAsFixed(1)} m',
        alongX: true,
        gridIndex: j,
        spanIndex: k,
        startM: start,
        spanM: model.xSpans[k],
        tributaryWidthM: trib,
        slabDeadKnm: trib * inputs.totalDeadKnm2,
        selfWeightKnm: beamSelfKnm,
        wallKnm: exterior ? inputs.wallKnm : 0,
        liveKnm: trib * inputs.liveKnm2,
      ));
      start += model.xSpans[k];
    }
  }
  for (var k = 0; k < xs.length; k++) {
    final trib = _tributary(xs[k], xs);
    final exterior = k == 0 || k == xs.length - 1;
    var start = 0.0;
    for (var j = 0; j < model.ySpans.length; j++) {
      lines.add(FrameLoadLine(
        name: 'Y${k + 1}-${j + 1}',
        axis: 'along Y, on grid line ${xs[k].toStringAsFixed(1)} m',
        alongX: false,
        gridIndex: k,
        spanIndex: j,
        startM: start,
        spanM: model.ySpans[j],
        tributaryWidthM: trib,
        slabDeadKnm: trib * inputs.totalDeadKnm2,
        selfWeightKnm: beamSelfKnm,
        wallKnm: exterior ? inputs.wallKnm : 0,
        liveKnm: trib * inputs.liveKnm2,
      ));
      start += model.ySpans[j];
    }
  }

  // The joint loads: a beam that ends at a joint gives it half its factored
  // reaction, and the joint carries the sum of everything that meets it.
  final joints = <FrameLoadJoint>[];
  for (var j = 0; j < ys.length; j++) {
    for (var k = 0; k < xs.length; k++) {
      var load = 0.0;
      for (final l in lines) {
        if (l.alongX && l.gridIndex == j) {
          final a = l.startM, b = l.startM + l.spanM;
          if ((a - xs[k]).abs() < 1e-6 || (b - xs[k]).abs() < 1e-6) {
            load += l.endReactionKN(inputs);
          }
        } else if (!l.alongX && l.gridIndex == k) {
          final a = l.startM, b = l.startM + l.spanM;
          if ((a - ys[j]).abs() < 1e-6 || (b - ys[j]).abs() < 1e-6) {
            load += l.endReactionKN(inputs);
          }
        }
      }
      joints.add(FrameLoadJoint(
        name: 'J${j + 1}-${k + 1}',
        xM: xs[k],
        yM: ys[j],
        loadKN: load,
      ));
    }
  }

  return FrameLoadResult(lines: lines, joints: joints, inputs: inputs);
}
