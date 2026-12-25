// The load combinations - ECP 203/2025, clause 3-2-1-1 branch (b), pp.3-2 to
// 3-4, equations (3-1) to (3-14).
//
// The module takes cases, not elements. A case is a name, a type, a map of
// effect values and a completeness flag; its shape is case_contract.dart, which
// is the written contract between this consumer and every producer
// (docs/case-contract.md). A gravity model, the seismic module's storey actions
// and the wind module's storey actions all arrive in that one shape and none of
// them has to know about the others.
//
// Three rules of the clause are enforced in code, not in a comment:
//   * wind and earthquake are never in one combination - the clause forbids
//     it, so the two families are produced side by side and the envelope takes
//     the larger;
//   * U is not allowed below (3-1), 1.40 D + 1.60 L, however right the
//     combination's own arithmetic is;
//   * alpha is asked. It is the same building-use answer that gives psi_EI in
//     table 8-7 p.134, and a default of 0.25 on a hospital halves the live
//     load in every seismic combination.
//
// Mapping a module's output onto a case is the caller's job and it is one line
// each. The seismic module's storey force F_i arrives as
//   LoadCase(name: 'S', type: LoadCaseType.seismic,
//            effects: {'Vx': f.designForceKN, 'My': f.overturningKNm})
// and a wind module's storey force is the same shape with type wind - neither
// module has to know this file exists, and this file knows neither of them.
//
// Pure Dart: no Flutter import, so it runs and is tested on its own.

import 'case_contract.dart';
import 'seismic_engine.dart' show BuildingUse, SeismicActions;

// The case shape lives in case_contract.dart. It is re-exported so a caller
// that imports this file keeps seeing the types it already used.
export 'case_contract.dart';

/// One equation of the clause, with its factors by case type.
class DesignCombination {
  const DesignCombination({
    required this.id,
    required this.label,
    required this.factors,
    required this.ultimate,
    this.needsLiveBelowThreeQuartersOfDead = false,
    this.isFloor = false,
    this.isTankLiquid = false,
  });

  /// The equation's number as the print gives it: 3-1, 3-5, 3-13-c.
  final String id;
  final String label;

  /// Case type to factor. A type absent here never enters this combination.
  final Map<LoadCaseType, double> factors;
  final bool ultimate;

  /// (3-2) applies only where the live load is at most 75% of the dead load.
  final bool needsLiveBelowThreeQuartersOfDead;

  /// (3-11) is a floor on (3-10), not a combination of its own.
  final bool isFloor;

  /// (3-3) takes 1.40 E instead of 1.60 E for liquid confined in a tank.
  final bool isTankLiquid;

  Set<LoadCaseType> get types => factors.keys.toSet();

  @override
  String toString() => '$id: $label';
}

/// One combination's value for one effect.
class CombinationValue {
  const CombinationValue({
    required this.effect,
    required this.value,
    required this.combinationId,
    required this.floorGoverns,
  });

  final String effect;
  final double value;

  /// The equation that produced the governing value. An envelope without its
  /// source is a blind number.
  final String combinationId;

  /// True where the (3-1) floor raised this combination's own value.
  final bool floorGoverns;
}

/// One combination, evaluated on the cases that were supplied.
class CombinationResult {
  const CombinationResult({
    required this.combination,
    required this.values,
    required this.floorGoverns,
    this.cases = const {},
  });

  final DesignCombination combination;

  /// Which case of each type this combination used, so a result built on the
  /// wind along x is never read as the one along y.
  final Map<LoadCaseType, String> cases;

  /// The equation and the cases it used, as the report prints them.
  String get label => cases.isEmpty
      ? combination.id
      : '${combination.id} [${cases.values.join(", ")}]';

  /// Effect key to the combination's value.
  final Map<String, double> values;

  /// True where (3-1) was above this combination and replaced it.
  final bool floorGoverns;
}

/// Why a combination was not produced. A combination that silently disappears
/// is worse than one that fails: the design then carries a case nobody saw.
class CombinationGate {
  const CombinationGate({
    required this.clause,
    required this.page,
    required this.message,
    this.codeRefusal = false,
  });

  final String clause;
  final String page;
  final String message;
  final bool codeRefusal;

  @override
  String toString() => '[$clause $page] $message';
}

/// The envelope over every combination that was produced.
class CombinationReport {
  const CombinationReport({
    required this.results,
    required this.envelopeMax,
    required this.envelopeMin,
    required this.gates,
    required this.notes,
    required this.effects,
  });

