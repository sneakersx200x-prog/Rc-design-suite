/// Influence lines for a beam: one unit load travelling along the span, and
/// the reaction / shear / moment it produces at a chosen place.
///
/// For a statically determinate beam every influence line is a straight line
/// between the load positions that matter (the supports and the section), so
/// the sweep puts a position exactly on each of those and the drawn line is
/// exact, not a fit.
library;

import 'beam_model.dart';
import 'beam_solver.dart';

/// One influence line, as a polyline the painter can draw and the screen can
/// query.
class InfluenceLine {
  InfluenceLine(this.label, this.positions, this.values);

  /// What is being influenced: "R_A", "Q @ 2.5", "M @ 2.5".
  final String label;
  final List<double> positions;
  final List<double> values;

  double at(double x) {
    if (positions.isEmpty) return 0;
    if (x <= positions.first) return values.first;
    if (x >= positions.last) return values.last;
    for (var i = 0; i < positions.length - 1; i++) {
      if (x <= positions[i + 1]) {
        final x0 = positions[i], x1 = positions[i + 1];
        final t = (x1 - x0).abs() < 1e-12 ? 0.0 : (x - x0) / (x1 - x0);
        return values[i] + (values[i + 1] - values[i]) * t;
      }
    }
    return values.last;
  }

  double get maxValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
  double get minValue =>
      values.isEmpty ? 0 : values.reduce((a, b) => a < b ? a : b);

  double get xAtMaxValue {
    var best = double.negativeInfinity, bx = 0.0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] > best) {
        best = values[i];
        bx = positions[i];
      }
    }
    return bx;
  }

  double get xAtMinValue {
    var best = double.infinity, bx = 0.0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] < best) {
        best = values[i];
        bx = positions[i];
      }
    }
    return bx;
  }
}

/// Everything the screen draws for one beam: a line per support reaction and
/// a pair of lines (Q and M) for each section the user picked.
class InfluenceSet {
  InfluenceSet({
    required this.sections,
    required this.reactions,
    required this.shears,
    required this.moments,
    required this.stable,
    this.error,
  });

  final List<double> sections;
  final List<InfluenceLine> reactions;
  final List<InfluenceLine> shears;
  final List<InfluenceLine> moments;
  final bool stable;
  final String? error;
}

/// Build the influence lines for [model]'s geometry (its loads are ignored:
/// the travelling unit load is the only load).
InfluenceSet influenceLines(
  BeamModel model, {
  List<double> sections = const [],
  int steps = 120,
}) {
  final clean = model.withLoads(const []);
  final length = clean.length;

  // Load positions: the grid plus every point where the answer can kink.
  final set = <double>{for (var i = 0; i <= steps; i++) length * i / steps};
  for (final s in clean.supportPositions) {
    set.add(s);
  }
  for (final e in clean.spanEnds) {
    set.add(e);
  }
  for (final s in sections) {
    if (s > 0 && s < length) set.add(s);
  }
  final positions = set.toList()..sort();

  final reactionValues = <List<double>>[
    for (var i = 0; i < clean.supportCount; i++) <double>[],
  ];
  final shearValues = <List<double>>[for (final _ in sections) <double>[]];
  final momentValues = <List<double>>[for (final _ in sections) <double>[]];

  for (final x in positions) {
    final unit = clean.withLoads([BeamLoad.point(x, 1)]);
    final s = solveBeam(unit);
    if (!s.ok) {
      return InfluenceSet(
        sections: sections,
        reactions: const [],
        shears: const [],
        moments: const [],
        stable: false,
        error: s.error,
      );
    }
    for (var i = 0; i < clean.supportCount; i++) {
      reactionValues[i].add(s.reactions[i]);
    }
    for (var i = 0; i < sections.length; i++) {
      shearValues[i].add(s.shearAt(sections[i]));
      momentValues[i].add(s.momentAt(sections[i]));
    }
  }

  // The shear influence line jumps at the section itself: a unit load just
  // left of it gives R_A - 1, a unit load on it gives R_A. Sampling only the
  // grid misses the left value, so the drawn line slanted across the jump and
  // the reported minimum was a grid artefact (-0.489 instead of -0.500 at
  // midspan). A point load sitting on the section raises the shear by exactly
  // its own magnitude as the section is crossed, so the left value is the
  // right value minus one: exact, with no extra solve. Each shear line carries
  // the section twice, left value first, so the jump is drawn.
  final shearPositions = <List<double>>[];
  final shearLineValues = <List<double>>[];
  for (var i = 0; i < sections.length; i++) {
    final c = sections[i];
    final ps = <double>[];
    final vs = <double>[];
    for (var k = 0; k < positions.length; k++) {
      if ((positions[k] - c).abs() < 1e-12) {
        ps.add(c);
        vs.add(shearValues[i][k] - 1);
        ps.add(c);
        vs.add(shearValues[i][k]);
      } else {
        ps.add(positions[k]);
        vs.add(shearValues[i][k]);
      }
    }
    shearPositions.add(ps);
    shearLineValues.add(vs);
  }

  return InfluenceSet(
    sections: sections,
    reactions: [
      for (var i = 0; i < clean.supportCount; i++)
        InfluenceLine('R${_letter(i)}', positions, reactionValues[i]),
    ],
    shears: [
      for (var i = 0; i < sections.length; i++)
        InfluenceLine(
          'Q @ ${_fmt(sections[i])}',
          shearPositions[i],
          shearLineValues[i],
        ),
    ],
    moments: [
      for (var i = 0; i < sections.length; i++)
        InfluenceLine('M @ ${_fmt(sections[i])}', positions, momentValues[i]),
    ],
    stable: true,
  );
}

String _letter(int i) => i < 26 ? String.fromCharCode(65 + i) : 'S${i + 1}';

String _fmt(double v) => v.toStringAsFixed(2);
