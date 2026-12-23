// Slab thickness: a code path with its conditions tested, not a formula applied
// everywhere.
//
// PENDING: which sub-clause owns Eq 4-82 is not confirmed. This file has it as
// cl. 4-3-1-3-2, p 4-66; the survey of the print reads 4-3-1-3-2 at p. 4-62 as
// Eq [4-73], the creep factor, so one of the two numbers is wrong. The equation
// number, the page and the table are the parts to lean on until the page is
// read; do not treat the sub-clause as verified.
//
// The two-way slab expression t = a(0.85 + fy/1600) / (15 + 25/(b/a) + 10 beta_p)
// is Eq 4-82, p 4-66, and it comes with conditions. Where
// they hold, the app uses it. Where one of them fails, it falls back to the
// span/depth ratios of 6-2-1-3-2 - a/35, a/40, a/45 by support condition - and
// says which condition failed. A slab that used the short formula outside its
// conditions would be a slab sized by a law that does not apply to it, and
// nothing on the sheet would show it.
//
// Two of the six conditions cannot be derived from the model: whether the
// building is ordinary with uniformly distributed loads and no heavy loads, and
// whether the non-structural elements tolerate deflection. Those are declared by
// the engineer, and the row says they are declared. The sixth, the slab and beam
// stiffness conditions of 6-2-1-2-1 and 6-2-1-2-2, has no limit in our copy of
// those pages yet, so it is reported as unchecked rather than assumed, and a
// pass on it is provisional.
//
// Pure Dart: no Flutter, no file.
library;

/// Where the thickness came from.
enum SlabThicknessRoute {
  /// Eq 4-82 with its conditions standing.
  codeEquation,

  /// The span/depth ratios of 6-2-1-3-2, because a condition failed.
  spanDepth,
}

class SlabThickness {
  const SlabThickness({
    required this.requiredMm,
    required this.route,
    required this.failedCondition,
    required this.conditionsMet,
    required this.stiffnessChecked,
    this.equationFloorMm,
    this.floorGoverns = false,
    this.ratioMm,
    this.skipDeflectionAvailable = false,
  });

  /// The thickness the route requires, before rounding up to a buildable size.
  final double requiredMm;

  final SlabThicknessRoute route;

  /// The condition that sent the design to the fallback, or null when the code
  /// equation was used.
  final String? failedCondition;

  /// The conditions that were evaluated, with what each one held against.
  final List<SlabCondition> conditionsMet;

  /// False when 6-2-1-2-1 and 6-2-1-2-2 have not been read, which makes a pass
  /// on the code equation provisional.
  final bool stiffnessChecked;

  /// On the span/depth route, the value Eq 4-82 would give this panel's short
  /// span. The fallback is never allowed to come out under it: a panel that
  /// fails a condition of the equation is still a panel, and a ratio that sizes
  /// it thinner than the equation would is a thinner slab than the code's own
  /// expression asks for.
  final double? equationFloorMm;

  /// Whether Eq 4-82 can stand in for the deflection calculation for this
  /// panel. It is a permission, not a minimum: where its conditions fail the
  /// calculation is the only thing that closes the panel, and the equation's
  /// value is a figure the engineer may look at, not a thickness the app may
  /// design to.
  final bool skipDeflectionAvailable;

  /// True when the span/depth minimum governed the thickness: on the fallback
  /// route that means the ratio came out under [equationFloorMm], and on the
  /// equation route it means the ratio floor came out over the equation's own
  /// value. Either way the row says which of the two set the number.
  final bool floorGoverns;

  /// The unfloored span/depth result, when that route was taken.
  final double? ratioMm;

  /// True only when every one of the clause's five conditions passes. An
  /// unknown condition is not a pass: it is a condition nobody has settled.
  bool get clauseApplies =>
      conditionsMet.every((c) => c.result == ConditionResult.pass);