  final List<CombinationResult> results;

  /// Per effect, the largest value and the combination that produced it.
  final Map<String, CombinationValue> envelopeMax;

  /// Per effect, the smallest value - uplift, tension and the 0.90 D cases
  /// live here, and a design on the maximum alone misses them.
  final Map<String, CombinationValue> envelopeMin;
  final List<CombinationGate> gates;
  final List<String> notes;
  final List<String> effects;

  bool get complete => gates.isEmpty;
}

/// The clause's equations and the run that applies them.
class LoadCombinations {
  const LoadCombinations._();

  static const String clause = '3-2-1-1';
  static const String page = 'pp.3-2 to 3-4';

  /// (3-1) to (3-12), ultimate limit state. alpha is the live-load factor of
  /// (3-5); null means the building use was not answered, and the seismic and
  /// thermal families that need it are not produced.
  static List<DesignCombination> ultimate({required double? alpha}) => [
    const DesignCombination(
      id: '3-1',
      label: 'U = 1.40 D + 1.60 L',
      factors: {LoadCaseType.dead: 1.40, LoadCaseType.live: 1.60},
      ultimate: true,
    ),
    const DesignCombination(
      id: '3-2',
      label: 'U = 1.50 (D + L) — لو L ≤ 75٪ من D',
      factors: {LoadCaseType.dead: 1.50, LoadCaseType.live: 1.50},
      ultimate: true,
      needsLiveBelowThreeQuartersOfDead: true,
    ),
    const DesignCombination(
      id: '3-3',
      label: 'U = 1.40 D + 1.60 (E + L)',
      factors: {
        LoadCaseType.dead: 1.40,
        LoadCaseType.live: 1.60,
        LoadCaseType.earthPressure: 1.60,
      },
      ultimate: true,
    ),
    const DesignCombination(
      id: '3-4',
      label: 'U = 0.80 (1.40 D + 1.60 L + 1.60 W)',
      factors: {
        LoadCaseType.dead: 1.12,
        LoadCaseType.live: 1.28,
        LoadCaseType.wind: 1.28,
      },
      ultimate: true,
    ),
    if (alpha != null)
      DesignCombination(
        id: '3-5',
        label: 'U = 1.12 D + α L + S — α = ${alpha.toStringAsFixed(2)}',
        factors: {
          LoadCaseType.dead: 1.12,
          LoadCaseType.live: alpha,
          LoadCaseType.seismic: 1.00,
        },
        ultimate: true,
      ),
    const DesignCombination(
      id: '3-6',
      label: 'U = 0.90 D — بديل (3-1) لما الدائم يزيد الثبات',
      factors: {LoadCaseType.dead: 0.90},
      ultimate: true,
    ),
    const DesignCombination(
      id: '3-7',
      label: 'U = 0.90 D + 1.60 E',
      factors: {LoadCaseType.dead: 0.90, LoadCaseType.earthPressure: 1.60},
      ultimate: true,
    ),
    const DesignCombination(
      id: '3-8',
      label: 'U = 0.90 D + 1.30 W',
      factors: {LoadCaseType.dead: 0.90, LoadCaseType.wind: 1.30},
      ultimate: true,
    ),
    if (alpha != null)
      const DesignCombination(
        id: '3-9',
        label: 'U = 0.90 D + S',
        factors: {LoadCaseType.dead: 0.90, LoadCaseType.seismic: 1.00},
        ultimate: true,
      ),
    const DesignCombination(
      id: '3-10',
      label: 'U = 0.80 (1.40 D + 1.60 L + 1.40 T)',
      factors: {
        LoadCaseType.dead: 1.12,
        LoadCaseType.live: 1.28,
        LoadCaseType.thermal: 1.12,
      },
      ultimate: true,
    ),
    const DesignCombination(
      id: '3-11',
      label: 'U ≥ 1.40 (D + T) — أرضية على (3-10)',
      factors: {LoadCaseType.dead: 1.40, LoadCaseType.thermal: 1.40},
      ultimate: true,
      isFloor: true,
    ),
    const DesignCombination(
      id: '3-12',
      label: 'U = 1.40 D + 1.60 L + 1.60 K',
      factors: {
        LoadCaseType.dead: 1.40,
        LoadCaseType.live: 1.60,
        LoadCaseType.dynamic: 1.60,
      },
      ultimate: true,
    ),
  ];

