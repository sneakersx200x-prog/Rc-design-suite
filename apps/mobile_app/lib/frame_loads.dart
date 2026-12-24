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

import 'dart:math' as math;

import 'beam_loads.dart';
import 'building_model.dart';
import 'load_model.dart';

/// The loads themselves, as the engineer sets them. Every one of these is
/// editable on the screen and stored on the project.
class FrameLoadInputs {
  /// No numbers of its own: every one of them comes from the project's load
  /// model, which is built from the loads he entered. This class used to carry
  /// a second copy of all six, so the frame could be loaded from numbers no
  /// screen showed.
  const FrameLoadInputs({
    required this.slabDeadKnm2,
    required this.finishesDeadKnm2,
    required this.liveKnm2,
    required this.wallKnm,
    required this.deadFactor,
    required this.liveFactor,
  });

  /// The loads as they stand, or null while one of them is missing: a frame
  /// loaded from a dead load that is not entered is a frame for another
  /// building.
  static FrameLoadInputs? ofLoads(LoadModel l) {
    final sdl = l.sdlKnm2;
    final live = l.liveKnm2;
    if (sdl == null || live == null) return null;
    return FrameLoadInputs(
      slabDeadKnm2: l.slabSelfKnm2,
      finishesDeadKnm2: sdl,
      liveKnm2: live,
      wallKnm: l.wallKnm,
      deadFactor: l.deadFactor,
      liveFactor: l.liveFactor,
    );
  }

  /// The same loads the rest of the app designs on: one load model, no second
  /// set of numbers on this screen.
  factory FrameLoadInputs.fromLoads(LoadModel l) => ofLoads(l)!;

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
  }) => FrameLoadInputs(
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
    this.hisQKnm = 0,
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

  /// His own Q for this span, the shear-equivalent of his Beams sheet, kept
  /// beside the applied share as a comparison: it loads the long-span beam
  /// more than the short-span one, which is the wrong way round.
  final double hisQKnm;

  final double selfWeightKnm;
  final double wallKnm;
  final double liveKnm;

  double get deadKnm => slabDeadKnm + selfWeightKnm + wallKnm;

  /// The factored load per metre that goes to the frame.
  double factoredKnm(FrameLoadInputs i) =>
      i.deadFactor * deadKnm + i.liveFactor * liveKnm;

  /// The reaction this line puts on each of its two supports, factored.
  double endReactionKN(FrameLoadInputs i) => factoredKnm(i) * spanM / 2;

  bool get hasWall => wallKnm > 0;
}

/// One joint of the frame: the column, and the beams that meet it.
class FrameLoadJoint {
  const FrameLoadJoint({
    required this.name,
    required this.xM,
    required this.yM,
    required this.loadKN,
  });
  final String name;

  /// Where the joint sits on the grid, in metres from the origin.
  final double xM;
  final double yM;

  /// The factored load arriving at the joint from the beams that meet there.
  final double loadKN;
}

class FrameLoadResult {
  const FrameLoadResult({
    required this.lines,
    required this.joints,
    required this.inputs,
    required this.floorAreaM2,
    required this.appliedSlabKN,
    required this.expectedSlabKN,
    required this.selfWeightKN,
    required this.wallKN,
  });

  final List<FrameLoadLine> lines;
  final List<FrameLoadJoint> joints;
  final FrameLoadInputs inputs;

  /// The slab area the frame is carrying, m2.
  final double floorAreaM2;

  /// The factored slab load the lines actually put on the frame: every line's
  /// shear share times its length, summed.
  final double appliedSlabKN;

  /// The floor's own factored load: area times the factored areal load. The
  /// two must agree, or the way the slab is shared out is wrong whichever
  /// method produced it.
  final double expectedSlabKN;

  /// Beam self weight and wall line loads, unfactored, kN.
  final double selfWeightKN;
  final double wallKN;

  /// How far the applied slab load is from the floor's own load, per cent.
  double get balancePercent => expectedSlabKN <= 0
      ? 0
      : (appliedSlabKN - expectedSlabKN) / expectedSlabKN * 100;

  /// Everything the frame carries, factored: the slab as applied, plus the
  /// dead self weight and walls at the dead factor.
  double get appliedTotalKN =>
      appliedSlabKN + inputs.deadFactor * (selfWeightKN + wallKN);

