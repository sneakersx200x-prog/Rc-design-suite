// The envelope: the largest and smallest N, Q and M each section can see, over
// the load cases the design is actually checked for.
//
// A line is not designed on one load position. A continuous beam's hogging at a
// support comes from one pattern of live load and its sagging at midspan from
// another, and a screen that draws only the case under the reader's finger is
// drawing a case, not the design. This module runs the cases and keeps, at each
// section, the extremes.
//
// The cases, named the way a designer names them:
//   * every span loaded - the dead load with the live load everywhere;
//   * live on the odd spans, then on the even ones - the alternating pattern
//     that gives a continuous beam its worst support moment;
//   * live on one span at a time - the pattern that gives its worst span
//     moment.
// A point load is a moving load instead: it is placed along the line, and the
// envelope is over every position it can take.

import 'dart:math' as math;

import 'line_shapes.dart';
import 'line_solver.dart';

/// A section this close to a member's end is at the end: a tolerance, not a
/// number the engineering decides.
const double _tol = 1e-9;

/// The extremes at one section of one member.
class EnvelopePoint {
  EnvelopePoint(this.atM, SectionForces f)
    : minN = f.axialKN,
      maxN = f.axialKN,
      minQ = f.shearKN,
      maxQ = f.shearKN,
      minM = f.momentKNm,
      maxM = f.momentKNm;

  final double atM;
  double minN, maxN, minQ, maxQ, minM, maxM;

  void take(SectionForces f) {
    minN = math.min(minN, f.axialKN);
    maxN = math.max(maxN, f.axialKN);
    minQ = math.min(minQ, f.shearKN);
    maxQ = math.max(maxQ, f.shearKN);
    minM = math.min(minM, f.momentKNm);
    maxM = math.max(maxM, f.momentKNm);
  }
}

/// The envelope of one member, in position order.
class MemberEnvelope {
  const MemberEnvelope(this.member, this.points);
  final int member;
  final List<EnvelopePoint> points;

  double get minM => points.map((p) => p.minM).reduce(math.min);
  double get maxM => points.map((p) => p.maxM).reduce(math.max);
  double get minQ => points.map((p) => p.minQ).reduce(math.min);
  double get maxQ => points.map((p) => p.maxQ).reduce(math.max);
  double get minN => points.map((p) => p.minN).reduce(math.min);
  double get maxN => points.map((p) => p.maxN).reduce(math.max);
}

/// The envelope of the whole line.
class LineEnvelope {
  const LineEnvelope({required this.members, required this.caseCount});
  final List<MemberEnvelope> members;

  /// How many load cases went into it, so the screen can say what it stands on
  /// rather than presenting one number as the whole truth.
  final int caseCount;

  MemberEnvelope? of(int member) {
    for (final m in members) {
      if (m.member == member) return m;
    }
    return null;
  }
}

/// The load cases this line is checked for, from the load the reader set.
///
/// The magnitude and the kind come from the screen; the patterns are the
/// designer's, not the reader's, because a pattern is not a choice - it is the
/// set of positions the live load can occupy.
List<List<MemberLoad>> envelopeCases(LineShape shape, ShapeLoad load) {
  final spans = shape.path;
  double len(int m) => shape.model.memberLength(m);
  List<MemberLoad> on(Set<int> which, double kNPerM) => [
    for (final m in spans)
      if (which.contains(spans.indexOf(m)))
        UniformLoad(member: m, fromM: 0, toM: len(m), kNPerM: kNPerM),
  ];

  switch (load.kind) {
    case LoadKind.uniform:
      final all = {for (var i = 0; i < spans.length; i++) i};
      final odd = {for (var i = 0; i < spans.length; i += 2) i};
      final even = {for (var i = 1; i < spans.length; i += 2) i};
      return [
        on(all, load.kN),
        if (even.isNotEmpty) on(odd, load.kN),
        if (even.isNotEmpty) on(even, load.kN),
        for (var i = 0; i < spans.length; i++) on({i}, load.kN),
      ];
    case LoadKind.partial:
      // A partial load is a uniform load over part of one span: the worst place
      // for it is not one position, so it is walked across the span it sits on.
      final member = spans.first;
      final l = len(member);
      final width = load.lengthM.clamp(0.5, l);
      final cases = <List<MemberLoad>>[];
      const steps = 12;
      for (var i = 0; i <= steps; i++) {
        final a = (l - width) * i / steps;
        cases.add([
          UniformLoad(
            member: member,
            fromM: a,
            toM: a + width,
            kNPerM: load.kN,
          ),
        ]);
      }
      return cases;
    case LoadKind.point:
    case LoadKind.moment:
      // The moving load, walked along the whole path: every position it can
      // take is a case.
      final cases = <List<MemberLoad>>[];
      const steps = 24;
      for (var i = 0; i <= steps; i++) {
        var acc = 0.0;
        final total = spans.fold<double>(0, (a, m) => a + len(m));
        final at = total * i / steps;
        for (final m in spans) {
          final l = len(m);
          if (at <= acc + l + _tol) {
            final x = (at - acc).clamp(0.0, l);
            cases.add([
              if (load.kind == LoadKind.point)
                PointLoad(member: m, atM: x, kN: load.kN)
              else
                PointMoment(member: m, atM: x, kNm: load.kN),
            ]);
            break;
          }
          acc += l;
        }
      }
      return cases;
  }
}

