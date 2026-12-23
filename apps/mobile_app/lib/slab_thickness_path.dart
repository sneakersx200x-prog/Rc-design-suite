// Slab thickness: a code path with its conditions tested, not a formula applied
// everywhere.
//
// The two-way slab expression t = a(0.85 + fy/1600) / (15 + 25/(b/a) + 10 beta_p)
// is Eq 4-82 in clause 4-3-1-3-2, p 4-66, and it comes with conditions. Where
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

  /// True when the span/depth ratio came out under [equationFloorMm] and the
  /// floor governed. The case is recorded rather than passed over: it means one
  /// of the two routes is sizing this panel wrongly, and the row says so.
  final bool floorGoverns;

  /// The unfloored span/depth result, when that route was taken.
  final double? ratioMm;

  bool get provisional =>
      route == SlabThicknessRoute.codeEquation && !stiffnessChecked;

  String get clauseRef =>
      route == SlabThicknessRoute.codeEquation ? '4-3-1-3-2' : '6-2-1-3-2';

  String get clausePage =>
      route == SlabThicknessRoute.codeEquation ? '4-66' : '';

  /// What the row says, with the clause and, when it applies, the condition that
  /// did not hold.
  String rowText() {
    final t = requiredMm.toStringAsFixed(0);
    if (route == SlabThicknessRoute.codeEquation) {
      final tail = stiffnessChecked
          ? ''
          : ' Provisional: the stiffness conditions of 6-2-1-2-1 and 6-2-1-2-2 '
                'are not read on our copy, so they are unchecked, not satisfied.';
      return 't = $t mm by Eq 4-82 (cl. $clauseRef, p $clausePage), its five '
          'readable conditions standing.$tail';
    }
    final floor = floorGoverns
        ? ' The ratio came out at ${(ratioMm ?? 0).toStringAsFixed(1)} mm, under '
              'the ${equationFloorMm!.toStringAsFixed(1)} mm Eq 4-82 gives this '
              'short span, so the equation value governs: one of the two routes '
              'is sizing this panel wrongly and the case is recorded.'
        : '';
    return 't = $t mm by the span/depth ratio (cl. $clauseRef): '
        '$failedCondition did not hold, so Eq 4-82 does not apply.$floor';
  }
}

class SlabCondition {
  const SlabCondition(this.name, this.holds, this.against);
  final String name;
  final bool holds;

  /// What it was held against, so the reader can check it.
  final String against;
}

/// The span/depth ratio of 6-2-1-3-2 by support condition: simply supported,
/// one end continuous, both ends continuous.
const List<double> kSpanDepthDivisor = [35, 40, 45];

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
      s < 6 && l < 6,
      'short ${s.toStringAsFixed(2)} m, long ${l.toStringAsFixed(2)} m',
    ),
    SlabCondition(
      'live load not more than 5 kN/m2',
      liveKnm2 <= 5,
      '${liveKnm2.toStringAsFixed(1)} kN/m2',
    ),
    SlabCondition(
      'ordinary building, uniformly distributed, no heavy load',
      ordinaryUse,
      ordinaryUse ? 'declared' : 'declared not',
    ),
    SlabCondition(
      'non-structural elements tolerate deflection',
      finishesTolerate,
      finishesTolerate ? 'declared' : 'declared not',
    ),
  ];

  final eq = shortMm * (0.85 + fy / 1600) / (15 + 25 / ratio + 10 * betaP);
  final equationValue = eq < 100 ? 100.0 : eq;

  final firstFailure = conditions.where((c) => !c.holds).firstOrNull;
  if (firstFailure != null) {
    final divisor = kSpanDepthDivisor[shortContinuity.clamp(0, 2)];
    // The ratio is taken on the long span. A 5 by 6 m panel is not a square
    // panel: it bends most over the span it crosses furthest, and judging it on
    // the short span would size it for a bending it does not do.
    final byRatio = longMm / divisor;
    // ... and it is never allowed under what Eq 4-82 would give the same short
    // span. A panel outside the equation's conditions is not thereby a panel
    // the equation would size thicker than the ratio does.
    final floorGoverns = byRatio < equationValue;
    return SlabThickness(
      requiredMm: floorGoverns ? equationValue : byRatio,
      route: SlabThicknessRoute.spanDepth,
      failedCondition: '${firstFailure.name} (${firstFailure.against})',
      conditionsMet: conditions,
      stiffnessChecked: false,
      equationFloorMm: equationValue,
      floorGoverns: floorGoverns,
      ratioMm: byRatio,
    );
  }

  return SlabThickness(
    requiredMm: equationValue,
    route: SlabThicknessRoute.codeEquation,
    failedCondition: null,
    conditionsMet: conditions,
    stiffnessChecked: stiffnessChecked,
  );
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