  /// The five conditions, each with its verdict and what it was held against,
  /// for a screen that has to show why the clause does or does not apply.
  List<String> conditionLines() => [
    for (final c in conditionsMet)
      '${switch (c.result) {
        ConditionResult.pass => 'PASS',
        ConditionResult.fail => 'FAIL',
        ConditionResult.unknown => 'UNKNOWN',
      }}  ${c.name}  (${c.against})',
  ];

  bool get provisional =>
      route == SlabThicknessRoute.codeEquation && !stiffnessChecked;

  String get clauseRef =>
      route == SlabThicknessRoute.codeEquation ? '4-3-1-3-2' : '6-2-1-3-2';

  String get clausePage =>
      route == SlabThicknessRoute.codeEquation ? '4-66' : '6-7, 6-8';

  /// What set the number, in one line, for a row that has to say where a
  /// requirement came from. The report used to call this "his own solid-slab
  /// expression", which was true of the sheet and not of the app: the app's
  /// thickness is Eq 4-82 with the span/depth minimum under it.
  String get basis => route == SlabThicknessRoute.codeEquation
      ? (floorGoverns
            ? 'the span/depth minimum, cl. 6-2-1-3-2, which holds بأية حال; '
                  'Eq 4-82 asks less'
            : 'Eq 4-82, cl. 4-3-1-3-2, its five readable conditions standing')
      : 'the span/depth ratio, cl. 6-2-1-3-2';

  /// What the row says, with the clause and, when it applies, the condition that
  /// did not hold.
  String rowText() {
    final t = requiredMm.toStringAsFixed(0);
    if (route == SlabThicknessRoute.codeEquation) {
      final tail = stiffnessChecked
          ? ''
          : ' Provisional: the stiffness conditions of 6-2-1-2-1 and 6-2-1-2-2 '
                'are not read on our copy, so they are unchecked, not satisfied.';
      final floor = floorGoverns
          ? ' The span/depth minimum governs: Eq 4-82 gives '
                '${(equationFloorMm ?? 0).toStringAsFixed(1)} mm on this short '
                'span, and the clause requires $t mm بأية حال.'
          : '';
      return 't = $t mm by Eq 4-82 (cl. $clauseRef, p $clausePage), its five '
          'readable conditions standing.$floor$tail';
    }
    final floor = floorGoverns
        ? ' The ratio came out at ${(ratioMm ?? 0).toStringAsFixed(1)} mm, under '
              'the ${equationFloorMm!.toStringAsFixed(1)} mm Eq 4-82 gives this '
              'short span, so the equation value governs: one of the two routes '
              'is sizing this panel wrongly and the case is recorded.'
        : '';
    return 't = $t mm by the span/depth ratio (cl. $clauseRef, p $clausePage): '
        '$failedCondition did not hold, so Eq 4-82 does not apply.$floor';
  }
}

/// What a condition of the clause came out as. [unknown] is not [pass]: a
/// condition the screen cannot settle is a condition nobody has checked, and
/// the clause is not in force until it is.
enum ConditionResult { pass, fail, unknown }

class SlabCondition {
  const SlabCondition(this.name, this.result, this.against);
  final String name;
  final ConditionResult result;

  bool get holds => result == ConditionResult.pass;

  /// What it was held against, so the reader can check it.
  final String against;
}

/// The span/depth ratio of 6-2-1-3-2 by support condition: simply supported,
/// one end continuous, both ends continuous.
const List<double> kSpanDepthDivisor = [35, 40, 45];

/// The span/depth ratio for a one-way slab, cl. 6-2-1-2-2, p. 6-4: L/30 simply
/// supported, L/35 continuous one end, L/40 continuous both ends. A different
/// clause and a different symbol from the two-way ratios above: L is the
/// effective span, and a is the effective short span.
const List<double> kOneWaySpanDepthDivisor = [30, 35, 40];

/// The absolute minimum of cl. 6-2-1-2-2, p. 6-4: 80 mm for a slab cast in
/// place under static loads, 120 mm under dynamic or moving loads.
const double kMinThicknessStaticMm = 80;
const double kMinThicknessDynamicMm = 120;

/// The minimum thickness of a one-way slab: the larger of its span/depth ratio
/// and the absolute minimum for its loading.
double oneWayMinThicknessMm({
  required double spanMm,
  required int continuity,
  bool dynamicLoads = false,
}) {
  final byRatio = spanMm / kOneWaySpanDepthDivisor[continuity.clamp(0, 2)];
  final absolute = dynamicLoads
      ? kMinThicknessDynamicMm
      : kMinThicknessStaticMm;
  return byRatio < absolute ? absolute : byRatio;
}

