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
import 'moment_redistribution.dart';

/// The worst of the patterns, per span and over the supports.
class BeamPatternEnvelope {
  const BeamPatternEnvelope({
    required this.maxAbsMomentKNm,
    required this.maxHoggingKNm,
    required this.maxSaggingKNm,
    required this.maxShearAtFaceKN,
    required this.patternsSolved,
    required this.redistributedMaxAbsMomentKNm,
    required this.redistributedMaxHoggingKNm,
    required this.redistributedMaxSaggingKNm,
    this.redistributionNote,
    this.redistributionFraction = 0,
    this.redistributionCappedBySection = false,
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

  /// The same three maxima after each load case was redistributed before the
  /// envelope took its own: the design values, beside the elastic ones above.
  final double redistributedMaxAbsMomentKNm;
  final double redistributedMaxHoggingKNm;
  final double redistributedMaxSaggingKNm;

  /// What was applied, in one sentence, or null when there was nothing to
  /// redistribute (a single span has no interior support).
  final String? redistributionNote;

  /// The fraction applied, 0 when no redistribution happened.
  final double redistributionFraction;

  /// True when the section's ratio, not the default, set the fraction.
  final bool redistributionCappedBySection;

  /// The design moment: the redistributed one when it exists, because that is
  /// the set the reinforcement is sized on, and the elastic one only when there
  /// was nothing to redistribute.
  double get designAbsMomentKNm => redistributionNote == null
      ? maxAbsMomentKNm
      : redistributedMaxAbsMomentKNm;

  /// The design hogging, on the same rule.
  double get designHoggingKNm =>
      redistributionNote == null ? maxHoggingKNm : redistributedMaxHoggingKNm;

  /// The design sagging, on the same rule.
  double get designSaggingKNm =>
      redistributionNote == null ? maxSaggingKNm : redistributedMaxSaggingKNm;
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
  // The sheet's ten percent, a conservative choice inside the code's twenty
  // (p.4-7). The section's own ceiling is not computed anywhere yet; see the
  // note in moment_redistribution.dart.
  double requestedRedistribution = 0.10,
  double permittedRedistribution = 0.10,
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

  // The redistributed envelope is built the same way, one load case at a time.
  // Redistribution acts on the moments of a case; taking a maximum first and
  // redistributing that would be distributing a number that is not a case.
  var rdAbs = 0.0;
  var rdHog = 0.0;
  var rdSag = 0.0;
  String? rdNote;
  var rdFraction = 0.0;
  var rdCapped = false;

  void addCase(ContinuousBeamResult caseResult) {
    final n = lengthsM.length;
    final supports = [
      for (var s = 0; s <= n; s++) caseResult.supportMoments[s].abs(),
    ];
    final spans = [
      for (var i = 0; i < n; i++) caseResult.spanResults[i].maxSagging.abs(),
    ];
    final rd = redistributeMoments(
      supportMoments: supports,
      spanMoments: spans,
      requestedFraction: requestedRedistribution,
      permittedFraction: permittedRedistribution,
    );
    if (rd == null) return;
    rdNote = rd.note;
    rdFraction = rd.appliedFraction;
    rdCapped = rd.cappedBySection;
    for (final m in rd.supportMoments) {
      if (m > rdAbs) rdAbs = m;
      if (-m < rdHog) rdHog = -m;
    }
    for (final m in rd.spanMoments) {
      if (m > rdSag) rdSag = m;
      if (m > rdAbs) rdAbs = m;
    }
  }

  addCase(dead);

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
    // The same case, redistributed: built from the summed moments, not from the
    // two runs separately.
    final combined = ContinuousBeamResult(
      [
        for (var i = 0; i < lengthsM.length; i++)
          BeamSpan(
            lengthM: lengthsM[i],
            wKnm: wDeadKnm[i] + (p[i] ? wLiveKnm[i] : 0.0),
          ),
      ],
      [
        for (var s = 0; s <= lengthsM.length; s++)
          dead.supportMoments[s] + live.supportMoments[s],
      ],
      [
        for (var s = 0; s <= lengthsM.length; s++)
          dead.reactions[s] + live.reactions[s],
      ],
      [
        for (var i = 0; i < lengthsM.length; i++)
          BeamSpanResult(
            dead.spanResults[i].span,
            dead.spanResults[i].leftMoment + live.spanResults[i].leftMoment,
            dead.spanResults[i].rightMoment + live.spanResults[i].rightMoment,
            const [],
            dead.spanResults[i].leftReaction + live.spanResults[i].leftReaction,
            dead.spanResults[i].rightReaction +
                live.spanResults[i].rightReaction,
            dead.spanResults[i].maxSagging + live.spanResults[i].maxSagging,
            dead.spanResults[i].maxHogging + live.spanResults[i].maxHogging,
          ),
      ],
    );
    addCase(combined);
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
    redistributedMaxAbsMomentKNm: rdNote == null ? maxAbs : rdAbs,
    redistributedMaxHoggingKNm: rdNote == null ? maxHog : rdHog,
    redistributedMaxSaggingKNm: rdNote == null ? maxSag : rdSag,
    redistributionNote: lengthsM.length < 2 ? null : rdNote,
    redistributionFraction: lengthsM.length < 2 ? 0 : rdFraction,
    redistributionCappedBySection: lengthsM.length < 2 ? false : rdCapped,
  );
}