  /// (3-13-a) to (3-14-b), serviceability.
  static List<DesignCombination> service({required double? alpha}) => [
    const DesignCombination(
      id: '3-13-a',
      label: 'W = D + L',
      factors: {LoadCaseType.dead: 1.00, LoadCaseType.live: 1.00},
      ultimate: false,
    ),
    const DesignCombination(
      id: '3-13-b',
      label: 'W = D + L + W',
      factors: {
        LoadCaseType.dead: 1.00,
        LoadCaseType.live: 1.00,
        LoadCaseType.wind: 1.00,
      },
      ultimate: false,
    ),
    if (alpha != null)
      DesignCombination(
        id: '3-13-c',
        label:
            'W = D + αL/1.20 + S/1.40 — α = ${alpha.toStringAsFixed(2)} '
            '(الزلزالي ÷ 1.40: 8-1-1-أ ص.108)',
        factors: {
          LoadCaseType.dead: 1.00,
          LoadCaseType.live: alpha / 1.20,
          LoadCaseType.seismic: 1.0 / 1.40,
        },
        ultimate: false,
      ),
    const DesignCombination(
      id: '3-14-a',
      label: 'W = 0.90 D',
      factors: {LoadCaseType.dead: 0.90},
      ultimate: false,
    ),
    const DesignCombination(
      id: '3-14-b',
      label: 'W = 0.90 D + W',
      factors: {LoadCaseType.dead: 0.90, LoadCaseType.wind: 1.00},
      ultimate: false,
    ),
  ];
}

