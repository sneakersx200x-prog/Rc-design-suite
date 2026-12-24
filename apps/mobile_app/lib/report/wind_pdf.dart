// The wind sheet: the same rows the screen shows, printed.
//
// The rows come from lib/wind_card.dart, so the sheet cannot print a pressure
// without the gate that produced it and cannot lose a caveat the screen
// carries. That is the point of building it this way: a report that prints the
// number and drops the refusal beside it is the defect the wind page was
// written to avoid.

import 'package:pdf/widgets.dart' as pw;

import '../wind_card.dart';
import '../wind_engine.dart';
import '../wind_special.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class WindPdfReport {
  const WindPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.result,
    this.special,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final WindResult result;
  final WindCaseResult? special;

  /// The tag a row carries on paper. A number read from a printed table is
  /// CODE-VERIFIED; a refusal is INVALID INPUT; a caveat is REVIEW, because a
  /// caveat is a question the reader has to answer and not a failure.
  static String tagOf(WindRow r) {
    if (r.value == 'NOT COMPUTED') return 'INVALID INPUT';
    if (r.value.startsWith('WIND_') ||
        r.value.startsWith('K_') ||
        r.value.startsWith('CS_') ||
        r.value.startsWith('DSQRTQ') ||
        r.value.startsWith('CHIMNEY_') ||
        r.value.startsWith('FENCE_') ||
        r.value.startsWith('VAULT_') ||
        r.value.startsWith('TOWER_') ||
        r.value.startsWith('FRAME_') ||
        r.value.startsWith('CANOPY_') ||
        r.value.startsWith('CI_') ||
        r.value.startsWith('DOME_') ||
        r.value.startsWith('TABLE_') ||
        r.value.startsWith('CASE_')) {
      return 'INVALID INPUT';
    }
    if (r.isCaveat) return 'REVIEW';
    return 'CODE-VERIFIED';
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final rows = windCardRows(result, special: special);
    final path = result.path;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Wind',
      subtitle:
          'ECP 201-2012 · chapter 7 · V to q to k to the net on a surface',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Wind',
      showDrawing: false,
      drawing: (height) => pw.SizedBox(),
      meta: [
        ('q', path == null ? '-' : '${path.qKnm2.toStringAsFixed(3)} kN/m2'),
        ('V', path == null ? '-' : '${path.vMps.toStringAsFixed(1)} m/s'),
        ('k ext', path == null ? '-' : path.kExternal.toStringAsFixed(3)),
        ('k int', path == null ? '-' : path.kInternal.toStringAsFixed(3)),
        ('C_s', path == null ? '-' : path.cs.toStringAsFixed(3)),
        (
          'State',
          result.blocked
              ? 'NOT COMPUTED, ${result.refusals.length} refused'
              : 'COMPUTED',
        ),
      ],
      note:
          'The refusals are printed where the numbers would have been, in the '
          'same words the screen uses. A page that printed a pressure without '
          'the gate behind it would be worse than a blank one.',
      flow: [
        ReportShell.section(f, lang, 'WIND ON THE BUILDING', [
          for (final r in rows)
            ReportShell.row(
              f,
              lang,
              r.label,
              r.value,
              '',
              [r.source, r.note].where((x) => x.isNotEmpty).join('  ·  '),
              tagOf(r),
            ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'WHAT THIS PAGE DOES NOT DO', [
          for (final l in windLimits())
            ReportShell.row(f, lang, 'Limit', l, '', '', 'REVIEW'),
        ]),
      ],
    );
  }
}