/// Run the cases and keep the extremes at each section.
LineEnvelope envelopeOf(LineShape shape, ShapeLoad load) {
  final cases = envelopeCases(shape, load);
  final spans = shape.path;
  final grid = <int, Set<double>>{
    for (final m in spans)
      m: {
        0.0,
        shape.model.memberLength(m),
        for (var i = 0; i <= 20; i++) shape.model.memberLength(m) * i / 20,
      },
  };
  for (final c in cases) {
    for (final l in c) {
      grid[l.member]?.addAll([l.fromM, l.toM]);
    }
  }

  final points = <int, Map<double, EnvelopePoint>>{
    for (final m in spans) m: <double, EnvelopePoint>{},
  };
  for (final c in cases) {
    final s = solveLineModel(shape.model.withLoads(c));
    for (final m in spans) {
      for (final x in grid[m]!) {
        final f = s.at(m, x);
        final existing = points[m]![x];
        if (existing == null) {
          points[m]![x] = EnvelopePoint(x, f);
        } else {
          existing.take(f);
        }
      }
    }
  }

  return LineEnvelope(
    caseCount: cases.length,
    members: [
      for (final m in spans)
        MemberEnvelope(
          m,
          (points[m]!.keys.toList()..sort())
              .map((x) => points[m]![x]!)
              .toList(),
        ),
    ],
  );
}

/// The envelope of a drawn line: the loads as they are drawn, plus the same
/// total moved along the line.
///
/// A drawn line's loads are its own - a uniform load over one member, a
/// triangle over another - so the patterns of a ready shape do not apply. What
/// does apply is the question the envelope answers: how big can each section's
/// force get when the live part of the load is somewhere else. The drawn case is
/// the first; the rest place the same total as a single moving load.
LineEnvelope envelopeOfModel(
  LineModel model,
  List<int> path,
  List<MemberLoad> drawn, {
  int movingSteps = 24,
}) {
  final cases = <List<MemberLoad>>[drawn];
  final total = drawn.fold<double>(0, (a, l) => a + _resultant(l, model));
  if (total > 0) {
    final lengths = [for (final m in path) model.memberLength(m)];
    final span = lengths.fold<double>(0, (a, b) => a + b);
    for (var i = 0; i <= movingSteps; i++) {
      var acc = 0.0;
      final at = span * i / movingSteps;
      for (var k = 0; k < path.length; k++) {
        final l = lengths[k];
        if (at <= acc + l + _tol) {
          cases.add([
            PointLoad(
              member: path[k],
              atM: (at - acc).clamp(0.0, l),
              kN: total,
            ),
          ]);
          break;
        }
        acc += l;
      }
    }
  }

  final grid = <int, Set<double>>{
    for (final m in path)
      m: {
        0.0,
        model.memberLength(m),
        for (var i = 0; i <= 20; i++) model.memberLength(m) * i / 20,
      },
  };
  for (final c in cases) {
    for (final l in c) {
      grid[l.member]?.addAll([l.fromM, l.toM]);
    }
  }
  final points = <int, Map<double, EnvelopePoint>>{
    for (final m in path) m: <double, EnvelopePoint>{},
  };
  for (final c in cases) {
    final s = solveLineModel(model.withLoads(c));
    for (final m in path) {
      for (final x in grid[m]!) {
        final f = s.at(m, x);
        final existing = points[m]![x];
        if (existing == null) {
          points[m]![x] = EnvelopePoint(x, f);
        } else {
          existing.take(f);
        }
      }
    }
  }
  return LineEnvelope(
    caseCount: cases.length,
    members: [
      for (final m in path)
        MemberEnvelope(
          m,
          (points[m]!.keys.toList()..sort())
              .map((x) => points[m]![x]!)
              .toList(),
        ),
    ],
  );
}

/// The total a load puts on its member, downward positive.
double _resultant(MemberLoad l, LineModel model) => switch (l) {
  PointLoad() => l.kN,
  UniformLoad() => l.kNPerM * (l.toM - l.fromM),
  TriangularLoad() => (l.kNPerMStart + l.kNPerMEnd) / 2 * (l.toM - l.fromM),
  PointMoment() => 0,
};