/// Apply the clause to the cases that were supplied.
///
/// A combination is produced only when every case type it names is present: a
/// wind combination with no wind case is not a zero, it is a combination
/// nobody asked for. The two families that the clause keeps apart - wind and
/// earthquake - are produced side by side, and the envelope takes the larger,
/// because that is the clause's rule and not a choice.
CombinationReport runCombinations({
  required List<LoadCase> cases,
  required BuildingUse? use,
  double? deadTotalKN,
  double? liveTotalKN,
  bool tankLiquid = false,
  bool includeServiceability = true,
}) {
  final gates = <CombinationGate>[];
  final notes = <String>[];
  // One case per type, unless the cases of that type are alternatives. A dead
  // load split over two cases would add, and adding it would double the load;
  // wind along x and wind along y never act together, so the consumer
  // enumerates those and sums nothing.
  final byType = <LoadCaseType, List<LoadCase>>{};
  for (final c in cases) {
    // The contract's first obligation on this side: an incomplete case never
    // enters an envelope. It is named, with the producer's own reason, and the
    // combinations that need it are not produced.
    final violations = caseContractViolations(c);
    for (final v in violations) {
      gates.add(
        CombinationGate(
          clause: LoadCombinations.clause,
          page: LoadCombinations.page,
          message: v,
        ),
      );
    }
    if (!c.complete) {
      gates.add(
        CombinationGate(
          clause: LoadCombinations.clause,
          page: LoadCombinations.page,
          message:
              'الحالة «${c.name}» ناقصة: ${c.reason ?? "من غير سبب"}. '
              'مابتتدخلش أي تركيبة، والتركيبات اللي محتاجاها مش هتتحسب.',
        ),
      );
      continue;
    }
    byType.putIfAbsent(c.type, () => <LoadCase>[]).add(c);
  }

  // A type with more than one case is allowed only when every one of them says
  // it is an alternative. A mixed pair - one marked, one not - is neither a sum
  // nor a set of alternatives, so the type is dropped with the reason.
  final ambiguous = <LoadCaseType>[];
  byType.forEach((type, list) {
    if (list.length > 1 && list.any((c) => !c.alternative)) {
      ambiguous.add(type);
      gates.add(
        CombinationGate(
          clause: LoadCombinations.clause,
          page: LoadCombinations.page,
          message:
              'أكثر من حالة من نوع ${type.symbol}: '
              '«${list.map((c) => c.name).join("» و«")}». '
              'التركيبة بتاخد حالة واحدة لكل نوع، ومش واضح أي واحدة — '
              'لو الحالات بديلة لازم كلها تتعلّم alternative.',
        ),
      );
    }
  });
  for (final t in ambiguous) {
    byType.remove(t);
  }

  if (!byType.containsKey(LoadCaseType.dead)) {
    gates.add(
      const CombinationGate(
        clause: LoadCombinations.clause,
        page: LoadCombinations.page,
        message: 'مفيش حالة أحمال دائمة (D) — كل معادلات البند فيها D.',
      ),
    );
  }

  final alpha = use == null ? null : SeismicActions.alphaFactor(use);
  if (use == null && byType.containsKey(LoadCaseType.seismic)) {
    gates.add(
      const CombinationGate(
        clause: '3-2-1-1',
        page: 'pp.3-2 to 3-4',
        message:
            'في حالة زلزالية بس نوع المنشأ مش مدخل، فـα مش معروف. '
            'α = ٠٫٢٥ سكني · ٠٫٥٠ عام · ١٫٠٠ أحمال طويلة (ص.٣-٣)، '
            'ومفيش قيمة افتراضية: مستشفى بـ٠٫٢٥ بياخد نص الحمل الحي.',
      ),
    );
  }
  if (use != null) {
    notes.add(
      'α = ${alpha!.toStringAsFixed(2)} من نوع المنشأ (٢٠٣ ص.٣-٣) — '
      'ونفس الإجابة بتغذي ψ_EI في جدول ٨-٧ ص.١٣٤، فالسؤال واحد.',
    );
  }

  final rules = [
    ...LoadCombinations.ultimate(alpha: alpha),
    if (includeServiceability) ...LoadCombinations.service(alpha: alpha),
  ];

  final effects = <String>{};
  for (final c in cases) {
    effects.addAll(c.effects.keys);
  }
  final effectList = effects.toList()..sort();

  // Every way of choosing one case per type. One assignment per type when
  // nothing is an alternative, which is the ordinary case and the one every
  // existing test exercises.
  var assignments = <Map<LoadCaseType, LoadCase>>[<LoadCaseType, LoadCase>{}];
  for (final entry in byType.entries) {
    final next = <Map<LoadCaseType, LoadCase>>[];
    for (final base in assignments) {
      for (final c in entry.value) {
        next.add({...base, entry.key: c});
      }
    }
    assignments = next;
  }
  final alternatives = byType.entries.where((e) => e.value.length > 1).toList();
  if (alternatives.isNotEmpty) {
    notes.add(
      '${alternatives.map((e) => "${e.key.symbol}: ${e.value.map((c) => c.name).join(" / ")}").join(" · ")} '
      '— حالات بديلة، مش مجموعة: كل اتجاه بياخد تركيباته لوحده، '
      'والظرف بيسجل الأعلى، ومفيش جمع بينهم.',
    );
  }

  final results = <CombinationResult>[];
  final skipped = <String>[];

  Map<String, double> evaluate(
    DesignCombination rule,
    Map<LoadCaseType, LoadCase> a,
  ) {
    final out = <String, double>{};
    for (final e in effectList) {
      var sum = 0.0;
      rule.factors.forEach((type, factor) {
        final c = a[type];
        if (c == null) return;
        sum += factor * (c.effects[e] ?? 0);
      });
      out[e] = sum;
    }
    return out;
  }

  bool eligible(DesignCombination rule, Map<LoadCaseType, LoadCase> a) {
    for (final t in rule.types) {
      if (!a.containsKey(t)) return false;
    }
    // (3-2), U = 1.50 (D + L), applies only where the live load is at most 75%
    // of the dead. Without the two totals the condition cannot be read, and the
    // combination is left out with a note: a combination that may not apply is
    // worse than one that is visibly missing.
    if (rule.needsLiveBelowThreeQuartersOfDead) {
      if (deadTotalKN == null || liveTotalKN == null) return false;
      if (deadTotalKN == 0) return false;
      if (liveTotalKN > 0.75 * deadTotalKN) return false;
    }
    return true;
  }

  Map<LoadCaseType, String> namesOf(Map<LoadCaseType, LoadCase> a) => {
    for (final e in a.entries) e.key: e.value.name,
  };

  List<CombinationResult> runAssignment(Map<LoadCaseType, LoadCase> a) {
    final out = <CombinationResult>[];
    // (3-11) is a floor on (3-10), never a combination of its own.
    final floors = <String, Map<String, double>>{};
    for (final rule in rules) {
      if (!eligible(rule, a)) {
        if (!skipped.contains(rule.id)) skipped.add(rule.id);
        continue;
      }
      final values = evaluate(rule, a);
      if (rule.isFloor) {
        floors[rule.id] = values;
        continue;
      }
      out.add(
        CombinationResult(
          combination: rule,
          values: values,
          floorGoverns: false,
          cases: namesOf(a),
        ),
      );
    }

    // (3-1)'s floor, in the clause's own words: "U is not allowed below the
    // value given by (3-1)". It applies to the maximum-load combinations, the
    // ones that carry the dead load at 1.12 or above. It does not apply to
    // (3-6) to (3-9): those are the alternatives the clause writes for the case
    // where the permanent load increases stability, and their 0.90 D is the
    // whole point of them - a floor of (3-1) would delete the equation.
    final base = out
        .where((r) => r.combination.id == '3-1')
        .map((r) => r.values)
        .firstOrNull;
    final floored = <CombinationResult>[];
    for (final r in out) {
      // (3-6) to (3-9) are the clause's alternatives for the case where the
      // permanent load increases stability - their 0.90 D is the point of them.
      // The floor belongs to the maximum-load combinations only; applying it
      // here would delete four equations of the clause. Do not "fix" this by
      // making the floor universal.
      final deadFactor = r.combination.factors[LoadCaseType.dead] ?? 0;
      if (!r.combination.ultimate ||
          r.combination.id == '3-1' ||
          base == null ||
          deadFactor < 1.0) {
        floored.add(r);
        continue;
      }
      var raised = false;
      final values = <String, double>{};
      for (final e in effectList) {
        final own = r.values[e] ?? 0;
        final floor = base[e] ?? 0;
        if (floor > own) {
          values[e] = floor;
          raised = true;
        } else {
          values[e] = own;
        }
      }
      floored.add(
        CombinationResult(
          combination: r.combination,
          values: values,
          floorGoverns: raised,
          cases: r.cases,
        ),
      );
    }

    // (3-11) over (3-10).
    final thermalFloor = floors['3-11'];
    if (thermalFloor != null) {
      for (var k = 0; k < floored.length; k++) {
        final r = floored[k];
        if (r.combination.id != '3-10') continue;
        var raised = false;
        final values = <String, double>{};
        for (final e in effectList) {
          final own = r.values[e] ?? 0;
          final floor = thermalFloor[e] ?? 0;
          if (floor > own) {
            values[e] = floor;
            raised = true;
          } else {
            values[e] = own;
          }
        }
        floored[k] = CombinationResult(
          combination: r.combination,
          values: values,
          floorGoverns: raised || r.floorGoverns,
          cases: r.cases,
        );
      }
    }
    return floored;
  }

  for (final a in assignments) {
    results.addAll(runAssignment(a));
  }

  final max = <String, CombinationValue>{};
  final min = <String, CombinationValue>{};
  for (final r in results.where((r) => r.combination.ultimate)) {
    for (final e in effectList) {
      final v = r.values[e] ?? 0;
      final best = max[e];
      if (best == null || v > best.value) {
        max[e] = CombinationValue(
          effect: e,
          value: v,
          combinationId: r.combination.id,
          floorGoverns: r.floorGoverns,
        );
      }
      final least = min[e];
      if (least == null || v < least.value) {
        min[e] = CombinationValue(
          effect: e,
          value: v,
          combinationId: r.combination.id,
          floorGoverns: r.floorGoverns,
        );
      }
    }
  }

  if (byType.containsKey(LoadCaseType.wind) &&
      byType.containsKey(LoadCaseType.seismic)) {
    notes.add(
      'الرياح والزلزال مش في تركيبة واحدة (203 ص.3-2: «ولا يجوز الجمع بين '
      'حالتي أحمال الرياح والزلازل») — الاتنين محسوبين جنب بعض، والحاكم الأكبر.',
    );
  }
  if (skipped.contains('3-2')) {
    notes.add(
      '(3-2) مااتحسبتش: شرطها L ≤ 75٪ من D محتاج مجموع الحملين، ومش مدخل.',
    );
  }
  if (results.any((r) => r.floorGoverns)) {
    notes.add(
      'أرضية (3-1) رفعت تركيبة أو أكثر: «وبشرط ألا تقل قيمة U عن القيمة '
      'المعطاة بالمعادلة (3-1)» — الحاكم هو الأعلى.',
    );
  }

  return CombinationReport(
    results: results,
    envelopeMax: max,
    envelopeMin: min,
    gates: gates,
    notes: notes,
    effects: effectList,
  );
}
