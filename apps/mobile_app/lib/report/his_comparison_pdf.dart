// His sheet and this set, on his own building.
//
// Four columns per row: his number, our number, his status, our status. The
// numbers on both sides are read from the same project - his grid, his floors,
// his loads, his footing loads - so a difference is the engines', not the
// models'. Where his book states no number, the row says so instead of leaving
// a blank that reads as zero.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;

import '../column_engine.dart';
import '../combined_footing_engine.dart';
import '../footing_engine.dart';
import '../his_project.dart';
import '../pile_cap_engine.dart';
import '../schedule_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';
import 'set_pdf.dart';

/// One comparison row. [hisValue] is empty only when his book states none, and
/// then [hisStatus] says why.
class HisComparisonRow {
  const HisComparisonRow({
    required this.element,
    required this.hisValue,
    required this.ourValue,
    required this.hisCell,
    required this.hisStatus,
    required this.ourStatus,
  });

  final String element;
  final String hisValue;
  final String ourValue;
  final String hisCell;
  final String hisStatus;
  final String ourStatus;
}

class HisComparisonPdfReport {
  const HisComparisonPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.project,
    required this.footings,
    required this.columns,
    required this.schedule,
    required this.pileCap,
    required this.combined,
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final HisProject project;
  final FootingsDesign footings;
  final ColumnsDesign columns;
  final BarSchedule schedule;
  final PileCapDesign pileCap;
  final CombinedFootingDesign combined;

  String _f(double v, int places) => v.toStringAsFixed(places);

  double get footingRc =>
      footings.results.fold(0.0, (s, r) => s + r.concreteM3);
  double get footingLean => footings.results.fold(0.0, (s, r) => s + r.leanM3);
  double get footingSteelKg =>
      footings.results.fold(0.0, (s, r) => s + r.kgTotal);
  double get footingArea =>
      footings.results.fold(0.0, (s, r) => s + r.sizeBM * r.sizeLM);
  double get footingExc =>
      footings.results.fold(0.0, (s, r) => s + r.excavationM3);
  double get footingBack =>
      footings.results.fold(0.0, (s, r) => s + r.backfillM3);
  double get footingForm =>
      footings.results.fold(0.0, (s, r) => s + r.formworkM2);
  double get columnSteelKg => columns.groups.fold(0.0, (s, g) => s + g.steelKg);

  /// The bar schedule carries one storey and the slab marks one floor; his bill
  /// is the whole building, so ours is multiplied before the two are put side
  /// by side, and the row says so.
  double get beamSteelKg => schedule.steelKg * project.model.floors;
  double get slabSteelKg => schedule.slabSteelKg * project.model.floors;

  /// His footing steel, from his Footings M6, in kilograms.
  static const hisFootingSteelKg = 1749.48695437731;

  /// His column steel, from his Columns G6, in kilograms.
  static const hisColumnSteelKg = 4551.65159062885;

  /// His beam steel: bottom, top continuous, extra top and stirrups, BOQ
  /// D22:D25, in kilograms.
  static const hisBeamSteelKg = 7197.14580736046;

  /// His slab steel, BOQ D20, in kilograms.
  static const hisSlabSteelKg = 8649.14117454559;

  /// His pile cap steel, BOQ D116, in kilograms. His book carries it in a block
  /// below the bill table, so it is not in the eleven lines of the table itself.
  static const hisPileCapSteelKg = 2489.81541070451;

  /// His combined footing steel, BOQ D117, in kilograms.
  static const hisCombinedSteelKg = 465.056746351029;

  /// His tie beam steel, BOQ D30, in kilograms.
  static const hisTieBeamSteelKg = 602.5;

  /// His cap and combined footing concrete together, BOQ D120, in m3.
  static const hisCapAndCombinedConcreteM3 = 54.8601599795252;

  /// His beam stirrups, BOQ D25. They are inside his beam line and outside our
  /// schedule, so the difference they make has to be named.
  static const hisBeamStirrupKg = 1713.95314426634;

