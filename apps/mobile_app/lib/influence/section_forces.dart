/// Shear and moment at one section of a simple beam, by statics on the left
/// free body, with the substitution kept for the screen.
///
/// The engine gets V and M from the stiffness solution; this closed form is
/// the independent check printed beside it. It is exact for a linear intensity
/// on any part of a span, and it refuses (returns null) rather than guess when
/// the beam is not the case it claims: two supports, one at each end, no
/// applied couple.
library;

import 'dart:math' as math;

import 'beam_model.dart';
import 'influence_painters.dart' show fmt;

class SectionForces {
  const SectionForces({
    required this.x,
    required this.reaction,
    required this.v,
    required this.m,
    required this.shearParts,
    required this.momentParts,
  });

  final double x;

  /// R_A, the reaction at the left end, upward positive.
  final double reaction;

  final double v;
  final double m;

  /// The subtracted terms, already formatted, for the substitution line.
  final List<String> shearParts;
  final List<String> momentParts;
}

/// Null when the model is not a simple beam on two end supports, or carries a
/// couple (a couple needs the free-body sign convention of its own).
SectionForces? sectionForcesAt(BeamModel model, double s) {
  if (model.supportCount != 2) return null;
  final sp = model.supportPositions;
  final L = model.length;
  if (sp.first.abs() > 1e-9 || (sp.last - L).abs() > 1e-9) return null;
  if (model.loads.any((l) => l.kind == LoadKind.moment)) return null;

  // R_A by taking moments about the right support.
  var sumP = 0.0; // total load
  var sumPx = 0.0; // its moment about x = 0
  for (final l in model.loads) {
    sumP += l.resultant;
    sumPx += l.resultant * l.resultantX;
  }
  final ra = (sumP * L - sumPx) / L;

  final x = s.clamp(0.0, L);
  var shearTerms = 0.0;
  var momentTerms = 0.0;
  final shearParts = <String>[];
  final momentParts = <String>[];

  for (final l in model.loads) {
    if (l.kind == LoadKind.point) {
      if (l.x1 < x - 1e-9) {
        shearTerms += l.p;
        momentTerms += l.p * (x - l.x1);
        shearParts.add('− ${fmt(l.p)}');
        momentParts.add('− ${fmt(l.p)}×(${fmt(x)} − ${fmt(l.x1)})');
      }
    } else if (l.kind == LoadKind.distributed) {
      final a = math.max(l.x1, 0.0);
      final b = math.min(l.x2, x);
      if (b > a + 1e-9) {
        final len = b - a;
        final wa = l.intensityAt(a, side: 1);
        final wb = l.intensityAt(b, side: -1);
        final mean = (wa + wb) / 2; // exact for a linear intensity
        final force = mean * len;
        // centroid of the trapezoid, measured from a
        final cg = (wa + wb).abs() < 1e-12
            ? a + len / 2
            : a + len * (wa + 2 * wb) / (3 * (wa + wb));
        shearTerms += force;
        momentTerms += force * (x - cg);
        shearParts.add('− ${fmt(mean)}×${fmt(len)}');
        momentParts.add('− ${fmt(force)}×(${fmt(x)} − ${fmt(cg)})');
      }
    }
  }

  return SectionForces(
    x: x,
    reaction: ra,
    v: ra - shearTerms,
    m: ra * x - momentTerms,
    shearParts: shearParts,
    momentParts: momentParts,
  );
}
