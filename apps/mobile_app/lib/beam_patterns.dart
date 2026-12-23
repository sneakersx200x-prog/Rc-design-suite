// Live-load patterning for a continuous beam.
//
// A continuous beam is not worst-loaded by putting every span's live load on at
// once. The maximum sagging in a span comes from loading that span and leaving
// its neighbours light, and the maximum hogging over a support comes from
// loading the two spans either side of it. His own workbook does this since
// R10 (he asked for live-load patterning on 23 November) and envelopes every
// live/no-live pattern; this is the same idea, on our own solver.
//
// Because the analysis is linear, the dead load is solved once and each live
// pattern is added to it, so a beam of n spans costs n + 3 solves at most.
//
// Pure Dart: no Flutter, no file.

import 'continuous_beam.dart';

/// The worst of the patterns, per span and over the supports.
class BeamPatternEnvelope {
  const BeamPatternEnvelope({
    required this.maxAbsMomentKNm,
    required this.maxHoggingKNm,
    required this.maxSaggingKNm,
    required this.maxShearAtFaceKN,
    required this.patternsSolved,
  });

  /// The largest moment anywhere in the beam, sagging or hogging, as an
  /// absolute value: what the section is designed for.
  final double maxAbsMomentKNm;

  /// The largest hogging, negative, at any support.
  final double maxHoggingKNm;

  /// The largest sagging in any span.
  final double maxSaggingKNm;

  /// The largest shear arriving at the face of a column, from one side.
  final double maxShearAtFaceKN;

  /// How many live patterns were solved, so the screen can say the envelope is
  /// a real one and not a single case.
  final int patternsSolved;
}

/// The live patterns: all spans, the odd spans, the even spans, and each span
/// on its own. For the span counts a building beam has, this covers the maxima
/// of both the sagging in every span and the hogging over every support.
List<List<bool>> livePatterns(int spanCount) {
  final out = <List<bool>>[];
  out.add(List<bool>.filled(spanCount, true));
  out.add([for (var i = 0; i < spanCount; i++) i.isEven]);
  out.add([for (var i = 0; i < spanCount; i++) i.isOdd]);
  for (var i = 0; i < spanCount; i++) {
    out.add([for (var k = 0; k < spanCount; k++) k == i]);
  }
  return out;
}

/// The envelope of dead plus every live pattern.
BeamPatternEnvelope envelopeBeam({
  required List<double> lengthsM,
  required List<double> wDeadKnm,
  required List<double> wLiveKnm,
  required double columnWidthM,
}) {
  ContinuousBeamResult solve(List<double> w) => ContinuousBeam([
    for (var i = 0; i < lengthsM.length; i++)
      BeamSpan(lengthM: lengthsM[i], wKnm: w[i]),
  ]).solve();

  final dead = solve(wDeadKnm);

  var maxAbs = dead.designMoment;
  var maxHog = dead.maxHogging;
  var maxSag = dead.maxSagging;
  var maxShear = dead.designShearAtFace(columnWidthM);

  final patterns = livePatterns(lengthsM.length);
  for (final p in patterns) {
    final live = solve([
      for (var i = 0; i < lengthsM.length; i++) p[i] ? wLiveKnm[i] : 0.0,
    ]);
    for (var s = 0; s <= lengthsM.length; s++) {
      final m = dead.supportMoments[s] + live.supportMoments[s];
      if (m.abs() > maxAbs) maxAbs = m.abs();
      if (m < maxHog) maxHog = m;
    }
    for (var i = 0; i < lengthsM.length; i++) {
      final sag =
          dead.spanResults[i].maxSagging + live.spanResults[i].maxSagging;
      final hog =
          dead.spanResults[i].maxHogging + live.spanResults[i].maxHogging;
      if (sag > maxSag) maxSag = sag;
      if (hog < maxHog) maxHog = hog;
      if (sag.abs() > maxAbs) maxAbs = sag.abs();
      if (hog.abs() > maxAbs) maxAbs = hog.abs();
    }
    final shear =
        dead.designShearAtFace(columnWidthM) +
        live.designShearAtFace(columnWidthM);
    if (shear > maxShear) maxShear = shear;
  }

  return BeamPatternEnvelope(
    maxAbsMomentKNm: maxAbs,
    maxHoggingKNm: maxHog,
    maxSaggingKNm: maxSag,
    maxShearAtFaceKN: maxShear,
    patternsSolved: patterns.length + 1,
  );
}
