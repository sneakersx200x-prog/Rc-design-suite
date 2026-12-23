/// Load cases and the design envelope: the worst and the least of every
/// section over every case that was solved, with the name of the case that
/// produced each value — an envelope without its source is a blind number.
library;

import 'dart:math' as math;

import 'beam_model.dart';
import 'beam_solver.dart';

/// One solved case.
class LoadCaseResult {
  LoadCaseResult(this.name, this.solution);
  final String name;
  final BeamSolution solution;
}

/// The envelope of a beam over its cases.
class BeamEnvelope {
  BeamEnvelope({
    required this.cases,
    required this.xs,
    required this.maxM,
    required this.minM,
    required this.maxQ,
    required this.minQ,
    required this.maxMCase,
    required this.minMCase,
    required this.maxQCase,
    required this.minQCase,
    required this.supportNames,
    required this.reactionMax,
    required this.reactionMin,
    required this.reactionMaxCase,
    required this.reactionMinCase,
    required this.stable,
    this.error,
  });

  final List<String> cases;
  final List<double> xs;
  final List<double> maxM, minM, maxQ, minQ;
  final List<String> maxMCase, minMCase, maxQCase, minQCase;

  final List<String> supportNames;
  final List<double> reactionMax, reactionMin;
  final List<String> reactionMaxCase, reactionMinCase;

  final bool stable;
  final String? error;

  int get caseCount => cases.length;

  double get globalMaxM => maxM.isEmpty ? 0 : maxM.reduce(math.max);
  double get globalMinM => minM.isEmpty ? 0 : minM.reduce(math.min);

  int get xAtGlobalMaxM => maxM.isEmpty ? 0 : maxM.indexOf(globalMaxM);
  int get xAtGlobalMinM => minM.isEmpty ? 0 : minM.indexOf(globalMinM);
}

/// Build the case list: dead alone, dead with the live load everywhere, and
/// dead with the live load on each span in turn.
List<(String, List<BeamLoad>)> beamCases(
  BeamModel model,
  List<BeamLoad> dead,
  List<BeamLoad> live,
) {
  final ends = model.spanEnds;
  final out = <(String, List<BeamLoad>)>[];
  out.add(('دائم فقط', [...dead]));
  out.add(('دائم + حيّ كامل', [...dead, ...live]));
  // with one span the "live on this span" case is the full case again, so it is
  // not listed twice: alternating live needs at least two spans
  for (var s = 0; s < (ends.length > 2 ? ends.length - 1 : 0); s++) {
    final a = ends[s], b = ends[s + 1];
    final onSpan = <BeamLoad>[];
    for (final l in live) {
      if (l.kind == LoadKind.point || l.kind == LoadKind.moment) {
        if (l.x1 >= a - 1e-9 && l.x1 <= b + 1e-9) onSpan.add(l);
      } else {
        final x1 = math.max(l.x1, a), x2 = math.min(l.x2, b);
        if (x2 - x1 > 1e-9) {
          final t1 = (x1 - l.x1) / (l.x2 - l.x1);
          final t2 = (x2 - l.x1) / (l.x2 - l.x1);
          onSpan.add(
            BeamLoad.distributed(
              x1,
              x2,
              l.w1 + (l.w2 - l.w1) * t1,
              l.w1 + (l.w2 - l.w1) * t2,
            ),
          );
        }
      }
    }
    // a span with no live load adds nothing: the case would repeat the dead one
    // a span with no live load adds nothing: the case would repeat the dead one
    final hasLive = onSpan.any(
      (l) => l.kind == LoadKind.point || l.w1.abs() > 1e-9 || l.w2.abs() > 1e-9,
    );
    if (hasLive)
      out.add(('دائم + حيّ على البحر ${s + 1}', [...dead, ...onSpan]));
  }
  return out;
}

/// Solve every case and take the worst and the least at every station.
BeamEnvelope buildEnvelope(
  BeamModel geometry, {
  required List<BeamLoad> dead,
  required List<BeamLoad> live,
  int stations = 60,
}) {
  final cases = beamCases(geometry, dead, live);
  final solved = <LoadCaseResult>[];
  for (final (name, loads) in cases) {
    final s = solveBeam(geometry.withLoads(loads));
    if (!s.ok) {
      return BeamEnvelope(
        cases: cases.map((c) => c.$1).toList(),
        xs: const [],
        maxM: const [],
        minM: const [],
        maxQ: const [],
        minQ: const [],
        maxMCase: const [],
        minMCase: const [],
        maxQCase: const [],
        minQCase: const [],
        supportNames: const [],
        reactionMax: const [],
        reactionMin: const [],
        reactionMaxCase: const [],
        reactionMinCase: const [],
        stable: false,
        error: s.error,
      );
    }
    solved.add(LoadCaseResult(name, s));
  }

  final length = geometry.length;
  final xs = [for (var i = 0; i <= stations; i++) length * i / stations];
  final maxM = List<double>.filled(xs.length, double.negativeInfinity);
  final minM = List<double>.filled(xs.length, double.infinity);
  final maxQ = List<double>.filled(xs.length, double.negativeInfinity);
  final minQ = List<double>.filled(xs.length, double.infinity);
  final maxMCase = List<String>.filled(xs.length, '');
  final minMCase = List<String>.filled(xs.length, '');
  final maxQCase = List<String>.filled(xs.length, '');
  final minQCase = List<String>.filled(xs.length, '');

  for (var i = 0; i < xs.length; i++) {
    final x = xs[i];
    for (final c in solved) {
      final m = c.solution.momentAt(x);
      final q = c.solution.shearAt(x);
      if (m > maxM[i]) {
        maxM[i] = m;
        maxMCase[i] = c.name;
      }
      if (m < minM[i]) {
        minM[i] = m;
        minMCase[i] = c.name;
      }
      if (q > maxQ[i]) {
        maxQ[i] = q;
        maxQCase[i] = c.name;
      }
      if (q < minQ[i]) {
        minQ[i] = q;
        minQCase[i] = c.name;
      }
    }
  }

  final supportCount = geometry.supportCount;
  final reactionMax = List<double>.filled(
    supportCount,
    double.negativeInfinity,
  );
  final reactionMin = List<double>.filled(supportCount, double.infinity);
  final reactionMaxCase = List<String>.filled(supportCount, '');
  final reactionMinCase = List<String>.filled(supportCount, '');
  for (var k = 0; k < supportCount; k++) {
    for (final c in solved) {
      final r = c.solution.reactions[k];
      if (r > reactionMax[k]) {
        reactionMax[k] = r;
        reactionMaxCase[k] = c.name;
      }
      if (r < reactionMin[k]) {
        reactionMin[k] = r;
        reactionMinCase[k] = c.name;
      }
    }
  }

  return BeamEnvelope(
    cases: cases.map((c) => c.$1).toList(),
    xs: xs,
    maxM: maxM,
    minM: minM,
    maxQ: maxQ,
    minQ: minQ,
    maxMCase: maxMCase,
    minMCase: minMCase,
    maxQCase: maxQCase,
    minQCase: minQCase,
    supportNames: [
      for (var i = 0; i < supportCount; i++) String.fromCharCode(65 + i),
    ],
    reactionMax: reactionMax,
    reactionMin: reactionMin,
    reactionMaxCase: reactionMaxCase,
    reactionMinCase: reactionMinCase,
    stable: true,
  );
}