  double get totalDeadKnm => lines.fold(0.0, (a, l) => a + l.deadKnm);
  double get totalLiveKnm => lines.fold(0.0, (a, l) => a + l.liveKnm);
  double get totalFactoredKnm =>
      lines.fold(0.0, (a, l) => a + l.factoredKnm(inputs));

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

/// The yield-line share of one panel, per metre of a beam whose span is
/// [spanM].
///
/// The panel is S by L with S the short side. The 45 degree lines leave the
/// TRIANGLE against the short edge, so the beam whose span is the short
/// dimension carries it: total w·S²/4, per metre w·S/4. The beam whose span is
/// the long dimension carries the trapezoid: total w·S(2L − S)/4, per metre
/// w·S(2L − S)/(4L). Two of each around a panel add up to the panel's own load
/// to the digit.
///
/// Note what that closure cannot do: it holds for the swapped assignment too,
/// because either way the two shares fill the panel. The floor balance below
/// is therefore a guard against a lost or doubled panel, not evidence that the
/// split is the right way round. What settles the split is the geometry of the
/// region adjacent to each edge, which is what this function encodes.
double yieldLinePerMetre(
  double w,
  double spanM,
  double panelWidth,
  double panelDepth,
) {
  final s = math.min(panelWidth, panelDepth);
  final l = math.max(panelWidth, panelDepth);
  if (s <= 0 || l <= 0) return 0;
  final spanIsLong = (spanM - l).abs() <= (spanM - s).abs();
  return spanIsLong ? w * s * (2 * l - s) / (4 * l) : w * s / 4;
}

/// The whole calculation, from the model's own geometry.
///
/// A line does not carry its full tributary width. The slab is two-way, and
/// loading both directions at full tributary counts the floor twice: his plan
/// is 15 m by 12 m, and each direction's full tributary covers the whole
/// 180 m2. What reaches a line is its shear share of the panel, his Q, which
/// is the shear-equivalent: Qx and Qy add up to the panel's own load, so the
/// sum of every line's load equals the floor's load. The beam design keeps
/// using P, the moment-equivalent, because that is what a beam's moment is
/// designed on. They are different quantities for different jobs.
FrameLoadResult computeFrameLoads(BuildingModel model, FrameLoadInputs inputs) {
  final xs = model.xLines, ys = model.yLines;
  final beamSelfKnm = model.beamWidthM * model.beamDepthM * 25.0;
  final lines = <FrameLoadLine>[];
  // The share is taken on the unfactored loads and factored here, so the
  // factors on the screen stay live inputs: change one and every line moves.
  final totalKnm2 = inputs.totalDeadKnm2 + inputs.liveKnm2;
  final liveFrac = totalKnm2 <= 0 ? 0.0 : inputs.liveKnm2 / totalKnm2;

  for (final beamLine in model.beamLines) {
    final alongX = beamLine.name.startsWith('X');
    final index = int.tryParse(beamLine.name.substring(1)) ?? 1;
    final exterior = alongX
        ? (index == 1 || index == ys.length)
        : (index == 1 || index == xs.length);
    // His Q, for comparison only, taken at the factored load so it sits on
    // the same footing as the applied share.
    final share = computeBeamLineLoads(
      model,
      beamLine,
      inputs.deadFactor * inputs.totalDeadKnm2 +
          inputs.liveFactor * inputs.liveKnm2,
    );
    // The share is what his sheet prints beside the applied one; the applied
    // line load below does not need it, so a line with no share still gets its
    // own numbers and says the share is not there.
    final shareLine = share;
    final trib = alongX
        ? _tributary(ys[index - 1], ys)
        : _tributary(xs[index - 1], xs);
    var start = 0.0;
    for (var k = 0; k < beamLine.beams.length; k++) {
      // Q, the shear-equivalent share of the panels beside this span. A line
      // outside the slab falls back to its tributary, and says so.
      // The share from the panels beside this span, by yield lines.
      final spanStart = start;
      final spanM = beamLine.beams[k].spanM;
      var perMetre = 0.0;
      var found = false;
      for (final panel in model.panels) {
        final adjacent = alongX
            ? ((panel.y0 - ys[index - 1]).abs() < 1e-9 ||
                      (panel.y1 - ys[index - 1]).abs() < 1e-9) &&
                  (panel.x0 - spanStart).abs() < 1e-9
            : ((panel.x0 - xs[index - 1]).abs() < 1e-9 ||
                      (panel.x1 - xs[index - 1]).abs() < 1e-9) &&
                  (panel.y0 - spanStart).abs() < 1e-9;
        if (!adjacent) continue;
        perMetre += yieldLinePerMetre(
          totalKnm2,
          spanM,
          panel.x1 - panel.x0,
          panel.y1 - panel.y0,
        );
        found = true;
      }
      if (!found) perMetre = trib * totalKnm2;
      lines.add(
        FrameLoadLine(
          name: '${beamLine.name}-${k + 1}',
          axis: alongX
              ? 'along X, on grid line ${ys[index - 1].toStringAsFixed(1)} m'
              : 'along Y, on grid line ${xs[index - 1].toStringAsFixed(1)} m',
          alongX: alongX,
          gridIndex: index - 1,
          spanIndex: k,
          startM: start,
          spanM: beamLine.beams[k].spanM,
          tributaryWidthM: trib,
          // The share arrives unfactored, split into its dead and live parts by
          // the live fraction; the factors are applied once, by the line itself.
          slabDeadKnm: perMetre * (1 - liveFrac),
          hisQKnm: shareLine == null
              ? perMetre
              : (shareLine.fromPanels ? shareLine.shearKNm[k] : perMetre),
          selfWeightKnm: beamSelfKnm,
          wallKnm: exterior ? inputs.wallKnm : 0,
          liveKnm: perMetre * liveFrac,
        ),
      );
      start += beamLine.beams[k].spanM;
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
      joints.add(
        FrameLoadJoint(
          name: 'J${j + 1}-${k + 1}',
          xM: xs[k],
          yM: ys[j],
          loadKN: load,
        ),
      );
    }
  }

  // The balance check: what the lines put on the frame against the floor's own
  // factored load. On his building that is 180 m2 at 12.853 = 2313.5 kN.
  var appliedSlab = 0.0, selfKN = 0.0, wallKN = 0.0;
  for (final l in lines) {
    appliedSlab +=
        (inputs.deadFactor * l.slabDeadKnm + inputs.liveFactor * l.liveKnm) *
        l.spanM;
    selfKN += l.selfWeightKnm * l.spanM;
    wallKN += l.wallKnm * l.spanM;
  }
  var area = 0.0;
  for (final p in model.panels) {
    area += (p.x1 - p.x0) * (p.y1 - p.y0);
  }

  return FrameLoadResult(
    lines: lines,
    joints: joints,
    inputs: inputs,
    floorAreaM2: area,
    appliedSlabKN: appliedSlab,
    expectedSlabKN:
        area *
        (inputs.deadFactor * inputs.totalDeadKnm2 +
            inputs.liveFactor * inputs.liveKnm2),
    selfWeightKN: selfKN,
    wallKN: wallKN,
  );
}
