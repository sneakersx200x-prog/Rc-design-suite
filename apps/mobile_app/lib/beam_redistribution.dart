// The wrapper between the continuous-beam analysis and the redistribution.
//
// `continuous_beam.dart` solves the three-moment equation and returns the
// member's elastic moments. This file takes that result, hands the moments to
// `redistributeMoments`, and gives back the redistributed set. It does not solve
// anything and it does not touch the analysis: the elastic numbers stay exactly
// as the engine produced them, and the redistributed ones are a second set
// beside them, which is what lets a screen print both.

import 'continuous_beam.dart';
import 'moment_redistribution.dart';

/// The two sets of moments for one member, elastic and redistributed.
class BeamMoments {
  const BeamMoments({
    required this.elasticSupports,
    required this.elasticSpans,
    required this.redistributed,
  });

  /// What the analysis returned, first support to last.
  final List<double> elasticSupports;

  /// The sagging peak of each span, left to right.
  final List<double> elasticSpans;

  /// The same two sets after redistribution, or null when the elastic set did
  /// not describe one member and the wrapper refused to pair it.
  final RedistributedMoments? redistributed;

  bool get applied => redistributed != null;
}

/// Wrap one solved member.
///
/// [requestedFraction] is the sheet's ten percent by default;
/// [permittedFraction] is the code's ceiling from the section's ratio (p.4-7)
/// and can only lower it. Both are passed through untouched, so this function
/// cannot invent a fraction of its own.
BeamMoments wrapForRedistribution(
  ContinuousBeamResult result, {
  double requestedFraction = 0.10,
  double permittedFraction = 0.10,
}) {
  // The engine carries hogging with its own sign at the supports; the
  // redistribution works on magnitudes and the sign is put back on the way out.
  final supports = result.supportMoments.map((m) => m.abs()).toList();
  final spans = result.spanResults.map((r) => r.maxSagging.abs()).toList();
  return BeamMoments(
    elasticSupports: List<double>.from(result.supportMoments),
    elasticSpans: List<double>.from(
      result.spanResults.map((r) => r.maxSagging),
    ),
    redistributed: redistributeMoments(
      supportMoments: supports,
      spanMoments: spans,
      requestedFraction: requestedFraction,
      permittedFraction: permittedFraction,
    ),
  );
}
