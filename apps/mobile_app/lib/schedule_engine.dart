// The bar schedule: what a steel fixer needs, one row per member, built from the
// designs the app has already made and never re-derived here.
//
// His workbook's Schedules sheet (sheet10 in b432) is the shape this follows: an
// ID, the member and its section, the bars in each position, the stirrups, the
// steel in kg and a status. What this engine does NOT do is stated on the screen
// and on the sheet: the bar lengths carry no anchorage and no lap, because his Ld
// table is not transcribed. A length that quietly carried a guessed Ld would be
// worse than a length that says where it stops.

import 'bar_schedule.dart';
import 'beam_loads.dart';
import 'building_model.dart';

/// One line of the schedule.
class ScheduleRow {
  const ScheduleRow({
    required this.mark,
    required this.member,
    required this.section,
    required this.bottomBars,
    required this.topBars,
    required this.stirrups,
    required this.steelKg,
    required this.status,
  });

  /// His mark: the line's name, as his sheet's ID column carries it.
  final String mark;

  /// What the row is, in words: "Beam X1, 3 spans".
  final String member;

  final String section;
  final String bottomBars;
  final String topBars;
  final String stirrups;

  /// The steel this row accounts for, kg: the bars as chosen, plus the stirrups
  /// the design counted.
  final double steelKg;

  /// The row's own state, in the words the app's design gives it.
  final String status;
}

/// The whole schedule, with its totals and the sentence about what is missing.
class BarSchedule {
  const BarSchedule({required this.rows, required this.note});

  final List<ScheduleRow> rows;

  double get steelKg => rows.fold(0.0, (a, r) => a + r.steelKg);
  double get steelTonnes => steelKg / 1000;

  /// Said on the screen and printed on the sheet, so the gap is not discovered
  /// by a fixer on site.
  final String note;
}

const String scheduleNote =
    'Bar lengths here carry no anchorage and no lap: his Ld table is not '
    'transcribed, so a length stops at the support and says so. Weights use his '
    'own d squared over 162.2. The row total counts the main bars only; the '
    'stirrups are printed with their spacing and their weight is not in the total.';

/// The schedule for the beams of the project. Slabs, columns and footings join
/// this list as their modules carry bar choices; nothing is invented for a member
/// the app has not designed.
BarSchedule scheduleForModel(BuildingModel model) {
  final rows = <ScheduleRow>[];
  for (final line in model.beamLines) {
    final d = designBeamLineWithLoads(model, line, columnWidthM: model.columnSideM);
    final r = d.design;
    final spanCount = line.beams.length;
    final spanM = line.beams.isEmpty
        ? 0.0
        : line.beams.map((b) => b.spanM).reduce((a, b) => a > b ? a : b);
    final bottom = chooseBars(
      requiredMm2: r.asPosMm2,
      lengthM: spanM,
      mark: '${line.name}-B',
      position: 'bottom',
    );
    final top = chooseBars(
      requiredMm2: r.asNegMm2 > 0 ? r.asNegMm2 : r.asMinMm2,
      lengthM: spanM,
      mark: '${line.name}-T',
      position: 'top',
    );
    // The stirrup weight is not carried on BeamDesign, so the row counts the
    // bars it can see and says the stirrups are outside its total rather than
    // inventing a number for them.
    final steelKg = (bottom.weightKg + top.weightKg) * spanCount;
    rows.add(ScheduleRow(
      mark: line.name,
      member: 'Beam ${line.name}, $spanCount span${spanCount == 1 ? '' : 's'}',
      section: '${r.widthMm.toStringAsFixed(0)}×${r.depthMm.toStringAsFixed(0)}',
      bottomBars: bottom.label,
      topBars: top.label,
      // The spacing at the support first, then the maximum allowed, because a
      // fixer sets the tight one first and the loose one between.
      stirrups: 'T${r.stirrupBarMm.toStringAsFixed(0)}@'
          '${r.stirrupSpacingMm.toStringAsFixed(0)} / '
          '${r.stirrupMaxSpacingMm.toStringAsFixed(0)}',
      steelKg: steelKg,
      status: r.shearLine, // q <= qcu on this line, in the design's own words
    ));
  }
  return BarSchedule(rows: rows, note: scheduleNote);
}
