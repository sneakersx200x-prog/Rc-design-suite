// The one bar-schedule table in the app. Six columns, in this order, in these
// units, for every element: mark, bar, shape, cut length, number, weight. The
// slab has printed this table since its first build; the beam, the column, the
// footing and the pile cap now print the same one, so the set reads as one
// document instead of five screens that each do it their own way.
import 'package:material_ui/material_ui.dart';

import '../bar_schedule.dart';
import '../l10n.dart';
import 'tokens.dart';

class BarScheduleTable extends StatelessWidget {
  const BarScheduleTable({
    super.key,
    required this.rows,
    this.totalKg,
    this.totalLabel,
    this.notes = const [],
  });

  final List<BarScheduleRow> rows;

  /// The set's own total, kg. Omitted when the rows cannot be totalled.
  final double? totalKg;
  final String? totalLabel;
  final List<String> notes;

  static const _family = 'Manrope';
  static const _fallback = ['NotoSansArabic'];

  // The six columns, wide enough for the longest value each can carry: a mark
  // like C1-G1-M, a call like Ø10@175, and a weight like 124.1 kg. The bar
  // column takes whatever is left, so a narrow phone loses no number.
  static const double _markW = 46;
  static const double _shapeW = 40;
  static const double _cutW = 56;
  static const double _noW = 32;
  static const double _weightW = 60;

  TextStyle _cell() => TextStyle(
    fontFamily: _family,
    fontFamilyFallback: _fallback,
    fontSize: 9.5,
    color: Sheet.p.ink,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        _header(),
        Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
        for (final r in rows) _row(r),
        if (totalKg != null) ...[
          Divider(height: 8, thickness: 0.5, color: Sheet.p.hairline),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(totalLabel ?? 'Total'),
                    style: _cell().copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  sym('${totalKg!.toStringAsFixed(1)} kg'),
                  style: _cell().copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          // The rows print to a tenth and the total is computed from the
          // unrounded values, so a reader adding the column by eye can land a
          // tenth away. Said where it happens rather than left to be wondered at.
          if (_roundedRowsDiffer(rows, totalKg!))
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(
                tr(
                  'The rows are rounded; the total is computed from the unrounded values.',
                ),
                style: _cell().copyWith(
                  fontSize: 9.5,
                  color: Sheet.p.muted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
        ],
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              tr(n),
              style: TextStyle(
                fontFamily: _family,
                fontFamilyFallback: _fallback,
                fontSize: 9,
                height: 1.45,
                color: Sheet.p.muted,
              ),
            ),
          ),
      ],
    );
  }

  /// True when adding the printed rows would not give the printed total.
  static bool _roundedRowsDiffer(List<BarScheduleRow> rows, double total) {
    final printed = rows.fold<double>(
      0,
      (a, r) => a + double.parse(r.weightKg.toStringAsFixed(1)),
    );
    return (printed - double.parse(total.toStringAsFixed(1))).abs() >= 0.05;
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.5),
    child: Row(
      children: [
        SizedBox(
          width: _markW,
          child: Text(
            tr('Mark'),
            style: _cell().copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: Text(
            tr('Bar'),
            style: _cell().copyWith(color: Sheet.p.muted, fontSize: 9),
          ),
        ),
        SizedBox(
          width: _shapeW,
          child: Text(
            tr('Shape'),
            style: _cell().copyWith(color: Sheet.p.muted, fontSize: 9),
          ),
        ),
        SizedBox(
          width: _cutW,
          child: Text(
            tr('Cut'),
            style: _cell().copyWith(fontWeight: FontWeight.w400),
          ),
        ),
        SizedBox(
          width: _noW,
          child: Text(tr('No.'), style: _cell(), textAlign: TextAlign.right),
        ),
        SizedBox(
          width: _weightW,
          child: Text(tr('Weight'), style: _cell(), textAlign: TextAlign.right),
        ),
      ],
    ),
  );

  Widget _row(BarScheduleRow r) {
    if (!r.counted) {
      // No number is printed: the row says in words why it has none, and the
      // bar column still names the mark so the reader knows what is missing.
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: _markW,
                  child: Text(
                    r.mark,
                    style: _cell().copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    tr(r.role),
                    style: _cell().copyWith(color: Sheet.p.muted, fontSize: 9),
                  ),
                ),
                SizedBox(
                  width: _shapeW + _cutW + _noW + _weightW,
                  child: Text(
                    sym('—'),
                    style: _cell().copyWith(color: Sheet.p.review),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${r.gap == null ? '' : '${tr(r.gap!.label)} · '}${tr(r.cannotCount)}',
                style: TextStyle(
                  fontFamily: _family,
                  fontFamilyFallback: _fallback,
                  fontSize: 9,
                  height: 1.4,
                  color: Sheet.p.review,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: _markW,
            child: Text(
              r.mark,
              style: _cell().copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              sym(r.barLabel),
              style: _cell().copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: _shapeW,
            child: Text(
              r.shape.letter,
              style: _cell().copyWith(color: Sheet.p.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: _cutW,
            child: Text(
              sym('${(r.cutMm / 1000).toStringAsFixed(2)} m'),
              style: _cell(),
            ),
          ),
          SizedBox(
            width: _noW,
            child: Text(
              sym('${r.count}'),
              style: _cell(),
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(
            width: _weightW,
            child: Text(
              sym('${r.weightKg.toStringAsFixed(1)} kg'),
              style: _cell(),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

/// One element's schedule as a block on a page: what it is counted per, the
/// table, the total, and the notes that belong under it.
class ScheduleBlock extends StatelessWidget {
  const ScheduleBlock({super.key, required this.schedule, this.dense = false});

  final ElementSchedule schedule;
  final bool dense;

  static const _family = 'Manrope';
  static const _fallback = ['NotoSansArabic'];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: dense ? 10 : 16),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Sheet.p.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Sheet.p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                schedule.code,
                style: TextStyle(
                  fontFamily: _family,
                  fontFamilyFallback: _fallback,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Sheet.p.ink,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [
                    tr(schedule.kind),
                    tr(schedule.basis),
                    if (schedule.gap != null) tr(schedule.gap!.label),
                  ].join(isArabic ? '، ' : ' · '),
                  style: TextStyle(
                    fontFamily: _family,
                    fontFamilyFallback: _fallback,
                    fontSize: 9.5,
                    color: Sheet.p.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          BarScheduleTable(
            rows: schedule.rows,
            totalKg: schedule.countedRows == 0 ? null : schedule.totalKg,
            notes: schedule.notes,
          ),
        ],
      ),
    );
  }
}
