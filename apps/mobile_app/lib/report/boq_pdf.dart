// The bill of quantities: what the set's own designs add up to, per family.
//
// Every quantity on this page is summed from the designs the pages in this set
// print, and each row names the sheets it came from. Nothing is measured off a
// drawing here and nothing is typed: a quantity that has no design behind it is
// not printed at all, it is listed at the foot as not carried, because a bill
// with a guessed line is worse than a bill with a missing one.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;

import '../boq_rates.dart';
import '../column_engine.dart';
import '../combined_footing_engine.dart';
import '../footing_engine.dart';
import '../pile_cap_engine.dart';
import '../schedule_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';
import 'set_pdf.dart';

/// One printed line of the bill. [amount] is the same quantity in the
/// section's own unit, kept beside the printed string so a test can add the
/// lines up and check them against the total the page prints.
class BoqLine {
  const BoqLine(
    this.label,
    this.value,
    this.unit,
    this.source,
    this.amount, {
    this.tag = 'ARITHMETIC',
    this.isTotal = false,
    this.wastePct = 0,
  });

  final String label;
  final String value;
  final String unit;
  final String source;
  final double amount;
  final String tag;
  final bool isTotal;

  /// The allowance this line is bought with, as a percentage of [amount]. Zero
  /// on a line the sheet puts no allowance on.
  final double wastePct;

  /// The number the page prints, in the unit it prints. A total in tonnes is
  /// held in kilograms so it can be added to its parts.
  double get printedAmount => unit == 't' ? amount / 1000 : amount;

  /// [amount] with the allowance on top, in the same unit [amount] is held in.
  double get grossAmount => amount * (1 + wastePct / 100);

  /// The same, in the unit the page prints.
  double get printedGrossAmount =>
      unit == 't' ? grossAmount / 1000 : grossAmount;

  /// The second figure on the line, or empty when the line carries no
  /// allowance. It is printed with the same number of decimals as [value], so a
  /// reader compares two numbers of one shape.
  String get valueWithWaste {
    if (wastePct <= 0) return '';
    final dot = value.indexOf('.');
    final places = dot < 0 ? 0 : value.length - dot - 1;
    return printedGrossAmount.toStringAsFixed(places);
  }
}

class BoqSection {
  const BoqSection(this.heading, this.lines, {this.caption});

  final String heading;
  final List<BoqLine> lines;

  /// What the two figures on a line are, printed under the heading of a section
  /// whose lines carry an allowance. A table of two number columns with no
  /// words over them is a table a reader can get backwards.
  final String? caption;

  /// True when any line in the section prints a second figure, which is when the
  /// page prints the column heads and the caption.
  bool get carriesWaste => lines.any((l) => l.wastePct > 0);

  List<BoqLine> get parts => lines.where((l) => !l.isTotal).toList();
  double get partsSum => parts.fold(0.0, (s, l) => s + l.amount);
  BoqLine? get totalLine => lines.where((l) => l.isTotal).firstOrNull;
}

class BoqPdfReport {
  const BoqPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.footings,
    required this.columns,
    required this.schedule,
    required this.pileCap,
    required this.combined,
    required this.wallCount,
    required this.storeys,
    required this.overallHeightM,
    required this.columnLocations,
    required this.columnGroups,
    required this.beamLineCount,
    this.rates = const BoqRates(),
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final FootingsDesign footings;
  final ColumnsDesign columns;
  final BarSchedule schedule;
  final PileCapDesign pileCap;
  final CombinedFootingDesign combined;
  final int wallCount;
  final int storeys;
  final double overallHeightM;
  final int columnLocations;
  final int columnGroups;
  final int beamLineCount;

  /// The waste and laps allowances, taken from the project's own settings and
  /// defaulting to the sheet's cells. See [BoqRates].
  final BoqRates rates;

  /// What this bill is a bill of. A total without a scope is a number nobody
  /// can price from, so the page says the model it was summed from in words,
  /// the way the loads page says what it was designed against.
  String get scopeText =>
      'Scope: the model as designed - $storeys storeys, '
      '${_f(overallHeightM, 1)} m overall, $columnLocations column locations in '
      '$columnGroups groups, ${footings.results.length} footings, '
      '$beamLineCount beam lines. Every figure below is this model. It is not a '
      'whole-building bill of any other layout, so its totals cannot be set '
      'beside a bill drawn from a different model.';

  String _f(double v, int places) => v.toStringAsFixed(places);

