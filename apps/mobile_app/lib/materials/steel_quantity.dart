// The steel a bill carries, not the bars a design counts.
//
// The schedule's total is the designed bars: the rows it prints, each at its
// cut length. That is the right number for a bar list and the wrong number for
// a price, because a building also buys the laps, the anchorage at every
// terminating bar, and the waste on the site. The sheet's own bill is 22.43 t
// on this building (its BOQ cell E32, from `stl_gross`) against the schedule's
// designed 12.07 t. That 10.4 t gap is not laps, anchorage and waste: those
// three come to about 2.7 t here. The rest is the slab mesh - the sheet carries
// full mesh both ways and the app's slab rows do not, so the two totals are not
// the same quantity and neither can be derived from the other.
//
// So this file splits the total into the parts and says, for each, what it is
// computed from. A part that cannot be computed from what the tree holds is
// absent with the reason written down - never a percentage of a guess. A
// quantity that becomes money is the last place to invent a number.

import '../bar_schedule.dart';

/// One part of the bill: a name, a weight, and the basis it was computed on.
class SteelPart {
  const SteelPart({
    required this.name,
    required this.kg,
    required this.basis,
    this.computed = true,
  });

  /// designed, laps, anchorage, waste.
  final String name;

  /// Kilograms. Null when the part is not computed, and [basis] then says why.
  final double? kg;

  /// Where the number comes from, or why there is none.
  final String basis;

  final bool computed;
}

/// The bill's four parts and the total of the parts that have a number.
class SteelQuantity {
  const SteelQuantity({required this.parts, required this.byKind});

  final List<SteelPart> parts;

  /// The designed steel per element kind, kg, so a reader can compare it with
  /// the sheet element by element.
  final Map<String, double> byKind;

  SteelPart part(String name) => parts.firstWhere((p) => p.name == name);

  double? get designedKg => part('designed').kg;
  double? get lapsKg => part('laps').kg;
  double? get anchorageKg => part('anchorage').kg;
  double? get wasteKg => part('waste').kg;

  /// The total of what is computed. It is not called the bill's total while a
  /// part is missing: a total that silently leaves out the laps is the shortfall
  /// this file exists to end.
  double get computedKg => parts.fold(0.0, (sum, p) => sum + (p.kg ?? 0));

  bool get complete => parts.every((p) => p.computed);

  /// The parts still missing, in words.
  List<SteelPart> get missing => parts.where((p) => !p.computed).toList();

  /// The bill for one set of element schedules.
  ///
  /// [lapMm] is the lap the project's rule gives: the sheet's beam cell FM8 is
  /// a hand-typed 800 mm, and its column lap is 1.3 Ld per bar (Bars!F48), which
  /// on the sheet's inputs is 1040 mm. The engine's own Ld is [ldMm]. [wastePercent] is the allowance on top - the app's own input
  /// is 8 %, stated as practice and not as a code value.
  static SteelQuantity of({
    required List<ElementSchedule> schedules,
    required double? ldMm,
    required double? lapMm,
    required double wastePercent,
    // Ld moves with the bar's diameter, so a bill that carries more than one
    // diameter cannot use a single number without misstating some of its rows.
    // When the caller can resolve it per bar, it does.
    double? Function(double diameterMm)? ldMmFor,
  }) {
    final byKind = <String, double>{};
    for (final e in schedules) {
      final kg = e.totalKg;
      if (kg <= 0) continue;
      byKind[e.kind] = (byKind[e.kind] ?? 0) + kg;
    }
    final designed = byKind.values.fold(0.0, (a, b) => a + b);

    // Laps and anchorage are what the site adds to a bar the design cut: a lap
    // at every splice, a development length at every anchored end. Both come
    // from the row's own counts - the builder is the only place that knows a
    // column's main bar is spliced at every floor and a beam's bottom bar is
    // anchored at both ends - multiplied by the length the tree already holds.
    var lapKg = 0.0;
    var lapBars = 0;
    for (final e in schedules) {
      for (final r in e.rows) {
        if (!r.counted || r.laps <= 0) continue;
        lapBars += r.count * r.laps;
        lapKg += r.count * r.laps * (lapMm! / 1000) * barKgPerM(r.diameterMm);
      }
    }

    var anchorKg = 0.0;
    var anchorBars = 0;
    for (final e in schedules) {
      for (final r in e.rows) {
        if (!r.counted || r.anchorages <= 0) continue;
        final ld = ldMmFor?.call(r.diameterMm) ?? ldMm;
        if (ld == null) continue;
        anchorBars += r.count * r.anchorages;
        anchorKg +=
            r.count * r.anchorages * (ld / 1000) * barKgPerM(r.diameterMm);
      }
    }

    final laps = lapBars == 0
        ? SteelPart(
            name: 'laps',
            kg: null,
            computed: false,
            basis: lapMm == null
                ? 'no lap length for this project yet: the sheet lap rule is '
                      '800 mm for beams and 1.3 Ld (1040 mm) for columns'
                : 'the lap is ${lapMm.toStringAsFixed(0)} mm, but no row in '
                      'these schedules states that a bar is spliced yet, so no '
                      'bar is counted twice',
          )
        : SteelPart(
            name: 'laps',
            kg: lapKg,
            basis:
                '$lapBars laps at ${lapMm!.toStringAsFixed(0)} mm: the laps the '
                'rows state, times the lap length. The beam lap is the sheet\'s '
                'own cell FM8; a column lap is 1.3 Ld per bar (Bars!F48, 1040 mm '
                'on the sheet) and the schedule already carries it as its own '
                'splice row, so no column row states a lap here',
          );

    final anchorage = anchorBars == 0
        ? SteelPart(
            name: 'anchorage',
            kg: null,
            computed: false,
            basis: ldMm == null
                ? 'no development length for this project yet: Ld needs f_cu, '
                      'f_y and the bar surface'
                : 'Ld is ${ldMm.toStringAsFixed(0)} mm (cl. 4-2-5-1), but no row '
                      'in these schedules states an anchored end yet',
          )
        : SteelPart(
            name: 'anchorage',
            kg: anchorKg,
            basis:
                '$anchorBars anchored ends at '
                '${ldMm != null ? 'Ld ${ldMm.toStringAsFixed(0)} mm' : "each bar's own Ld"} '
                '(cl. 4-2-5-1, eq. 4-66 and table 4-9): the ends the rows state, '
                'times the development length',
          );

    final waste = SteelPart(
      name: 'waste',
      kg: designed * wastePercent / 100,
      basis:
          '${wastePercent.toStringAsFixed(0)} % of the designed steel: the '
          "app's own allowance, stated as practice and not as a code value. The "
          'sheet applies no steel waste cell of its own, so this is the number '
          'the bill carries',
    );

    return SteelQuantity(
      byKind: byKind,
      parts: [
        SteelPart(
          name: 'designed',
          kg: designed,
          basis: 'the rows the schedules print, each at its own cut length',
        ),
        laps,
        anchorage,
        waste,
      ],
    );
  }
}