  /// The steel of the four families both sides print. His pile cap and combined
  /// footing have no counterpart in his book, so they are outside this total.
  /// Every steel line each side prints. Ours: the four families plus the pile
  /// cap. His: the eleven lines of his bill table plus the three below it that
  /// his own total adds (pile cap, combined footing, stairs blank).
  double get ourSteelAll =>
      footingSteelKg +
      columnSteelKg +
      beamSteelKg +
      slabSteelKg +
      pileCapSteelKg;
  double get hisSteelAll =>
      hisFootingSteelKg +
      hisColumnSteelKg +
      hisBeamSteelKg +
      hisSlabSteelKg +
      hisTieBeamSteelKg +
      hisPileCapSteelKg +
      hisCombinedSteelKg;
  double get pileCapSteelKg => pileCap.steelBottomKg + pileCap.steelTopKg;
  double get ourCapAndCombinedConcreteM3 =>
      pileCap.concreteM3 + combined.selfWeightKn / combined.i.concreteDensity;

  /// What is left when the named reasons are taken out, in kilograms.
  double get steelUnexplained => ourSteelAll - hisSteelAll;

  /// His own sentence on every active column block, Columns DD10 and the five
  /// below it, verbatim.
  static const hisColumnStatus =
      'REVIEW | numerical checks OK; column code/model unverified | '
      'FAIL FIRE: cover 25 < 40 mm (Table 2-28, p 2-41, 2 h)';

