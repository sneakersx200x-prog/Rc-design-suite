// The straining actions of one line frame, enveloped over the live-load
// patterns and sampled so a diagram can be drawn from them.
//
// Patterning for a frame is not the beam job. On a continuous line the pattern
// changes one beam's member forces and the envelope is taken over the members
// of one solve. On a frame the pattern changes the joint equilibrium itself:
// load one span and the moments in every column move, so the frame is solved
// once per pattern and the envelope is taken across the runs, point by point
// along every member. Enveloping the end forces and drawing between them would
// be a different and wrong diagram, because the envelope of a curve is not the
// curve between the enveloped ends.
//
// Pure Dart: no Flutter, no file.

import 'dart:math' as math;

import 'beam_patterns.dart';
import 'building_model.dart';
import 'frame_solver.dart';
import 'line_frame.dart';

/// One sampled diagram: the values along a member, from its i end to its j end.
class MemberDiagram {
  const MemberDiagram({
    required this.values,
    required this.minValue,
    required this.maxValue,
  });
  final List<double> values;
  final double minValue, maxValue;
}

/// The three actions, per member, as envelopes.
class FrameActionEnvelope {
  const FrameActionEnvelope({
    required this.moment,
    required this.shear,
    required this.axial,
    required this.patterns,
    required this.storeys,
    required this.supports,
    required this.spans,
    required this.maxMomentKNm,
    required this.maxShearKN,
    required this.maxAxialKN,
  });

  /// Indexed like the mesh's members.
  final Map<int, MemberDiagram> moment;
  final Map<int, MemberDiagram> shear;
  final Map<int, MemberDiagram> axial;

  final int patterns;
  final int storeys, supports, spans;
  final double maxMomentKNm, maxShearKN, maxAxialKN;

  MemberDiagram? momentOf(int member) => moment[member];
}

const _samples = 17;

/// Sample a member's diagram for one solved case.
({List<double> m, List<double> v, List<double> n}) _sample(
  LineFrameMesh mesh,
  FrameResult result,
  int member,
) {
  final m = mesh.members[member];
  final len = math.sqrt(
    math.pow(mesh.nodes[m.j].x - mesh.nodes[m.i].x, 2) +
        math.pow(mesh.nodes[m.j].y - mesh.nodes[m.i].y, 2),
  );
  final e = result.memberEndForces[member];
  // e[2] and e[5] are the member-end moments in the solver's own end-force
  // sense, which is opposite at the j end: hogging there arrives with a plus
  // sign. Flipping j once here keeps the diagram in a single convention,
  // sagging positive, and stops the curve reading as sagging at every support.
  final mi = e[2], mj = -e[5];
  final w = m.wKNm;
  final vertical = (mesh.nodes[m.i].x - mesh.nodes[m.j].x).abs() < 1e-9;
  final ms = <double>[], vs = <double>[], ns = <double>[];
  for (var k = 0; k < _samples; k++) {
    final t = k / (_samples - 1);
    final x = t * len;
    // End-moment interpolation plus the simple-span sagging of the member's own
    // uniform load. Sagging is positive, which is the solver's own convention.
    final mm = mi * (1 - t) + mj * t + w * x * (len - x) / 2;
    final vv = (mj - mi) / (len == 0 ? 1 : len) + w * (len / 2 - x);
    // The solver reports end forces in global axes: Fx, Fy, M. A vertical
    // member therefore carries its axial in the Fy slots, a horizontal one in
    // Fx, and compression is taken positive so the column diagram reads as the
    // load the column carries.
    // The axial force is the same at both ends of a member: e[1] and e[4] are
    // the two ends of one equilibrium pair, so interpolating between them would
    // draw a false gradient through zero. Take the one end's value.
    final nn = vertical ? -e[1] : -e[0];
    ms.add(mm);
    vs.add(vv);
    ns.add(nn);
  }
  return (m: ms, v: vs, n: ns);
}

