// The load-case contract: the shape every module's output takes before it can
// be combined, and the rules a producer and a consumer each owe the other.
//
// Three modules are written apart - gravity, wind, earthquake - and the only
// thing that makes them join is this file. A producer returns cases; a consumer
// combines them. Neither imports the other, and a producer can be tested with
// no consumer in the build. The written form of this contract, with the
// obligations spelled out, is docs/case-contract.md.
//
// Pure Dart: no Flutter import, so a producer's test runs on its own.

/// What a case is. The type decides which combination a case may enter, and
/// the clause keeps two of them apart: wind and earthquake are never added.
enum LoadCaseType {
  /// D - the permanent load.
  dead('D'),

  /// L - the live load.
  live('L'),

  /// E - lateral pressures from soil or liquid, 203 (3-3) and (3-7).
  earthPressure('E'),

  /// W - wind, 203 (3-4), (3-8), (3-13-b), (3-14-b).
  wind('W'),

  /// S - earthquake, 203 (3-5), (3-9), (3-13-c). ECP 201 chapter 8 supplies
  /// the value; 203 supplies the factors.
  seismic('S'),

  /// T - temperature, shrinkage, creep, settlement, (3-10) and (3-11).
  thermal('T'),

  /// K - dynamic loads, (3-12).
  dynamic('K');

  const LoadCaseType(this.symbol);
  final String symbol;
}

/// The effects a case may carry, and the unit each one is in. A producer that
/// needs an effect outside this list adds a key prefixed with its own module
/// name and declares the unit in docs/case-contract.md - it does not reuse one
/// of these names for another quantity.
class EffectKeys {
  const EffectKeys._();

  /// Axial force, kN. Compression positive.
  static const String axial = 'N';

  /// Shear force along the global x and y axes, kN.
  static const String shearX = 'Vx';
  static const String shearY = 'Vy';

  /// Bending moment about the global x and y axes, kNm.
  static const String momentX = 'Mx';
  static const String momentY = 'My';

  /// Torsion about the member's own axis, kNm.
  static const String torsion = 'T';

  /// The core vocabulary, with its unit, as the contract publishes it.
  static const Map<String, String> units = {
    axial: 'kN',
    shearX: 'kN',
    shearY: 'kN',
    momentX: 'kNm',
    momentY: 'kNm',
    torsion: 'kNm',
  };
}

/// One solved case: its name, its type, the effects it carries, and whether it
/// is complete.
///
/// A case that could not be finished is still a case. It says so, with its
/// reason, and a consumer is required to keep it out of the envelope - an
/// incomplete result that enters an envelope silently is a design on a number
/// nobody computed.
class LoadCase {
  const LoadCase({
    required this.name,
    required this.type,
    required this.effects,
    this.complete = true,
    this.reason,
    this.alternative = false,
  });

  /// A name the report can print, e.g. 'D', 'S', 'W-east'.
  final String name;
  final LoadCaseType type;

  /// Effect key to value, in the unit [EffectKeys.units] gives. An effect the
  /// case does not produce is absent: that case contributes nothing to it,
  /// which is not the same as a zero the user entered.
  final Map<String, double> effects;

  /// False when the producer could not finish the case. Defaults to true for
  /// a case that was computed, so a producer that has nothing to say is not
  /// forced to say it.
  final bool complete;

  /// Why the case is incomplete. Required when [complete] is false, and
  /// forbidden when it is true.
  final String? reason;

  /// True when another case of the same type exists and the two are
  /// alternatives rather than parts of one action.
  ///
  /// Wind blows along one axis or the other and never both at once, so `W-x`
  /// and `W-y` are two answers to one question. Two cases of one type that are
  /// not marked this way are a pair the consumer must refuse, because summing
  /// them is a mistake: a dead load split across two cases adds, and wind split
  /// across two directions does not. The consumer enumerates across
  /// alternatives and sums across types.
  final bool alternative;

  /// The unit of one effect, or null when the key is outside the core
  /// vocabulary (the producer then owes its own declaration).
  String? unitOf(String effect) => EffectKeys.units[effect];

  @override
  String toString() =>
      '$name (${type.symbol}${alternative ? ', an alternative' : ''})'
      '${complete ? '' : ' — INCOMPLETE: $reason'}';
}

/// What a consumer must check before it combines, in one call, so a producer
/// can be tested against the contract with no consumer in the build.
///
/// An empty list is a case that satisfies the contract. Anything else is a
/// violation, printed as it reads on the screen.
List<String> caseContractViolations(LoadCase c) {
  final out = <String>[];
  if (c.name.trim().isEmpty) {
    out.add('الحالة من غير اسم — التقرير مش هيقدر يسميها.');
  }
  // An incomplete case is allowed to carry nothing: it produced no effect, and
  // saying so is the whole point of it. A complete case with no effects is a
  // case that cannot enter any combination, which is a violation.
  if (c.complete && c.effects.isEmpty) {
    out.add('الحالة «${c.name}» من غير أي تأثير — مفيش قيمة تتدخل تركيبة.');
  }
  if (!c.complete && (c.reason == null || c.reason!.trim().isEmpty)) {
    out.add('الحالة «${c.name}» ناقصة ومن غير سبب — النقص لازم يتقال.');
  }
  if (c.complete && c.reason != null && c.reason!.trim().isNotEmpty) {
    out.add('الحالة «${c.name}» مكتملة وفيها سبب نقص — الاتنين مش مع بعض.');
  }
  for (final e in c.effects.entries) {
    if (e.key.trim().isEmpty) {
      out.add('الحالة «${c.name}» فيها تأثير من غير اسم.');
    }
    if (!e.value.isFinite) {
      out.add('الحالة «${c.name}»: ${e.key} = ${e.value} — مش رقم منتهي.');
    }
  }
  return out;
}