/// The thickness for one panel, by the route its conditions allow.
///
/// [shortMm] and [longMm] are the clear spans in millimetres, [liveKnm2] the
/// live load, [fy] the steel strength, [betaP] the panel factor from Eq 4-82,
/// [shortContinuity] 0 simply supported, 1 one end, 2 both ends, and the two
/// declared flags are the engineer's own statements about use and finishes.
SlabThickness slabThickness({
  required double shortMm,
  required double longMm,
  required double liveKnm2,
  required double fy,
  required double betaP,
  required int shortContinuity,
  required bool ordinaryUse,
  required bool finishesTolerate,
  bool stiffnessChecked = false,
}) {
  final s = shortMm / 1000;
  final l = longMm / 1000;
  final ratio = l / s;

  final conditions = <SlabCondition>[
    SlabCondition(
      // The page says «بحور أقل من ٦ متر» - less than six, with no "or equal":
      // a 6.00 m bay is outside the clause, so the comparison is strict.
      'spans less than 6 m',
      (s < 6 && l < 6) ? ConditionResult.pass : ConditionResult.fail,
      'short ${s.toStringAsFixed(2)} m, long ${l.toStringAsFixed(2)} m',
    ),
    SlabCondition(
      'loads uniformly distributed, ordinary building, no heavy load',
      ordinaryUse ? ConditionResult.pass : ConditionResult.fail,
      ordinaryUse ? 'declared by the engineer' : 'declared not',
    ),
    SlabCondition(
      'live load not more than 5 kN/m2',
      liveKnm2 <= 5 ? ConditionResult.pass : ConditionResult.fail,
      '${liveKnm2.toStringAsFixed(1)} kN/m2',
    ),
    SlabCondition(
      'non-structural elements tolerate deflection',
      finishesTolerate ? ConditionResult.pass : ConditionResult.fail,
      finishesTolerate ? 'declared by the engineer' : 'declared not',
    ),
    // The fifth is the thickness itself: at least 100 mm or Eq 4-82, whichever
    // is greater. It is settled below, once a thickness has been chosen.
    const SlabCondition(
      'thickness at least 100 mm or Eq 4-82, whichever is greater',
      ConditionResult.unknown,
      'checked against the thickness chosen',
    ),
  ];

  final eq = shortMm * (0.85 + fy / 1600) / (15 + 25 / ratio + 10 * betaP);
  final equationValue = eq < 100 ? 100.0 : eq;

  // The span/depth minimum is a floor in any case: 6-2-1-2-2 item 2 and
  // 6-2-1-3-2 both print «بأية حال», and Eq 4-82 is a permission to skip the
  // deflection calculation, not a licence to go under that floor. It used to be
  // applied on the fallback route only, so a panel whose conditions held was
  // sized by the equation alone and could come out under a/35 with nothing on
  // the row saying so.
  final ratioMm = shortMm / kSpanDepthDivisor[shortContinuity.clamp(0, 2)];
  final ratioFloorMm = ratioMm < kMinThicknessStaticMm
      ? kMinThicknessStaticMm
      : ratioMm;

  final firstFailure = conditions
      .where((c) => c.result == ConditionResult.fail)
      .firstOrNull;
  if (firstFailure != null) {
    // cl. 6-2-1-3-2 gives t_min = a/35, a/40, a/45 by support condition, with a
    // the effective short span, and the page requires it «بأية حال».
    conditions[4] = SlabCondition(
      conditions[4].name,
      ratioFloorMm >= 100 ? ConditionResult.pass : ConditionResult.fail,
      '${ratioFloorMm.toStringAsFixed(1)} mm against 100 mm',
    );
    return SlabThickness(
      requiredMm: ratioFloorMm,
      route: SlabThicknessRoute.spanDepth,
      failedCondition: '${firstFailure.name} (${firstFailure.against})',
      conditionsMet: conditions,
      stiffnessChecked: false,
      equationFloorMm: equationValue,
      // The equation's value is not available as a permission here, so it
      // does not govern the thickness. It is carried for the screen to show.
      floorGoverns: false,
      ratioMm: ratioMm,
      skipDeflectionAvailable: false,
    );
  }

  // Both routes stand: the equation sets the thickness it can justify, and the
  // span/depth minimum of the clause still holds under it.
  final floorGoverns = ratioFloorMm > equationValue + 1e-9;
  conditions[4] = SlabCondition(
    conditions[4].name,
    equationValue >= 100 ? ConditionResult.pass : ConditionResult.fail,
    '${equationValue.toStringAsFixed(1)} mm against 100 mm',
  );
  return SlabThickness(
    requiredMm: floorGoverns ? ratioFloorMm : equationValue,
    skipDeflectionAvailable: true,
    route: SlabThicknessRoute.codeEquation,
    failedCondition: null,
    conditionsMet: conditions,
    stiffnessChecked: stiffnessChecked,
    equationFloorMm: equationValue,
    floorGoverns: floorGoverns,
    ratioMm: ratioMm,
  );
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