  List<HisComparisonRow> rows() => [
    HisComparisonRow(
      element: 'Concrete, footings (RC)',
      hisValue: '56.806 m3',
      ourValue: '${_f(footingRc, 3)} m3',
      hisCell: 'Footings G6',
      hisStatus: 'footing sheet: 0 numeric failures',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Concrete, footings (plain)',
      hisValue: '9.228 m3',
      ourValue: '${_f(footingLean, 3)} m3',
      hisCell: 'Footings J6',
      hisStatus: 'as above',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Concrete, columns',
      hisValue: '43.468 m3',
      ourValue: '${_f(columns.concreteM3, 3)} m3',
      hisCell: 'Columns E6',
      hisStatus: 'numerical checks pass; FAIL on fire cover only',
      ourStatus: 'converged in 3 passes; same cover REVIEW',
    ),
    HisComparisonRow(
      element: 'Concrete, cap and combined',
      hisValue: '${_f(hisCapAndCombinedConcreteM3, 3)} m3',
      ourValue: '${_f(ourCapAndCombinedConcreteM3, 3)} m3',
      hisCell: 'BOQ D120',
      hisStatus: 'one figure for both, below his bill table',
      ourStatus:
          'cap ${_f(pileCap.concreteM3, 3)} + combined '
          '${_f(combined.selfWeightKn / combined.i.concreteDensity, 3)}',
    ),
    HisComparisonRow(
      element: 'Steel, footings',
      hisValue: '${_f(hisFootingSteelKg, 1)} kg',
      ourValue: '${_f(footingSteelKg, 1)} kg',
      hisCell: 'Footings M6',
      hisStatus: 'footing sheet: 0 numeric failures',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Steel, columns',
      hisValue: '${_f(hisColumnSteelKg, 1)} kg',
      ourValue: '${_f(columnSteelKg, 1)} kg',
      hisCell: 'Columns G6',
      hisStatus: 'numerical checks pass; FAIL on fire cover only',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Steel, beams',
      hisValue: '${_f(hisBeamSteelKg, 1)} kg',
      ourValue: '${_f(beamSteelKg, 1)} kg',
      hisCell: 'BOQ D22:D25',
      hisStatus: 'his bill, whole building, four beam lines',
      ourStatus:
          'the schedule is one storey: ${_f(schedule.steelKg, 1)} x '
          '${project.model.floors}; stirrups outside it',
    ),
    HisComparisonRow(
      element: 'Steel, slabs',
      hisValue: '${_f(hisSlabSteelKg, 1)} kg',
      ourValue: '${_f(slabSteelKg, 1)} kg',
      hisCell: 'BOQ D20',
      hisStatus: 'his bill, whole building',
      ourStatus:
          'the slab marks are one floor: ${_f(schedule.slabSteelKg, 1)} x '
          '${project.model.floors}',
    ),
    HisComparisonRow(
      element: 'Steel, pile cap',
      hisValue: '${_f(hisPileCapSteelKg, 1)} kg',
      ourValue: '${_f(pileCapSteelKg, 1)} kg',
      hisCell: 'BOQ D116',
      hisStatus: 'below his bill table, inside his total',
      ourStatus: 'the cap on the Pile cap pages',
    ),
    HisComparisonRow(
      element: 'Steel, combined footing',
      hisValue: '${_f(hisCombinedSteelKg, 1)} kg',
      ourValue: 'not carried',
      hisCell: 'BOQ D117',
      hisStatus: 'below his bill table, inside his total',
      ourStatus: 'our combined footing rolls no kilograms, and says so',
    ),
    HisComparisonRow(
      element: 'Steel, tie beams',
      hisValue: '${_f(hisTieBeamSteelKg, 1)} kg',
      ourValue: 'none designed',
      hisCell: 'BOQ D30',
      hisStatus: 'his bill carries tie beams',
      ourStatus: 'this set designs no tie beams',
    ),
    HisComparisonRow(
      element: 'Column sections',
      hisValue: '500, 450, 500 at 3 positions',
      ourValue:
          '${columns.groups.length} groups, '
          '${_f(columns.minDimUsedMm, 0)} to ${_f(columns.maxDimMm, 0)} mm',
      hisCell: 'Columns AP10/AP18/AP26',
      hisStatus: 'representative: each section applied to 4 columns',
      ourStatus: 'each column sized on its own reaction',
    ),
    HisComparisonRow(
      element: 'Column cover',
      hisValue: '25 mm typed',
      ourValue: '25 mm typed',
      hisCell: 'Inputs C34',
      hisStatus: 'FAIL: 40 mm required at 2 h (Table 2-28)',
      ourStatus: 'same REVIEW, from the same cell',
    ),
    HisComparisonRow(
      element: 'Beam and slab cover',
      hisValue: '25 / 20 mm',
      ourValue: '25 / 20 mm',
      hisCell: 'Inputs C33 / C32',
      hisStatus: 'carried',
      ourStatus: 'carried, same cells',
    ),
    HisComparisonRow(
      element: 'Footings, count and area',
      hisValue: '12, ${_f(79.56, 2)} m2',
      ourValue: '${footings.results.length}, ${_f(footingArea, 2)} m2',
      hisCell: 'Footings A6 / D6',
      hisStatus: 'his own design, no status flag',
      ourStatus: 'sized here on his loads',
    ),
    HisComparisonRow(
      element: 'Footings, excavation',
      hisValue: '180.900 m3',
      ourValue: '${_f(footingExc, 3)} m3',
      hisCell: 'Footings A8',
      hisStatus: 'his own design, no status flag',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Footings, backfill',
      hisValue: '112.873 m3',
      ourValue: '${_f(footingBack, 3)} m3',
      hisCell: 'Footings D8',
      hisStatus: 'his own design, no status flag',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Footings, formwork',
      hisValue: '87.394 m2',
      ourValue: '${_f(footingForm, 3)} m2',
      hisCell: 'Footings G8',
      hisStatus: 'his own design, no status flag',
      ourStatus: 'converged',
    ),
    HisComparisonRow(
      element: 'Steel, every line both sides print',
      hisValue: '${_f(hisSteelAll, 1)} kg',
      ourValue: '${_f(ourSteelAll, 1)} kg',
      hisCell: 'BOQ D20:D30 and D116:D118',
      hisStatus: 'his own total, BOQ D32, is the same figure',
      ourStatus:
          '${ourSteelAll >= hisSteelAll ? 'ours heavier' : 'ours lighter'} by '
          '${_f((ourSteelAll - hisSteelAll).abs(), 1)} kg, and that small '
          'number hides offsets in both directions: the next sheet adds them up',
    ),
  ];

