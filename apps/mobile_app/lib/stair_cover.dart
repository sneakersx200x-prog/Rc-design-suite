// The cover a stair is designed to, decided by the cover module and not by a
// default in the stair.
//
// A stair's waist is a slab, so its cover is the slab's cover: the fire row of
// جدول ٢-٢٥ and the durability row of جدول ٢-١ to ٢-٣ both have to be met, and
// the requirement is the greater of the two. The plaster note on p 2-41 lets a
// plaster layer count at 0.6 of its thickness, so 20 mm of concrete plus 25 mm
// of cement mortar reaches the 35 mm the durability table asks for.
//
// The stair never computes this: it is handed the number and the reason, so the
// sheet prints what governs rather than a figure with no source.

import 'cover_inputs.dart';

/// The cover a stair's slab is designed to, and what decided it.
class StairCover {
  const StairCover({
    required this.mm,
    required this.governs,
    required this.requiredMm,
    required this.fireMm,
    required this.durabilityMm,
    required this.plasterEquivalentMm,
    this.basis = '',
  });

  /// The cover the steel is placed at, measured to the outside of the links.
  final double mm;

  /// `durability`, `fire`, or `input` when neither table claims a value and the
  /// number is the one he typed.
  final String governs;

  /// The cover the governing table asks for.
  final double requiredMm;

  /// The fire row for this member at this period, or 0 when no row applies.
  final double fireMm;

  /// The durability row for this member's exposure class, or 0 when it has not
  /// been read off the table.
  final double durabilityMm;

  /// What the plaster adds, at 0.6 of its thickness.
  final double plasterEquivalentMm;

  /// What the number is built on, in words a man can check: the aggregate, the
  /// period and the table. A number with no reason beside it is a number nobody
  /// can review.
  final String basis;

  /// The line a sheet prints: the number, what governs it, and the other check
  /// beside it, so a man reading the drawing sees the whole decision.
  String get line {
    if (governs == 'input') return '${_n(mm)} mm - as entered';
    final parts = <String>[
      '${_n(mm)} mm - $governs governs${basis.isEmpty ? '' : ' ($basis)'}',
    ];
    // The other check, when there is one, so the sheet shows both and says
    // which of them the drawing was made to.
    final other = governs == 'fire' ? durabilityMm : fireMm;
    if (other > 0) {
      parts.add('${governs == 'fire' ? 'durability' : 'fire'} ${_n(other)} mm');
    }
    if (plasterEquivalentMm > 0) {
      parts.add('plaster adds ${_n(plasterEquivalentMm)} mm');
    }
    // The durability table is not transcribed in the app yet, so when no value
    // has been read off it the sheet says so rather than printing a number that
    // looks computed.
    final line = parts.join(', ');
    return durabilityMm > 0 ? line : '$line. Durability not entered.';
  }

  static String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// Any member's cover, from the covers the project holds: the same rule the
  /// stair uses, applied to the field that member's own table reads.
  factory StairCover.forMember(CoverInputs covers, String key) {
    final f = covers.fields.firstWhere((x) => x.key == key);
    final table = switch (key) {
      'slab' => 'Table 2-25',
      'beam' => 'Table 2-26',
      'column' => 'Table 2-28',
      _ => '',
    };
    final basis = table.isEmpty
        ? ''
        : '${covers.aggregate.label} aggregate, ${covers.periodText} h, $table';
    final required = f.governingCoverMm;
    final effective = f.effectiveCoverMm;
    final mm = required <= 0 ? f.mm : (effective >= required ? f.mm : required);
    final governs = required <= 0
        ? 'input'
        : (f.durabilityGoverns ? 'durability' : 'fire');
    return StairCover(
      mm: mm,
      governs: governs,
      requiredMm: required,
      fireMm: f.fireMinimumMm,
      durabilityMm: f.durabilityMinimumMm,
      plasterEquivalentMm: f.plasterEquivalentMm,
      basis: basis,
    );
  }

  /// The stair's cover, from the covers the project holds.
  ///
  /// The concrete cover stays where he put it when the plaster makes up the
  /// difference; it only rises to the requirement when nothing else does.
  factory StairCover.forStair(CoverInputs covers) =>
      StairCover.forMember(covers, 'slab');
}
