// The seismic sheet: the same rows the page shows, printed.
//
// The rows come from lib/seismic_card.dart, so the sheet cannot print a base
// shear without the clause behind it and cannot lose a refusal the screen
// carries. That is the point of building it this way: a sheet that prints
// F_b = 257.47 and drops the nine gates that could have stopped it is the
// defect the seismic page was written to avoid.
//
// Three sheets, not one: the chain with its inputs is the first, the storeys
// and the checks the second, and the assumptions with what the sheet does not
// do the third. Each time the paper was given one sheet fewer than it needed,
// the last section fell off the foot of the page and nothing said so: a section
// that is silently missing reads exactly like a section that had nothing to
// say. The subtitle of the second sheet still promised «limits» while the
// limits had gone, which is how this was found.

import 'package:pdf/widgets.dart' as pw;

import '../seismic_card.dart';
import '../seismic_engine.dart';
import 'arabic_shape.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class SeismicPdfReport {
  const SeismicPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.report,
    this.gates = const [],
    this.input,
  });

  /// How many sheets this report prints.
  static const int sheetCount = 3;

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final SeismicReport report;

  /// The questions the screen asks that the engine cannot: the period's
  /// source, and a storey row left half entered. They travel with the sheet,
  /// because on the screen they are what stands between him and a number.
  final List<SeismicGate> gates;

  /// What was typed into the page. The sheet prints it under the chain, so a
  /// reviewer can check the numbers above against the entry that produced
  /// them: a sheet that prints S_d without the soil class that set it is a
  /// sheet nobody can check. Null when the report is built without it, and
  /// then the section is left out rather than printed empty.
  final SeismicInput? input;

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

  /// The entry, as rows. The screen shows these as its own fields; on paper
  /// they are a table, because a printed answer without its entry cannot be
  /// reviewed. Each row keeps the clause that asks for the value, so a reader
  /// can go to the chapter for the table it came from.
  List<SeismicRow> _inputRows() {
    final i = input;
    if (i == null) return const [];
    final soil = i.soil;
    final imp = i.importance;
    final type = i.spectralType;
    final duct = i.ductility;
    final heights = i.storeys.map((s) => s.heightM).toSet();
    final storeys = i.storeys.isEmpty
        ? '-'
        : heights.length == 1
        ? '${i.storeys.length} x ${heights.first.toStringAsFixed(2)} m'
        : '${i.storeys.length} storeys';
    final l = i.planLengthM;
    final b = i.planWidthM;
    return [
      SeismicRow(
        label: 'The place',
        value: i.place ?? 'read from the map',
        source: i.place == null ? 'Figure 8-1 p.118' : 'Table (8-2-b) p.119',
      ),
      SeismicRow(
        label: 'The soil class',
        value: soil == null ? '-' : soil.name.toUpperCase(),
        source: 'Table (8-3) p.123',
      ),
      SeismicRow(
        label: 'The importance group',
        value: imp == null ? '-' : const ['I', 'II', 'III', 'IV'][imp.index],
        source: 'Table (8-9) p.149',
      ),
      SeismicRow(
        label: 'The spectral type',
        value: type == null
            ? '-'
            : (type == SpectralType.type1 ? '(1)' : '(2)'),
        source: '8-4-2-1-3 p.120',
      ),
      SeismicRow(
        label: 'The ductility',
        value: duct == null
            ? '-'
            : switch (duct) {
                DuctilityLevel.adequate => 'adequate',
                DuctilityLevel.limited => 'limited',
                DuctilityLevel.belowLimited => 'below limited',
              },
        source: 'Table (8-8) p.155',
      ),
      SeismicRow(label: 'The storeys', value: storeys, source: '8-7-1 p.134'),
      SeismicRow(
        label: 'The plan',
        value: l == null || b == null
            ? '-'
            : 'L ${l.toStringAsFixed(1)} x B ${b.toStringAsFixed(1)} m',
        source: 'eq (8-15) p.135 and 8-8-2-6 p.152',
      ),
      SeismicRow(
        label: 'The period from',
        value: i.periodSource == PeriodSource.codeFormula
            ? 'the code formula'
            : 'the analysis',
        source: 'annex 8-B p.156 and 8-4-2-6 p.126',
      ),
    ];
  }

  /// The two sheets of this member: the numbers, then what the run concluded
  /// and what it does not carry. Two, not three: a sheet with six storey rows
  /// and three checks on it was four-fifths white, and a page that is mostly
  /// white reads as a page that failed to fill.
  List<pw.Page> pages(
    ReportFonts f,
    pw.Document doc, {
    int firstSheet = 1,
    int sheetCount = 3,
  }) {
    final v = report.values;
    // The sheet prints the R the engine used, which is 4.25 while the
    // detailing of the grade is not in the build (6-8-2-1). The detailing list
    // itself is on the screen and not on this sheet yet: the sheet has two
    // pages and its second one is already full, and a page that silently drops
    // its last rows is worse than a page that does not claim them.
    final limits = seismicLimitRows(t: (s) => s);

    // The screen wraps every Latin run in an isolate pair so the bidi
    // algorithm cannot reorder it. Neither report font has those code points,
    // so on paper they would print as boxes; they are formatting, not text.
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
      lang,
      paper(r.label),
      paper(r.value),
      '',
      [r.source, r.note].where((x) => x.isNotEmpty).map(paper).join('  ·  '),
      seismicTagOf(r),
    );

    final numbers = v == null
        ? seismicGateRows(gates, t: (s) => s)
        : seismicChainRows(report, t: (s) => s);

    return [
      ReportShell.page(
        sheetNumber: firstSheet,
        sheetCount: sheetCount,
        f: f,
        lang: lang,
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
          ReportShell.section(f, lang, 'THE CHAIN', [
            for (final r in numbers) rowOf(r),
          ]),
          if (_inputRows().isNotEmpty)
            ReportShell.section(f, lang, 'THE INPUTS', [
              for (final r in _inputRows()) rowOf(r),
            ]),
        ],
      ),
      ReportShell.page(
        sheetNumber: firstSheet + 1,
        sheetCount: sheetCount,
        f: f,
        lang: lang,
        member: 'Seismic (storeys and checks)',
        subtitle: 'ECP 201-2012 · chapter 8 · the storey forces, the checks, and what is not carried',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Seismic',
        showDrawing: false,
        drawing: (height) => pw.SizedBox(),
        meta: _meta(),
        note:
            'Storey forces top down, one line per storey; each check carries '
            'the limit the chapter states, and every gap is named.',
        flow: [
          if (v != null)
            ReportShell.section(f, lang, 'THE STOREYS', [
              for (final r in seismicStoreyTableRows(report, t: (s) => s))
                rowOf(r),
            ]),
          if (report.checks.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            ReportShell.section(f, lang, 'THE CHECKS', [
              // The verdict and the description are both Latin here: a line
              // that mixes Arabic with a Latin symbol is a line the PDF writer
              // jumbles, and the check description is the one that carries the
              // numbers he checks.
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
        lang: lang,
        member: 'Seismic (assumptions and limits)',
        subtitle: 'ECP 201-2012 · chapter 8 · what the numbers assume and what is not carried',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Seismic',
        showDrawing: false,
        drawing: (height) => pw.SizedBox(),
        meta: _meta(),
        note:
            'Every assumption the calculation made, said out loud, and every '
            'part of the chapter this sheet does not carry - each with the '
            'clause and page it would have come from.',
        flow: [
          if (report.notes.isNotEmpty) ...[
            ReportShell.section(f, lang, 'ASSUMPTIONS ON THE RECORD', [
              for (final n in report.notes)
                ReportShell.row(f, lang, 'Note', paper(n), '', '', 'REVIEW'),
            ]),
            pw.SizedBox(height: 8),
          ],
          ReportShell.section(f, lang, 'WHAT THIS SHEET DOES NOT DO', [
            for (final r in limits) rowOf(r),
            // The language, said out loud on the paper: this sheet prints its
            // own words in English because the PDF writer shapes Arabic letter
            // by letter and is not a bidi engine.
            ReportShell.row(
              f,
              lang,
              "The sheet's language",
              '',
              '',
              'A sheet is set in one language from top to bottom, the one the '
                  'document was given, so no line is half of each. The screen '
                  'follows the interface language and the sheet does not: they '
                  'are two choices and either can be the other.',
              'REVIEW',
            ),
          ]),
        ],
      ),
    ];
  }
}
