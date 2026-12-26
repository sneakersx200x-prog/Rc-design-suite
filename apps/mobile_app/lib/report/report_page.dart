import 'package:material_ui/material_ui.dart';

import '../ownership.dart';
import '../design/eq_view.dart';
import 'doc_l10n.dart';
import 'report_doc.dart';
import 'report_shell.dart';
import '../app_identity.dart';

/// One A4 page, drawn as a document and not as a screen.
///
/// It is built at A4 in points (595 by 842) and captured at three times that for
/// print, so what is measured here is what is printed. Black on white, hairlines,
/// a title block at the top and his credit line at the foot: a sheet that can be
/// signed, not a screenshot of the app.
class ReportPage extends StatelessWidget {
  const ReportPage({
    this.lang = DocLang.english,
    super.key,
    required this.doc,
    this.drawing,
    this.pageNumber = 1,
  });

  final ReportDoc doc;

  /// The language the page is printed in. The title and the subtitle are
  /// sentences like any other on the sheet, and they used to be drawn raw: an
  /// Arabic report opened with an English title.
  final String lang;

  /// The member's own drawing, drawn by the app's own painter.
  final Widget? drawing;
  final int pageNumber;

  static const double w = 595;
  static const double h = 842;

  static const _ink = Color(0xFF11161C);
  static const _rule = Color(0xFFB9C0C7);
  static const _muted = Color(0xFF5C6672);
  static const _band = Color(0xFFF2F4F6);

  TextStyle _t(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = _ink,
    double h = 1.35,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: h,
    // The page is printed from a render, so the style states its own
    // decoration rather than inheriting whatever the surrounding default
    // carries.
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: w,
      height: h,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(38, 34, 38, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleBlock(),
          const SizedBox(height: 12),
          _metaRow(),
          const SizedBox(height: 14),
          // The page is a fixed A4 box, and its sections are as tall as the
          // design has rows. A Column overflowed by however much the tallest
          // sheet needed (133 px on the two-law page) and Flutter painted the
          // overflow stripes on a page that is meant to be printed. The block
          // that varies in height now scales down to the space left over, so
          // every row is on the page and the verdict and foot keep their
          // place at the bottom.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(
                width: w - 76,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final s in doc.sections) ...[
                      _section(s),
                      const SizedBox(height: 12),
                    ],
                    if (drawing != null) ...[
                      _heading('DRAWING'),
                      const SizedBox(height: 4),
                      SizedBox(height: 168, child: drawing),
                      if (doc.drawingNote.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            doc.drawingNote,
                            style: _t(7.4, color: _muted),
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _verdict(),
          const SizedBox(height: 10),
          _foot(),
        ],
      ),
    );
  }

  Widget _titleBlock() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Both columns take a share of the width and wrap inside it: a title that
      // ran past its share used to push the row 128 points off the page instead
      // of wrapping.
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kAppName, style: _t(17, weight: FontWeight.w800)),
            const SizedBox(height: 1),
            Text(
              'Integrated RC Design & Quantity Takeoff',
              style: _t(7.6, color: _muted),
            ),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              docTrSentence(lang, doc.title),
              textAlign: TextAlign.right,
              style: _t(11.5, weight: FontWeight.w700),
            ),
            const SizedBox(height: 1),
            Text(
              docTrSentence(lang, doc.subtitle),
              style: _t(7.8, color: _muted),
            ),
            const SizedBox(height: 1),
            Text(doc.projectName, style: _t(7.8, color: _muted)),
          ],
        ),
      ),
    ],
  );

  Widget _metaRow() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
    color: _band,
    child: Wrap(
      spacing: 18,
      runSpacing: 4,
      children: [
        for (final m in doc.meta)
          Text(
            '${m.label}: ${m.value}${m.unit.isEmpty ? '' : ' ${m.unit}'}',
            style: _t(7.8, color: _ink),
          ),
      ],
    ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Text(
          text,
          style: _t(8.2, weight: FontWeight.w800, color: _muted),
        ),
        const SizedBox(width: 6),
        Expanded(child: Container(height: 0.6, color: _rule)),
      ],
    ),
  );

  Widget _section(ReportSection s) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(s.heading),
      for (final r in s.rows) _row(r),
      for (final e in s.eqs)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 2),
          child: EqCard(
            e,
            size: 11,
            color: _ink,
            background: _band,
            border: _rule,
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          ),
        ),
      if (s.note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(s.note, style: _t(7.2, color: _muted)),
        ),
    ],
  );

  Widget _row(ReportRow r) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.1),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 196, child: Text(r.label, style: _t(8))),
        SizedBox(
          width: 62,
          child: Text(
            r.value,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            style: _t(8, weight: FontWeight.w700),
          ),
        ),
        SizedBox(
          width: 40,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Text(r.unit, style: _t(7.4, color: _muted)),
          ),
        ),
        // One line: a table row that wraps its source cell is a row that
        // eats the page.
        Expanded(
          child: Text(
            [r.source, if (r.note.isNotEmpty) r.note].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(7.2, color: _muted),
          ),
        ),
        if (r.tag.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              border: Border.all(color: _rule, width: 0.6),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Text(
              r.tag,
              style: _t(6.4, weight: FontWeight.w700, color: _muted),
            ),
          ),
      ],
    ),
  );

  Widget _verdict() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(border: Border.all(color: _ink, width: 0.9)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'VERDICT',
              style: _t(7.6, weight: FontWeight.w800, color: _muted),
            ),
            const SizedBox(width: 8),
            Text(doc.verdictWord, style: _t(10.5, weight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 3),
        Text(doc.verdictNote, style: _t(7.6)),
        const SizedBox(height: 5),
        Text(ReportShell.tagLegend, style: _t(6.8, color: _muted)),
      ],
    ),
  );

  Widget _foot() => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(Ownership.copyrightAr, style: _t(7.2)),
            ),
            Text(Ownership.developedByEn, style: _t(6.9, color: _muted)),
            Text(Ownership.productLine, style: _t(6.9, color: _muted)),
          ],
        ),
      ),
      Text('$pageNumber', style: _t(7.4, color: _muted)),
    ],
  );
}