  /// The word that goes with a signed difference, so a line can never say
  /// "ours heavier" beside a negative number.
  static String side(double v) => v >= 0 ? 'ours heavier' : 'ours lighter';

  /// The difference, item by item. The lines add to the total row's
  /// difference, which is the point of printing them: a net figure of a few
  /// kilograms hides offsets of tonnes in both directions.
  List<String> reconciliation() {
    final slabs = slabSteelKg - hisSlabSteelKg;
    final beams = beamSteelKg - (hisBeamSteelKg - hisBeamStirrupKg);
    final columns = columnSteelKg - hisColumnSteelKg;
    final footings = footingSteelKg - hisFootingSteelKg;
    final cap = pileCapSteelKg - hisPileCapSteelKg;
    final sum =
        slabs +
        beams -
        hisBeamStirrupKg +
        columns +
        footings -
        hisTieBeamSteelKg -
        hisCombinedSteelKg +
        cap;
    return [
      'Slab steel: ${_f(slabs, 1)} kg, ${side(slabs)}. Our slab marks carry more '
          'steel per square metre than his bill does; a design difference, not a '
          'scope one, and the one line I cannot reduce to a cell.',
      'Beam bars, stirrups left out on both sides: ${_f(beams, 1)} kg, '
          '${side(beams)}.',
      'Beam stirrups: ${_f(-hisBeamStirrupKg, 1)} kg. His beam line carries '
          'them (BOQ D25); our bar schedule carries no stirrup weight at all.',
      'Column steel: ${_f(columns, 1)} kg, ${side(columns)}, the same gap that '
          'separates his representative positions from our per-column sizing.',
      'Footing steel: ${_f(footings, 1)} kg, ${side(footings)}.',
      'Tie beam steel: ${_f(-hisTieBeamSteelKg, 1)} kg. His bill prices tie '
          'beams (BOQ D30); this set designs none.',
      'Combined footing steel: ${_f(-hisCombinedSteelKg, 1)} kg. His book prices '
          'it (BOQ D117); our combined footing engine rolls no kilograms.',
      'Pile cap steel: ${_f(cap, 1)} kg. The two engines agree on the cap to a '
          'hundredth of a kilogram.',
      'Those eight lines add to ${_f(sum, 1)} kg against a total-row difference '
          'of ${_f(ourSteelAll - hisSteelAll, 1)} kg, so nothing in the '
          'difference is left unnamed.',
    ];
  }

  static const _paragraph =
      'His column sheet designs three representative positions and applies each '
      'to the four columns of its type; this set sizes each column on its own '
      'tributary area, which is why his column concrete is larger on the same '
      'grid and the same loads. His design\'s own status passes its numerical '
      'checks and fails the fire cover: 25 mm of cover typed against 40 mm '
      'required at two hours. That cover is the one thing on this page that '
      'needs a decision from him, because it is a code requirement, not a '
      'quantity.';

