// The foundation sheets: the model's own footings on one page, and his twelve
// beside them on the next as the parity case.
//
// The numbers are the footing engine's, the same call the Footings screen makes.
// Page one is the design a man would build from: every column of the model, its
// ground group named on the row, and each size compared with his in words. Page
// two is his own twelve rows through the same engine, with his summary figures
// printed beside the app's so the two can be read against each other.
//
// English only, the rule every sheet in this set follows: the pdf writer neither
// shapes nor reorders Arabic.

import 'package:pdf/widgets.dart' as pw;

import '../footing_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';
import 'set_pdf.dart';

class FootingPdfReport {
  const FootingPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.design,
    required this.his,
    required this.isDemo,
    this.hisSummary = const {},
  });

  final String projectName;
  final String revision;
  final DateTime date;

  /// The footings of this model, sized from its own columns' ground groups.
  final FootingsDesign design;

  /// His twelve, the parity case: the same engine on his own rows.
  final FootingsDesign his;
  final bool isDemo;

  /// His own summary figures, by the label printed here.
  final Map<String, double> hisSummary;

  static String _f(double v, int places) => v.toStringAsFixed(places);

  static ({
    double area,
    double rc,
    double plain,
    double steel,
    double exc,
    double back,
    double form,
  })
  _totals(FootingsDesign d) {
    var area = 0.0,
        rc = 0.0,
        plain = 0.0,
        steel = 0.0,
        exc = 0.0,
        back = 0.0,
        form = 0.0;
    for (final r in d.results) {
      area += r.sizeBM * r.sizeLM;
      rc += r.concreteM3;
      plain += r.leanM3;
      steel += r.kgTotal;
      exc += r.excavationM3;
      back += r.backfillM3;
      form += r.formworkM2;
    }
    return (
      area: area,
      rc: rc,
      plain: plain,
      steel: steel,
      exc: exc,
      back: back,
      form: form,
    );
  }

  static String _size(FootingResult r) =>
      '${_f(r.sizeBM, 2)} × ${_f(r.sizeLM, 2)} × ${_f(r.thicknessMm, 0)}';

  /// The model's footing against his, in words, row by row.
  ///
  /// A size one grid step up from his is said so; a size equal to his is said
  /// so; and a size SMALLER than his is never printed as a smaller footing: the
  /// row says REVIEW and gives both plan areas, because a smaller footing than
  /// his is the one thing on this page that could be wrong in the unsafe
  /// direction.
  String _against(FootingResult r, int i) {
    if (i >= his.results.length) return 'no footing of his to compare';
    final h = his.results[i];
    final mine = r.sizeBM > r.sizeLM ? r.sizeBM : r.sizeLM;
    final theirs = h.sizeBM > h.sizeLM ? h.sizeBM : h.sizeLM;
    final d = mine - theirs;
    if (d.abs() < 0.005) return 'matches his ${_f(theirs, 2)} m';
    if (d > 0) {
      final steps = (d / 0.05).round();
      return 'his ${_f(theirs, 2)} m, ${steps <= 1 ? 'one grid step up' : '$steps grid steps up'}';
    }
    return 'SMALLER than his ${_f(theirs, 2)} m: the app plan ${_f(r.sizeBM * r.sizeLM, 2)} m² '
        'against his ${_f(h.sizeBM * h.sizeLM, 2)} m², so this row is REVIEW and not printed as a '
        'smaller footing';
  }

  String _tag(FootingResult r, int i) {
    if (i >= his.results.length) return 'NO COMPARISON';
    final h = his.results[i];
    final mine = r.sizeBM > r.sizeLM ? r.sizeBM : r.sizeLM;
    final theirs = h.sizeBM > h.sizeLM ? h.sizeBM : h.sizeLM;
    if (mine < theirs - 0.005) return 'REVIEW';
    return r.pressureWithinAllowable ? 'WITHIN' : 'OVER';
  }

  /// Page one: the model's footings.
  /// The two pages as one file: the model's footings, then his twelve as the
  /// parity case. The screen's export button sends exactly this.
  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: 'Footings — $projectName',
      author: SetPdfReport.author,
      subject: 'ASTRUCT design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(hisPage(f, doc, sheetNumber: 2, sheetCount: 2));
    return doc.save();
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final results = design.results;
    final t = _totals(design);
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
      meta: [
        ('Footings', '${results.length}'),
        ('Load', 'each column ground group, named on its row'),
        (
          'Soil',
          'net allowable ${_f(results.isEmpty ? 0 : results.first.netAllowable, 1)} kN/m²',
        ),
        (
          'Service ratio',
          'Pu / ${_f(const FootingsConfig().serviceRatio, 3)}, his method',
        ),
      ],
      flow: [
        ReportShell.section(f, 'THE FOOTINGS OF THIS MODEL, FROM ITS OWN COLUMNS', [
          for (var i = 0; i < results.length; i++)
            ReportShell.row(
              f,
              results[i].code,
              _size(results[i]),
              'm × mm',
              '${_against(results[i], i)} · d ${_f(results[i].dActualMm, 0)} · '
                  'As ${_f(results[i].asB, 0)} / ${_f(results[i].asL, 0)} mm²/m · '
                  'steel ${_f(results[i].kgTotal, 1)} kg · q ${_f(results[i].maxPressure, 1)} kN/m²',
              _tag(results[i], i),
            ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(
          f,
          'SUMMARY OF THIS MODEL, RECOMPUTED FROM THE ROWS ABOVE',
          [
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
              _f(t.area, 2),
              'm²',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Reinforced concrete',
              _f(t.rc, 3),
              'm³',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Plain concrete',
              _f(t.plain, 3),
              'm³',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Steel',
              _f(t.steel / 1000, 3),
              't',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Excavation',
              _f(t.exc, 2),
              'm³',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Backfill',
              _f(t.back, 3),
              'm³',
              '',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              'Formwork',
              _f(t.form, 3),
              'm²',
              '',
              'ARITHMETIC',
            ),
          ],
        ),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every number on this page is the app footing engine on this model, the same call the '
          'Footings screen makes: each footing takes its column ground group axial and moments, the '
          'column section and the column bar count, because the dowels continue the column bars. The '
          'service action is his method, the factored load over one global ratio, labelled as a ratio '
          'wherever it prints, and the net allowable pressure is an input from the geotechnical '
          'report. Where a size differs from his, the row says by how many grid steps; where it is '
          'smaller than his, the row is REVIEW and says both plan areas rather than printing a '
          'smaller footing. His own twelve are on the next sheet, through the same engine.',
    );
  }

  /// Page two: his twelve rows, the parity case.
  pw.Page hisPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final t = _totals(his);
    String hisFig(String key, String app) {
      final v = hisSummary[key];
      return v == null ? '$app · his sheet not open' : '$app · his ${_f(v, 3)}';
    }

    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      member: 'Footings, his twelve',
      subtitle:
          'ECP 203-2025 · the parity case · his Footings sheet, rows 11 to 34',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Foundation sheet, parity case',
      meta: [
        ('Footings', '${his.results.length}'),
        ('Rows', 'his, rows 11 to 34 of his Footings sheet'),
        ('Engine', 'the same one the previous sheet used'),
        (
          'Service ratio',
          'Pu / ${_f(const FootingsConfig().serviceRatio, 3)}, his method',
        ),
      ],
      flow: [
        ReportShell.section(f, 'HIS TWELVE, AS HIS SHEET CARRIES THEM', [
          for (final r in his.results)
            ReportShell.row(
              f,
              r.code,
              _size(r),
              'm × mm',
              'd ${_f(r.dActualMm, 0)} · As ${_f(r.asB, 0)} / ${_f(r.asL, 0)} mm²/m · '
                  'steel ${_f(r.kgTotal, 1)} kg · q ${_f(r.maxPressure, 1)} kN/m²',
              r.pressureWithinAllowable ? 'WITHIN' : 'OVER',
            ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'HIS SUMMARY, RECOMPUTED FROM THE ROWS ABOVE', [
          ReportShell.row(
            f,
            'Footings',
            '${his.results.length}',
            '',
            '',
            'COUNTED',
          ),
          ReportShell.row(
            f,
            'Footing area',
            _f(t.area, 2),
            'm²',
            hisFig('area', _f(t.area, 2)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Reinforced concrete',
            _f(t.rc, 3),
            'm³',
            hisFig('rc', _f(t.rc, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Plain concrete',
            _f(t.plain, 3),
            'm³',
            hisFig('plain', _f(t.plain, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Steel',
            _f(t.steel / 1000, 3),
            't',
            hisFig('steel', _f(t.steel / 1000, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Excavation',
            _f(t.exc, 2),
            'm³',
            hisFig('exc', _f(t.exc, 2)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Backfill',
            _f(t.back, 3),
            'm³',
            hisFig('back', _f(t.back, 3)),
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Formwork',
            _f(t.form, 3),
            'm²',
            hisFig('form', _f(t.form, 3)),
            'ARITHMETIC',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'WHAT THIS PAIR OF SHEETS DOES NOT CLAIM', [
          ReportShell.row(
            f,
            'Footing model',
            'not verified',
            '',
            'his own Footings sheet prints "review OPEN" and "footing code/model OPEN" beside these '
                'same twelve rows',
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
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'This sheet is his case, not the model: his twelve rows, rows 11 to 34 of his Footings '
          'sheet, through the same engine the previous sheet used, with his own summary figures '
          'printed beside the app ones so the two can be read against each other. It exists so a '
          'man can check the engine against a case he already trusts before he trusts it on his '
          'building.',
    );
  }
}
