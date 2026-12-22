// The foundation sheet: the twelve isolated footings of the model, one row each,
// and his own summary block underneath.
//
// The numbers are the footing engine's, which is the same engine the Footings
// screen shows; the summary is recomputed from those rows and printed beside his
// own eight figures, because a summary that agrees with his sheet is the check a
// man will run himself and it must be visible on the page.
//
// English only, the rule every sheet in this set follows: the pdf writer neither
// shapes nor reorders Arabic.

import 'package:pdf/widgets.dart' as pw;

import '../footing_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class FootingPdfReport {
  const FootingPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.design,
    required this.isDemo,
    this.hisSummary = const {},
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final FootingsDesign design;
  final bool isDemo;

  /// His own summary figures, by the label printed here. Empty when the page is
  /// rendered without his file open, and the comparison column then says so
  /// rather than printing a number of its own beside nothing.
  final Map<String, double> hisSummary;

  static String _f(double v, int places) => v.toStringAsFixed(places);

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final results = design.results;
    var area = 0.0,
        rc = 0.0,
        plain = 0.0,
        steel = 0.0,
        exc = 0.0,
        back = 0.0,
        form = 0.0;
    for (final r in results) {
      area += r.sizeBM * r.sizeLM;
      rc += r.concreteM3;
      plain += r.leanM3;
      steel += r.kgTotal;
      exc += r.excavationM3;
      back += r.backfillM3;
      form += r.formworkM2;
    }

    String his(String key, String app) {
      final v = hisSummary[key];
      return v == null ? 'his sheet not open' : '$app · his ${_f(v, 3)}';
    }

    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      member: 'Footings',
      subtitle: 'ECP 203-2025 · isolated footings · cl 6-7-1, 4-2-4-1',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Foundation sheet',
      // All table, nothing to draw.
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The project banner at the head of this page names the project the set was rendered for. '
          'The twelve rows below it are his workbook\'s, not that model\'s: they are the twelve '
          'footings of his Footings sheet, rows 11 to 34. '
          'Every number on this page comes from the footing engine, the same call the Footings '
          'screen makes, and the summary is recomputed from the rows above rather than copied. '
          'The service action is his method: the factored load over one global ratio, not a '
          'computed service load, and it is labelled as a ratio wherever it prints. The net '
          'allowable pressure is an input from the geotechnical report. His own sheet prints '
          'review OPEN beside these twelve rows and this page prints REVIEW for the same reason: '
          'the footing model is not verified against a code clause.',
      meta: [
        ('Footings', '${results.length}'),
        ('Rows', 'his twelve, rows 11 to 34 of his Footings sheet'),
        (
          'Soil',
          'net allowable ${_f(results.isEmpty ? 0 : results.first.netAllowable, 1)} kN/m²',
        ),
        ('Service ratio', 'Pu / ${_f(const FootingsConfig().serviceRatio, 3)}'),
        ('Design', 'the app engine, same call as the screen'),
      ],
      flow: [
        ReportShell.section(f, 'THE FOOTINGS, AS HIS SHEET CARRIES THEM', [
          for (final r in results)
            ReportShell.row(
              f,
              r.code,
              // The thickness in mm, not in metres: his sheet prints 714 mm and
              // 0.71 m would be a different number to the man checking it.
              '${_f(r.sizeBM, 2)} × ${_f(r.sizeLM, 2)} × ${_f(r.thicknessMm, 0)}',
              'm × mm',
              'd ${_f(r.dActualMm, 0)} · As ${_f(r.asB, 0)} / ${_f(r.asL, 0)} mm²/m · '
                  'steel ${_f(r.kgTotal, 1)} kg · q ${_f(r.maxPressure, 1)} kN/m²',
              r.pressureWithinAllowable ? 'WITHIN' : 'OVER',
            ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'SUMMARY, RECOMPUTED FROM THE ROWS ABOVE', [
          ReportShell.row(
            f,
            'Footings',
            '${results.length}',
            '',
            '',
            'COUNTED',
          ),
          ReportShell.row(
            f,
            'Footing area',
            _f(area, 2),
            'm²',
            his('area', _f(area, 2)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Reinforced concrete',
            _f(rc, 3),
            'm³',
            his('rc', _f(rc, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Plain concrete',
            _f(plain, 3),
            'm³',
            his('plain', _f(plain, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Steel',
            _f(steel / 1000, 3),
            't',
            his('steel', _f(steel / 1000, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Excavation',
            _f(exc, 2),
            'm³',
            his('exc', _f(exc, 2)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Backfill',
            _f(back, 3),
            'm³',
            his('back', _f(back, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Formwork',
            _f(form, 3),
            'm²',
            his('form', _f(form, 3)),
            'ARITHMETIC',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'WHAT THIS SHEET DOES NOT CLAIM', [
          ReportShell.row(
            f,
            'Footing model',
            'not verified',
            '',
            'his own Footings sheet prints "review OPEN" and "footing code/model OPEN" '
                'beside these same twelve rows',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            'Service actions',
            'Pu over the ratio above',
            '',
            'his method: one ratio for the whole set, not a computed service load',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            'Soil',
            'pressure is an input',
            '',
            'from the geotechnical report; nothing here derives it',
            'INPUT',
          ),
        ]),
      ],
    );
  }
}