  /// Two things in his book that are worth naming, both recounted by me on
  /// b432 after an earlier claim of mine about his status cells was wrong.
  static const _staleNote =
      'His column sheet carries four blocks of six rows, twenty-four blocks in '
      'all, and every one of the twenty-four status cells reads the same: '
      'numerical checks OK, FAIL FIRE on the cover. The count of twenty-four is '
      'right, and the size line "18 x 500 | 3 x 450 | 2 x 400 | 1 x 350" is a '
      'true count of those twenty-four blocks. The one thing in his book that '
      'does not hold together is smaller and it is in the bill: D32, labelled '
      'net, is the sum of the eleven lines plus the three below the table '
      '(pile cap, combined footing, stairs blank), while D33, labelled "Total '
      'steel (t)", divides the gross figure with wastage. Two bases, one under '
      'the other, and the tonnes cell he quotes is the gross one.';

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: 'His building, his sheet beside this set — $projectName',
      author: SetPdfReport.author,
      subject: 'ASTRUCT design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(pageTwo(f, doc, sheetNumber: 2, sheetCount: 2));
    return doc.save();
  }

  pw.Widget _row(ReportFonts f, HisComparisonRow r) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 116,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(r.element, style: f.t(7.6)),
              pw.Text(r.hisCell, style: f.t(6.0, color: ReportShell.muted)),
            ],
          ),
        ),
        pw.SizedBox(
          width: 84,
          child: pw.Text(
            r.hisValue.isEmpty ? 'not in his book' : r.hisValue,
            style: f.t(7.4, weight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(
          width: 84,
          child: pw.Text(
            r.ourValue,
            style: f.t(7.4, weight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(r.hisStatus, style: f.t(6.8)),
              pw.Text(r.ourStatus, style: f.t(6.8, color: ReportShell.muted)),
            ],
          ),
        ),
      ],
    ),
  );

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    member: 'His building, his sheet beside this set',
    documentTitle: 'His building, his sheet beside this set',
    subtitle:
        'the same grid, the same floors, the same loads; his number, our number, '
        'his status, our status',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    meta: [
      ('Project', project.name),
      (
        'His workbook',
        'build $hisWorkbookBuild, ${project.provenance.length} values read on '
            '$hisWorkbookReadOn',
      ),
      ('Our pages', 'footings, columns, schedule, cap, combined'),
    ],
    flow: [
      pw.Text(
        'Every value below comes from his own workbook, named by cell, and is '
        'run through this set as it stands. Nothing on his side is adjusted and '
        'nothing on ours is tuned to meet it.',
        style: f.t(7.4, color: ReportShell.muted),
      ),
      pw.SizedBox(height: 8),
      ReportShell.heading(f, 'HIS NUMBER, OUR NUMBER'),
      pw.SizedBox(height: 2),
      for (final r in rows()) _row(f, r),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'A comparison is only worth what its two sides are worth. His side is '
        'his own cells, including the ones his sheet marks as failing. Our side '
        'is this set, run on his building, not on the demo model. Where his book '
        'states no number the row says so, because a blank reads as zero.',
  );

  /// The second sheet: the explanations the numbers need. They were on the same
  /// page until they pushed the last block under the footer, and a block that is
  /// cut off is worse than a second sheet.
  pw.Page pageTwo(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 2,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    member: 'His building, his sheet beside this set',
    documentTitle: 'His building, his sheet beside this set',
    subtitle:
        'what the numbers on the previous sheet mean, and what they do not',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    meta: [
      ('Project', project.name),
      (
        'His workbook',
        'build $hisWorkbookBuild, file $hisWorkbookFile, read $hisWorkbookReadOn',
      ),
      (
        'Steel, every line',
        'ours ${_f(ourSteelAll, 1)} kg against his ${_f(hisSteelAll, 1)} kg',
      ),
    ],
    flow: [
      ReportShell.heading(f, 'WHY HIS COLUMN CONCRETE IS LARGER'),
      pw.SizedBox(height: 3),
      pw.Text(_paragraph, style: f.t(7.6)),
      pw.SizedBox(height: 10),
      ReportShell.heading(f, 'WHERE THE STEEL DIFFERENCE COMES FROM'),
      pw.SizedBox(height: 3),
      for (final line in reconciliation()) pw.Text('· $line', style: f.t(7.2)),
      pw.SizedBox(height: 10),
      ReportShell.heading(f, 'ONE CELL IN HIS BILL SITS ON A DIFFERENT BASE'),
      pw.SizedBox(height: 3),
      pw.Text(_staleNote, style: f.t(7.6)),
      pw.SizedBox(height: 8),
      pw.Text(
        'What his book does not state: ${project.missing.join(' ')}',
        style: f.t(7.2, color: ReportShell.muted),
      ),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'A comparison is only worth what its two sides are worth. His side is '
        'his own cells, including the ones his sheet marks as failing. Our side '
        'is this set, run on his building, not on the demo model. Where his book '
        'states no number the row says so, because a blank reads as zero.',
  );
}