  double get footingArea =>
      footings.results.fold(0.0, (s, r) => s + r.sizeBM * r.sizeLM);
  double get footingRc =>
      footings.results.fold(0.0, (s, r) => s + r.concreteM3);
  double get footingLean => footings.results.fold(0.0, (s, r) => s + r.leanM3);
  double get footingSteel =>
      footings.results.fold(0.0, (s, r) => s + r.kgTotal);
  double get footingExc =>
      footings.results.fold(0.0, (s, r) => s + r.excavationM3);
  double get footingBack =>
      footings.results.fold(0.0, (s, r) => s + r.backfillM3);
  double get footingForm =>
      footings.results.fold(0.0, (s, r) => s + r.formworkM2);

  /// The cap's own volume, from its three dimensions and the design's section.
  double get capConcrete => pileCap.concreteM3;
  double get capSteel => pileCap.steelBottomKg + pileCap.steelTopKg;

  /// The sheet prints the columns as two rows, «أعمدة – أسياخ رئيسية | Columns
  /// – bars» and «أعمدة – كانات | Columns – ties», because a buyer orders bars
  /// and ties separately. The engine already keeps them apart; this bill prints
  /// them apart for the same reason.
  double get columnBarSteel =>
      columns.groups.fold(0.0, (s, g) => s + g.mainSteelKg);
  double get columnTieSteel =>
      columns.groups.fold(0.0, (s, g) => s + g.stirrupSteelKg);
  double get columnSteel => columnBarSteel + columnTieSteel;

  /// The combined footing's volume is its self weight over the concrete density
  /// the design used, which is the same number the page prints as a weight.
  double get combinedConcrete =>
      combined.selfWeightKn / combined.i.concreteDensity;

  double get totalConcrete =>
      footingRc +
      footingLean +
      columns.concreteM3 +
      capConcrete +
      combinedConcrete;

  /// The bar schedule carries one storey of beams, and the slab marks one
  /// floor of slabs; the columns and the footings carry the whole building. A
  /// bill that mixed the two would be wrong by the number of storeys, so the
  /// multiplication is done here and printed on the row.
  double get beamSteel => schedule.steelKg * storeys;
  double get slabSteel => schedule.slabSteelKg * storeys;

  double get totalSteel =>
      footingSteel + columnSteel + capSteel + beamSteel + slabSteel;
  double get totalFormwork => footingForm + pileCap.formworkM2;

