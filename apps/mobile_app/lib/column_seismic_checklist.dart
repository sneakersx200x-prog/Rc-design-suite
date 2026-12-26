import 'package:material_ui/material_ui.dart';

import 'column_seismic_detail.dart';
import 'design/tokens.dart';
import 'l10n.dart';

/// The seismic detailing of the column group on screen: one row per
/// requirement, each with the clause and the printed page it comes from.
///
/// The rows are the checks themselves, not a summary of one. A block that
/// printed only PASS would be the thing this screen was carrying before: a
/// claim with nothing behind it, on the clause the frame's R depends on.
///
/// Two blocks, and the second is not the first's: the grade's clause sets the
/// column's own detailing, and cl 6-8-1-3 holds every element of a seismic
/// system. Mixing them in one list would read as if the grade asked for the
/// concrete grade too.
class ColumnSeismicChecklist extends StatelessWidget {
  const ColumnSeismicChecklist({super.key, required this.detail});

  final ColumnSeismicDetail detail;

  Color _tone(ColumnSeismicVerdict verdict, SheetPalette palette) =>
      switch (verdict) {
        ColumnSeismicVerdict.pass => palette.pass,
        ColumnSeismicVerdict.fail => palette.fail,
        ColumnSeismicVerdict.advisory => palette.review,
        ColumnSeismicVerdict.notRead => palette.review,
        ColumnSeismicVerdict.notApplicable => palette.muted,
        ColumnSeismicVerdict.notStated => palette.open,
      };

  String _word(ColumnSeismicVerdict verdict) => switch (verdict) {
    ColumnSeismicVerdict.pass => tr('pass'),
    ColumnSeismicVerdict.fail => tr('fail'),
    ColumnSeismicVerdict.advisory => tr('preferred'),
    ColumnSeismicVerdict.notRead => tr('not read'),
    ColumnSeismicVerdict.notApplicable => tr('not applicable'),
    ColumnSeismicVerdict.notStated => tr('not stated'),
  };

  Color _worst(SheetPalette palette) => detail.failedCount > 0
      ? palette.fail
      : detail.unreadCount > 0
      ? palette.review
      : palette.pass;

  Widget _tile(ColumnSeismicRow row, SheetPalette palette) => Container(
    padding: const EdgeInsets.only(left: 8),
    decoration: BoxDecoration(
      border: Border(
        left: BorderSide(color: _tone(row.verdict, palette), width: 2),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          row.requirement,
          textAlign: TextAlign.start,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11.5,
            height: lineHeight(1.35),
          ),
        ),
        SizedBox(height: 2),
        Text(
          '${_word(row.verdict)} · ${row.measured}',
          textAlign: TextAlign.start,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11,
            height: lineHeight(1.35),
            color: _tone(row.verdict, palette),
          ),
        ),
        if (row.note.isNotEmpty)
          Text(
            row.note,
            textAlign: TextAlign.start,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.35),
              color: palette.muted,
            ),
          ),
        Text(
          row.source,
          textAlign: TextAlign.start,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.3),
            color: palette.muted,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr('SEISMIC DETAIL - cl 6-8-2'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              tr(detail.verdictWord),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: _worst(palette),
              ),
            ),
          ],
        ),
        SizedBox(height: 2),
        Text(
          detail.heading,
          textAlign: TextAlign.start,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11,
            height: lineHeight(1.4),
            color: palette.inkSoft,
          ),
        ),
        for (final row in detail.rows) ...[
          const SizedBox(height: 8),
          _tile(row, palette),
        ],
        if (detail.general.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            tr('GENERAL - cl 6-8-1-3'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 2),
          Text(
            tr(
              'These hold every element of a seismic system, not this column alone. They are not what the ductility grade asks for, and they stand whether it is limited or adequate.',
            ),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              color: palette.inkSoft,
            ),
          ),
          for (final row in detail.general) ...[
            const SizedBox(height: 8),
            _tile(row, palette),
          ],
        ],
        SizedBox(height: 6),
        Text(
          detail.note,
          textAlign: TextAlign.start,
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: palette.muted,
          ),
        ),
      ],
    );
  }
}