/// The envelope over the dead case and every live pattern.
FrameActionEnvelope? envelopeLineFrame(BuildingModel model, BeamLine line) {
  final loads = spanLoads(model, line);
  if (loads == null) return null;
  final dead = loads.dead, live = loads.live;
  final patterns = livePatterns(dead.length);

  Map<int, MemberDiagram>? moment, shear, axial;
  var maxM = 0.0, maxV = 0.0, maxN = 0.0;
  var solved = 0;

  void run(List<double> w) {
    final mesh = buildLineFrame(model, line, w);
    final result = Frame(nodes: mesh.nodes, members: mesh.members).solve();
    solved++;
    final mm = <int, MemberDiagram>{},
        vv = <int, MemberDiagram>{},
        nn = <int, MemberDiagram>{};
    for (var i = 0; i < mesh.members.length; i++) {
      final s = _sample(mesh, result, i);
      final prevM = moment?[i];
      final prevV = shear?[i];
      final prevN = axial?[i];
      final mins = <double>[], maxs = <double>[];
      final minsV = <double>[], maxsV = <double>[];
      final minsN = <double>[], maxsN = <double>[];
      for (var k = 0; k < _samples; k++) {
        final lo = prevM == null ? s.m[k] : math.min(prevM.values[k], s.m[k]);
        final hi = prevM == null ? s.m[k] : math.max(prevM.values[k], s.m[k]);
        mins.add(lo);
        maxs.add(hi);
        final loV = prevV == null ? s.v[k] : math.min(prevV.values[k], s.v[k]);
        final hiV = prevV == null ? s.v[k] : math.max(prevV.values[k], s.v[k]);
        minsV.add(loV);
        maxsV.add(hiV);
        final loN = prevN == null ? s.n[k] : math.min(prevN.values[k], s.n[k]);
        final hiN = prevN == null ? s.n[k] : math.max(prevN.values[k], s.n[k]);
        minsN.add(loN);
        maxsN.add(hiN);
      }
      // The diagram drawn is the larger of the two envelopes at each point, in
      // absolute value, so one curve carries the worst of both signs.
      mm[i] = MemberDiagram(
        values: [
          for (var k = 0; k < _samples; k++)
            maxs[k].abs() >= mins[k].abs() ? maxs[k] : mins[k],
        ],
        minValue: mins.reduce(math.min),
        maxValue: maxs.reduce(math.max),
      );
      vv[i] = MemberDiagram(
        values: [
          for (var k = 0; k < _samples; k++)
            maxsV[k].abs() >= minsV[k].abs() ? maxsV[k] : minsV[k],
        ],
        minValue: minsV.reduce(math.min),
        maxValue: maxsV.reduce(math.max),
      );
      nn[i] = MemberDiagram(
        values: [
          for (var k = 0; k < _samples; k++)
            maxsN[k].abs() >= minsN[k].abs() ? maxsN[k] : minsN[k],
        ],
        minValue: minsN.reduce(math.min),
        maxValue: maxsN.reduce(math.max),
      );
      maxM = math.max(
        maxM,
        math.max(mm[i]!.minValue.abs(), mm[i]!.maxValue.abs()),
      );
      maxV = math.max(
        maxV,
        math.max(vv[i]!.minValue.abs(), vv[i]!.maxValue.abs()),
      );
      maxN = math.max(
        maxN,
        math.max(nn[i]!.minValue.abs(), nn[i]!.maxValue.abs()),
      );
    }
    moment = mm;
    shear = vv;
    axial = nn;
  }

  // Dead on every span, then every live pattern on top of it.
  run([for (var i = 0; i < dead.length; i++) dead[i]]);
  for (final p in patterns) {
    run([
      for (var i = 0; i < dead.length; i++) dead[i] + (p[i] ? live[i] : 0.0),
    ]);
  }

  final mesh = buildLineFrame(model, line, dead);
  return FrameActionEnvelope(
    moment: moment ?? const {},
    shear: shear ?? const {},
    axial: axial ?? const {},
    patterns: solved,
    storeys: mesh.storeys,
    supports: mesh.supports,
    spans: mesh.spanCount,
    maxMomentKNm: maxM,
    maxShearKN: maxV,
    maxAxialKN: maxN,
  );
}
