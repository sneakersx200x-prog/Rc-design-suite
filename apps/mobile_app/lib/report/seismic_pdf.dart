// The seismic sheet: the same rows the page shows, printed.
//
// The rows come from lib/seismic_card.dart, so the sheet cannot print a base
// shear without the clause behind it and cannot lose a refusal the screen
// carries. That is the point of building it this way: a sheet that prints
// F_b = 257.47 and drops the nine gates that could have stopped it is the
// defect the seismic page was written to avoid.
//
// Two sheets, not one: the chain with the storeys is one, the checks, the
// assumptions and what the sheet does not do is the other. A single sheet lost
// the last section off the foot of the page, and a section that is silently
// missing reads exactly like a section that had nothing to say.

import 'package:pdf/widgets.dart' as pw;

import '../seismic_card.dart';
import '../seismic_engine.dart';
import 'arabic_shape.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class SeismicPdfReport {
  const SeismicPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.report,
    this.gates = const [],
  });

  /// How many sheets this report prints.
  static const int sheetCount = 3;

  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final SeismicReport report;

  /// The questions the screen asks that the engine cannot: the period's
  /// source, and a storey row left half entered. They travel with the sheet,
  /// because on the screen they are what stands between him and a number.
  final List<SeismicGate> gates;

  List<(String, String)> _meta() {
    final v = report.values;
    return [
      ('F_b', v == null ? '-' : '${v.baseShearKN.toStringAsFixed(2)} kN'),
      ('S_d', v == null ? '-' : '${v.sdG.toStringAsFixed(4)} g'),
      ('T₁', v == null ? '-' : '${v.periodS.toStringAsFixed(4)} s'),
      ('θ', v == null ? '-' : v.thetaMax.toStringAsFixed(3)),
      ('R', v == null ? '-' : v.r.toStringAsFixed(2)),
      ('R_f', v == null ? '-' : v.foundationR.toStringAsFixed(2)),
      (
        'State',
        gates.isNotEmpty
            ? 'NOT COMPUTED, ${gates.length} open'
            : (report.status == SeismicStatus.failed
                  ? 'A CHECK FAILS'
                  : 'COMPUTED'),
      ),
    ];
  }

  /// The two sheets of this member.
  List<pw.Page> pages(
    ReportFonts f,
    pw.Document doc, {
    int firstSheet = 1,
    int sheetCount = 3,
  }) {
    final v = report.values;
    final rows = seismicCardRows(report, gates: gates, t: (s) => s);
    final chain = rows.where((r) => r.kind != SeismicRowKind.notBuilt).toList();
    final limits = rows
        .where((r) => r.kind == SeismicRowKind.notBuilt)
        .toList();

    // The screen wraps every Latin run in an isolate pair so the bidi
    // algorithm cannot reorder it. Neither report font has those code points,
    // so on paper they would print as boxes; they are formatting, not text, and
    // the sheet drops them.
    String paper(String s) => shapeArabic(
      s
          .replaceAll('\u2066', '')
          .replaceAll('\u2067', '')
          .replaceAll('\u2068', '')
          .replaceAll('\u2069', '')
          .replaceAll('\u200e', '')
          .replaceAll('\u200f', ''),
    );

    pw.Widget rowOf(SeismicRow r) => ReportShell.row(
      f,
      paper(r.label),
      paper(r.value),
      '',
      [r.source, r.note].where((x) => x.isNotEmpty).map(paper).join('  ·  '),
      seismicTagOf(r),
    );

    return [
      ReportShell.page(
        sheetNumber: firstSheet,
        sheetCount: sheetCount,
        f: f,
        member: 'Seismic',
        subtitle: 'ECP 201-2012 · chapter 8 · the zone to the base shear and the storey forces',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Seismic',
        showDrawing: false,
        drawing: (height) => pw.SizedBox(),
        meta: _meta(),
        note:
            'Every line names the clause and the page it came from in ECP 201 '
            '(2012) chapter 8. A missing input is printed where the number '
            'would have been, with the clause that asks for it, and nothing '
            'under it was filled in with a plausible number.',
        flow: [
          ReportShell.section(f, 'THE CHAIN', [
            for (final r in chain) rowOf(r),
          ]),
        ],
      ),
      ReportShell.page(
        sheetNumber: firstSheet + 1,
        sheetCount: sheetCount,
        f: f,
        member: 'Seismic (storeys and checks)',
        subtitle: 'ECP 201-2012 · chapter 8 · the storey forces and the checks',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Seismic',
        showDrawing: false,
        drawing: (height) => pw.SizedBox(),
        meta: _meta(),
        note:
            'The storey forces are printed top down, one line per storey, and '
            'the checks carry the limit the chapter states. A check that fails '
            'is printed in the same row as the number that failed.',
        flow: [
          if (v != null)
            ReportShell.section(f, 'THE STOREYS', [
              for (final r in seismicStoreyTableRows(report, t: (s) => s))
                rowOf(r),
            ]),
          if (report.checks.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            ReportShell.section(f, 'THE CHECKS', [
              for (final r in seismicCheckRows(
                report,
                t: (s) => s,
                latinNote: true,
              ))
                rowOf(r),
            ]),
          ],
        ],
      ),
      ReportShell.page(
        sheetNumber: firstSheet + 2,
        sheetCount: sheetCount,
        f: f,
        member: 'Seismic (assumptions and limits)',
        subtitle: 'ECP 201-2012 · chapter 8 · what the run assumed and what it does not carry',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Seismic',
        showDrawing: false,
        drawing: (height) => pw.SizedBox(),
        meta: _meta(),
        note:
            'The assumptions the run recorded are printed here in its own '
            'words, and the parts of the chapter this sheet does not carry are '
            'named every time: a page that prints a base shear and drops what '
            'it did not check reads as complete.',
        flow: [
          if (report.notes.isNotEmpty)
            ReportShell.section(f, 'ASSUMPTIONS ON THE RECORD', [
              for (final n in report.notes)
                ReportShell.row(f, 'Note', paper(n), '', '', 'REVIEW'),
            ]),
          pw.SizedBox(height: 8),
          ReportShell.section(f, 'WHAT THIS SHEET DOES NOT DO', [
            for (final r in limits) rowOf(r),
          ]),
        ],
      ),
    ];
  }
}
