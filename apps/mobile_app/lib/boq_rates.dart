import 'project_store.dart';

/// The allowances the bill of quantities puts on top of the net quantities,
/// read from the sheet's own cells rather than chosen here:
///
///  * `'جداول Tables'!$C$81` — «نسبة الهالك والوصلات للحديد | Steel lap/waste
///    allowance» = **8**. The sheet multiplies every steel line by it, main
///    bars and stirrups alike; there is no second, different allowance for
///    ties.
///  * `'جداول Tables'!$C$82` — «نسبة الهالك للخرسانة | Concrete waste» = **3**,
///    applied to the concrete volume.
///
/// One cell covers laps and waste together, so the bill cannot show them apart:
/// a lap length sits inside the 8 %, it is not added to it. The app says that
/// in words on the page instead of implying two separate allowances.
///
/// Both are editable in Settings, and both start on the sheet's own numbers. A
/// bill is bought from, so the rate it used has to be visible and changeable,
/// and a reader who wants the sheet's figure back has to be able to get it.
class BoqRates {
  const BoqRates({
    this.steelWastePct = sheetSteelWastePct,
    this.concreteWastePct = sheetConcreteWastePct,
  });

  /// The sheet's own numbers, kept as constants so the default, the Settings
  /// hint and the test all quote one value.
  static const double sheetSteelWastePct = 8;
  static const double sheetConcreteWastePct = 3;

  /// Where the two numbers are kept in the project, so they survive a restart.
  static const String module = 'boq';
  static const String steelKey = 'steelWastePct';
  static const String concreteKey = 'concreteWastePct';

  final double steelWastePct;
  final double concreteWastePct;

  /// What a net quantity is multiplied by to get what has to be bought.
  double get steelFactor => 1 + steelWastePct / 100;
  double get concreteFactor => 1 + concreteWastePct / 100;

  BoqRates copyWith({double? steelWastePct, double? concreteWastePct}) =>
      BoqRates(
        steelWastePct: steelWastePct ?? this.steelWastePct,
        concreteWastePct: concreteWastePct ?? this.concreteWastePct,
      );

  /// The rates the open project carries. A project that has never had them set
  /// answers with the sheet's numbers, which is what an old project and a fresh
  /// one both mean.
  static BoqRates of(Project? project) {
    if (project == null) return const BoqRates();
    return BoqRates(
      steelWastePct: project.number(module, steelKey, sheetSteelWastePct),
      concreteWastePct: project.number(
        module,
        concreteKey,
        sheetConcreteWastePct,
      ),
    );
  }
}