  /// The bill as data: each section holds the lines the page prints, the parts
  /// first and the total last. [test/boq_adds_up_test.dart] adds the parts up
  /// and fails if a total line disagrees with them.
  ///
  /// Every line carries the allowance the sheet puts on it, so the page prints
  /// two figures per line: the quantity the pages give, and the quantity to buy.
  /// A bill with one figure per line reads as the buying number when it is the
  /// net one, and a buyer who trusts it comes up short by the allowance.
  List<BoqSection> sections() => [
    BoqSection(
      'CONCRETE, m³',
      [
        BoqLine(
          'Footings, reinforced',
          _f(footingRc, 3),
          'm³',
          'the ${footings.results.length} footings on the Footings pages',
          footingRc,
          wastePct: rates.concreteWastePct,
        ),
        BoqLine(
          'Footings, plain (lean)',
          _f(footingLean, 3),
          'm³',
          'the same pages, the blinding under each footing',
          footingLean,
          wastePct: rates.concreteWastePct,
        ),
        BoqLine(
          'Columns',
          _f(columns.concreteM3, 3),
          'm³',
          'the ${columns.groups.length} column groups on the Column pages',
          columns.concreteM3,
          wastePct: rates.concreteWastePct,
        ),
        BoqLine(
          'Pile cap',
          _f(capConcrete, 3),
          'm³',
          'the cap on the Pile cap pages: ${_f(pileCap.i.lengthMm, 0)} × '
              '${_f(pileCap.i.widthMm, 0)} × ${_f(pileCap.i.thicknessMm, 0)} mm',
          capConcrete,
          wastePct: rates.concreteWastePct,
        ),
        BoqLine(
          'Combined footing',
          _f(combinedConcrete, 3),
          'm³',
          'from its self weight ${_f(combined.selfWeightKn, 1)} kN over '
              '${_f(combined.i.concreteDensity, 0)} kN/m³, on the Combined footing pages',
          combinedConcrete,
          wastePct: rates.concreteWastePct,
        ),
        BoqLine(
          'Concrete, total',
          _f(totalConcrete, 3),
          'm³',
          'the five lines above, added',
          totalConcrete,
          isTotal: true,
          wastePct: rates.concreteWastePct,
        ),
      ],
      caption:
          'net | after waste: the concrete waste allowance, the sheet\'s own '
          'cell (Tables C82) at ${_f(rates.concreteWastePct, 1)} %, set in Settings.',
    ),
    BoqSection(
      'REINFORCEMENT, kg',
      [
        BoqLine(
          'Footings',
          _f(footingSteel, 1),
          'kg',
          'bars, dowels and mesh, summed from the Footings pages',
          footingSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Columns, bars',
          _f(columnBarSteel, 1),
          'kg',
          'main bars, summed from the Column pages',
          columnBarSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Columns, ties (stirrups)',
          _f(columnTieSteel, 1),
          'kg',
          'ties and links, from the same pages',
          columnTieSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Pile cap',
          _f(capSteel, 1),
          'kg',
          'bottom ${_f(pileCap.steelBottomKg, 1)} and top ${_f(pileCap.steelTopKg, 1)}, '
              'from the Pile cap pages',
          capSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Beams',
          _f(beamSteel, 1),
          'kg',
          'the bar schedule is one storey: ${_f(schedule.steelKg, 1)} x $storeys '
              'storeys; stirrups are outside that schedule',
          beamSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Slabs',
          _f(slabSteel, 1),
          'kg',
          'the slab marks are one floor: ${_f(schedule.slabSteelKg, 1)} x $storeys '
              'floors',
          slabSteel,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Steel, total (kg)',
          _f(totalSteel, 1),
          'kg',
          'the six lines above, added',
          totalSteel,
          isTotal: true,
          wastePct: rates.steelWastePct,
        ),
        BoqLine(
          'Steel, total (t)',
          _f(totalSteel / 1000, 3),
          't',
          'the same total in tonnes, net and to buy',
          totalSteel,
          isTotal: true,
          wastePct: rates.steelWastePct,
        ),
      ],
      caption:
          'net | after waste: the sheet\'s lap and waste allowance, its own cell '
          '(Tables C81) at ${_f(rates.steelWastePct, 1)} %, set in Settings. The sheet '
          'keeps laps and waste in one cell, so a lap length is inside that figure, '
          'not added to it.',
    ),
    BoqSection('EARTHWORK, m³', [
      BoqLine(
        'Excavation',
        _f(footingExc, 2),
        'm³',
        'from the Footings pages',
        footingExc,
      ),
      BoqLine(
        'Backfill',
        _f(footingBack, 3),
        'm³',
        'from the Footings pages',
        footingBack,
      ),
    ]),
    BoqSection('FORMWORK, m²', [
      BoqLine(
        'Formwork, footings',
        _f(footingForm, 3),
        'm²',
        'the sides of the ${footings.results.length} footings',
        footingForm,
      ),
      BoqLine(
        'Formwork, pile cap',
        _f(pileCap.formworkM2, 3),
        'm²',
        'the four sides of the cap',
        pileCap.formworkM2,
      ),
      BoqLine(
        'Formwork, total',
        _f(totalFormwork, 3),
        'm²',
        'the two lines above, added',
        totalFormwork,
        isTotal: true,
      ),
    ]),
    BoqSection('SETTING OUT, m²', [
      BoqLine(
        'Footing plan area',
        _f(footingArea, 2),
        'm²',
        'the sum of the ${footings.results.length} plan areas, for the setting out',
        footingArea,
        tag: 'MEASURE',
      ),
    ]),
  ];

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: 'Bill of quantities — $projectName',
      author: SetPdfReport.author,
      subject: 'ASTRUCT design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(pageExclusions(f, doc, sheetNumber: 2, sheetCount: 2));
    return doc.save();
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final secs = sections();
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      member: 'Bill of quantities',
      subtitle:
          'summed from the designs in this set, each line naming its sheets',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Bill of quantities',
      meta: [
        (
          'Concrete, after waste',
          '${_f(totalConcrete * rates.concreteFactor, 3)} m³',
        ),
        (
          'Steel, after waste',
          '${_f(totalSteel * rates.steelFactor / 1000, 3)} t',
        ),
        ('Formwork', '${_f(totalFormwork, 3)} m²'),
        (
          'Families',
          '${footings.results.length} footings, ${columns.groups.length} column groups',
        ),
      ],
      flow: [
        pw.Text(scopeText, style: f.t(7.4, color: ReportShell.muted)),
        pw.SizedBox(height: 8),
        for (var i = 0; i < secs.length; i++) ...[
          if (i > 0) pw.SizedBox(height: 6),
          ReportShell.section(f, secs[i].heading, [
            if (secs[i].carriesWaste)
              ReportShell.row(
                f,
                'Element',
                'net',
                '',
                '',
                '',
                value2: 'after waste',
              ),
            if (secs[i].caption case final caption?)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2),
                child: pw.Text(
                  caption,
                  style: f.t(7.0, color: ReportShell.muted),
                ),
              ),
            for (final l in secs[i].lines)
              ReportShell.row(
                f,
                l.label,
                l.value,
                l.unit,
                l.source,
                l.tag,
                value2: l.valueWithWaste.isEmpty ? null : l.valueWithWaste,
              ),
          ]),
        ],
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every figure here is the sum of numbers the pages in this set print, and each line names '
          'the sheets it came from, so a reader can walk a quantity back to the member that produced '
          'it. The next sheet lists what this bill does not carry, and why: a bill that quietly '
          'omits a family looks complete and is not, and one that guesses it is worse. Read these '
          'two sheets as the bill of what this set designs, not of the whole building.\n'
          'Two figures on a line are the same quantity twice: the net one the pages give, and the '
          'same one with the allowance. The allowance is the only figure on this page that does not '
          'come from a page in the set: it is the sheet\'s own cell, and the line says which.',
    );
  }

  /// What the bill does not carry, on its own sheet.
  ///
  /// It had been the foot of the bill page, and when the lines above it grew the
  /// foot was pushed off the page and lost without a word: a page that quietly
  /// drops its own exclusions looks complete and is not. A bill is read for what
  /// it says it leaves out, so the list gets its own sheet and room to say why.
  pw.Page pageExclusions(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    member: 'Bill of quantities',
    subtitle: 'what this bill does not carry, and why',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    documentTitle: 'Bill of quantities',
    meta: [
      (
        'Lines on the bill',
        '${sections().fold(0, (n, s) => n + s.lines.length)}',
      ),
      ('Waste, steel', '${_f(rates.steelWastePct, 1)} %'),
      ('Waste, concrete', '${_f(rates.concreteWastePct, 1)} %'),
    ],
    flow: [
      pw.Text(
        'A quantity that is not on this bill is not a quantity of zero. Each '
        'line below is a family this set does not price, with the reason, so a '
        'reader can tell a gap from an omission and add the missing figure '
        'themselves if they need it.',
        style: f.t(7.4, color: ReportShell.muted),
      ),
      pw.SizedBox(height: 8),
      ReportShell.section(f, 'NOT CARRIED, AND WHY', [
        ReportShell.row(
          f,
          'Walls',
          'no quantity',
          '',
          '$wallCount walls are designed on the Wall pages; that engine picks no bar and '
              'rolls up no steel or concrete, so a line would be a guess',
          'REVIEW',
        ),
        ReportShell.row(
          f,
          'Combined footing steel',
          'no quantity',
          '',
          'the sheet designs the area per metre and the bar count, but rolls nothing into '
              'kilograms, so no line is printed',
          'REVIEW',
        ),
        ReportShell.row(
          f,
          'Slabs and beams, concrete',
          'no quantity',
          '',
          'no page in this set computes their concrete; the bar schedule carries their '
              'reinforcement only',
          'REVIEW',
        ),
        ReportShell.row(
          f,
          'Laps, apart from waste',
          'not separable',
          '',
          'the allowance is one figure for laps and waste together, as the sheet '
              'keeps it, and no lap length is computed by any page in this set, so a lap '
              'line of its own would be a guess',
          'REVIEW',
        ),
        ReportShell.row(
          f,
          'Formwork allowance',
          'not applied',
          '',
          "the sheet's own formwork allowance cell (Tables C87) is 0 %, so applying it "
              'would change no figure; the app prints formwork net',
          'REVIEW',
        ),
        ReportShell.row(
          f,
          'Blockwork, finishes, waterproofing',
          'not in this set',
          '',
          'nothing in this set designs them; the sheet carries a 5 % brick waste cell '
              '(Tables C88) but nothing here counts bricks for it to apply to',
          'REVIEW',
        ),
      ]),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'Nothing on this sheet is a design: it is the list of what the pages in '
        'this set do not produce. The two allowances the bill applies are the '
        "sheet's own cells, kept in Settings, and they are named on the line they "
        'touch, so no figure on the bill is a number without a source.',
  );
}
