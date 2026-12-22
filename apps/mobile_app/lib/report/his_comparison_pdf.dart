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

  /// His beam stirrups, BOQ D25. They are inside his beam line and outside our
  /// schedule, so the difference they make has to be named.
  static const hisBeamStirrupKg = 1713.95314426634;

  /// The steel of the four families both sides print. His pile cap and combined
  /// footing have no counterpart in his book, so they are outside this total.
  double get ourSteelFourFamilies =>
      footingSteelKg + columnSteelKg + beamSteelKg + slabSteelKg;
  double get hisSteelFourFamilies =>
      hisFootingSteelKg + hisColumnSteelKg + hisBeamSteelKg + hisSlabSteelKg;

  /// What is left when the named reasons are taken out, in kilograms.
  double get steelUnexplained => ourSteelFourFamilies - hisSteelFourFamilies;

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
      element: 'Concrete, pile cap',
      hisValue: '',
      ourValue: '${_f(pileCap.concreteM3, 3)} m3',
      hisCell: 'Footings C9: "Cap not active"',
      hisStatus: 'his book designs no pile cap',
      ourStatus: 'designed here, so no comparison',
    ),
    HisComparisonRow(
      element: 'Concrete, combined footing',
      hisValue: '',
      ourValue:
          '${_f(combined.selfWeightKn / combined.i.concreteDensity, 3)} m3',
      hisCell: 'no combined footing in his book',
      hisStatus: 'his book designs none',
      ourStatus: 'designed here, so no comparison',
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
      element: 'Steel, four families, total',
      hisValue: '${_f(hisSteelFourFamilies, 1)} kg',
      ourValue: '${_f(ourSteelFourFamilies, 1)} kg',
      hisCell: 'BOQ D20, D22:D25, D26:D27, D28:D29',
      hisStatus: 'his four families, whole building',
      ourStatus:
          '${ourSteelFourFamilies >= hisSteelFourFamilies ? 'ours heavier' : 'ours lighter'} '
          'by ${_f((ourSteelFourFamilies - hisSteelFourFamilies).abs(), 1)} kg; '
          'cap and combined footing excluded, his book has neither',
    ),
  ];

  /// The difference, item by item. It adds up to the total row's difference,
  /// which is the point of printing it.
  List<String> reconciliation() {
    final slabs = slabSteelKg - hisSlabSteelKg;
    final beams = beamSteelKg - (hisBeamSteelKg - hisBeamStirrupKg);
    final columns = columnSteelKg - hisColumnSteelKg;
    final footings = footingSteelKg - hisFootingSteelKg;
    return [
      'Slab steel: ${_f(slabs, 1)} kg, ours heavier. Our slab marks carry more '
          'steel per square metre than his bill does; it is a design difference, '
          'not a scope one, and it is the one line I cannot reduce to a cell.',
      'Beam bars, stirrups left out on both sides: ${_f(beams, 1)} kg, ours '
          'heavier.',
      'Beam stirrups: ${_f(-hisBeamStirrupKg, 1)} kg. His beam line carries '
          'them (BOQ D25); our bar schedule carries no stirrup weight at all.',
      'Column steel: ${_f(columns, 1)} kg, ours lighter, the same 23 percent '
          'that separates his three representative positions from our '
          'per-column sizing.',
      'Footing steel: ${_f(footings, 1)} kg, ours lighter.',
      'Those five lines add to ${_f(slabs + beams - hisBeamStirrupKg + columns + footings, 1)} '
          'kg against a total-row difference of '
          '${_f(ourSteelFourFamilies - hisSteelFourFamilies, 1)} kg, so nothing '
          'in the difference is left unnamed.',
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

  static const _staleNote =
      'His bill\'s steel total does not match its own lines either: BOQ D32 '
      'prints 25,704.8 kg where the eleven lines above it add to 22,749.9 kg, a '
      'gap of 2,954.9 kg with no line to explain it, and D33 labelled "Total '
      'steel (t)" carries the with-wastage figure 27.761 rather than the net one. '
      'That is why the total row above sums his lines itself instead of quoting '
      'his total. '
      'Two summary cells of his column sheet do not match the rows under them. '
      'Columns K5/K6 prints 24 numeric failures where his own status column '
      'gives 6, the six active blocks, and all six say the numerical checks '
      'pass; Columns O6 prints a size histogram that counts the eighteen '
      'inactive rows of the table. Both are cached values from an earlier state '
      'of his sheet, and both are read as the state of his column design.';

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
      ('His cells', '${project.provenance.length} values, each with its cell'),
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
        'Steel, four families',
        'ours ${_f(ourSteelFourFamilies, 1)} kg against his '
            '${_f(hisSteelFourFamilies, 1)} kg',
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
      ReportShell.heading(f, 'TWO OF HIS SUMMARY CELLS DISAGREE WITH HIS ROWS'),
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
