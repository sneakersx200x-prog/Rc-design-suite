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

import '../column_engine.dart';
import '../combined_footing_engine.dart';
import '../footing_engine.dart';
import '../pile_cap_engine.dart';
import '../schedule_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';
import '../app_identity.dart';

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
  });

  final String label;
  final String value;
  final String unit;
  final String source;
  final double amount;
  final String tag;
  final bool isTotal;

  /// The number the page prints, in the unit it prints. A total in tonnes is
  /// held in kilograms so it can be added to its parts.
  double get printedAmount => unit == 't' ? amount / 1000 : amount;
}

class BoqSection {
  const BoqSection(this.heading, this.lines);

  final String heading;
  final List<BoqLine> lines;

  List<BoqLine> get parts => lines.where((l) => !l.isTotal).toList();
  double get partsSum => parts.fold(0.0, (s, l) => s + l.amount);
  BoqLine? get totalLine => lines.where((l) => l.isTotal).firstOrNull;
}

class BoqPdfReport {
  const BoqPdfReport({
    required this.lang,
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
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final FootingsDesign footings;
  final ColumnsDesign columns;
  final BarSchedule schedule;

  /// The cap and the combined footing this bill prices, when the project has
  /// designed them. Null is a project that has not: the bill then prints one
  /// line naming what is missing instead of pricing an engine's sample. These
  /// two used to be the samples - a 200 kPa cap and a 30/400 footing belonging
  /// to no project - printed as priced lines under a bill headed with this
  /// building's name.
  final PileCapDesign? pileCap;
  final CombinedFootingDesign? combined;
  final int wallCount;
  final int storeys;
  final double overallHeightM;
  final int columnLocations;
  final int columnGroups;
  final int beamLineCount;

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
  double get capConcrete => pileCap?.concreteM3 ?? 0;
  double get capSteel =>
      pileCap == null ? 0 : pileCap!.steelBottomKg + pileCap!.steelTopKg;
  double get columnSteel => columns.groups.fold(0.0, (s, g) => s + g.steelKg);

  /// The combined footing's volume is its self weight over the concrete density
  /// the design used, which is the same number the page prints as a weight.
  double get combinedConcrete => combined == null
      ? 0
      : combined!.selfWeightKn / combined!.i.concreteDensity;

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
  double get totalFormwork => footingForm + (pileCap?.formworkM2 ?? 0);

  /// The bill as data: each section holds the lines the page prints, the parts
  /// first and the total last. [test/boq_adds_up_test.dart] adds the parts up
  /// and fails if a total line disagrees with them.
  List<BoqSection> sections() => [
    BoqSection('CONCRETE, m³', [
      BoqLine(
        'Footings, reinforced',
        _f(footingRc, 3),
        'm³',
        'the ${footings.results.length} footings on the Footings pages',
        footingRc,
      ),
      BoqLine(
        'Footings, plain (lean)',
        _f(footingLean, 3),
        'm³',
        'the same pages, the blinding under each footing',
        footingLean,
      ),
      BoqLine(
        'Columns',
        _f(columns.concreteM3, 3),
        'm³',
        'the ${columns.groups.length} column groups on the Column pages',
        columns.concreteM3,
      ),
      if (pileCap == null)
        const BoqLine(
          'Pile cap',
          '—',
          '',
          'not designed: the project has set no cap, so no quantity is priced '
              'for one. A cap from the engine\'s sample would be another '
              'building\'s concrete under this bill',
          0,
          tag: 'NOT DESIGNED',
        )
      else
        BoqLine(
          'Pile cap',
          _f(capConcrete, 3),
          'm³',
          'the cap on the Pile cap pages: ${_f(pileCap!.i.lengthMm, 0)} × '
              '${_f(pileCap!.i.widthMm, 0)} × ${_f(pileCap!.i.thicknessMm, 0)} mm',
          capConcrete,
        ),
      if (combined == null)
        const BoqLine(
          'Combined footing',
          '—',
          '',
          'not designed: the project has set no combined footing, so no '
              'quantity is priced for one',
          0,
          tag: 'NOT DESIGNED',
        )
      else
        BoqLine(
          'Combined footing',
          _f(combinedConcrete, 3),
          'm³',
          'from its self weight ${_f(combined!.selfWeightKn, 1)} kN over '
              '${_f(combined!.i.concreteDensity, 0)} kN/m³, on the Combined footing pages',
          combinedConcrete,
        ),
      BoqLine(
        'Concrete, total',
        _f(totalConcrete, 3),
        'm³',
        'the lines above, added; a line marked — is a member this project has '
            'not designed and adds nothing',
        totalConcrete,
        isTotal: true,
      ),
    ]),
    BoqSection('REINFORCEMENT, kg', [
      BoqLine(
        'Footings',
        _f(footingSteel, 1),
        'kg',
        'bars, dowels and mesh, summed from the Footings pages',
        footingSteel,
      ),
      BoqLine(
        'Columns',
        _f(columnSteel, 1),
        'kg',
        'main steel and stirrups, summed from the Column pages',
        columnSteel,
      ),
      if (pileCap == null)
        const BoqLine(
          'Pile cap',
          '—',
          '',
          'not designed: no cap, so no steel is priced for one',
          0,
          tag: 'NOT DESIGNED',
        )
      else
        BoqLine(
          'Pile cap',
          _f(capSteel, 1),
          'kg',
          'bottom ${_f(pileCap!.steelBottomKg, 1)} and top ${_f(pileCap!.steelTopKg, 1)}, '
              'from the Pile cap pages',
          capSteel,
        ),
      BoqLine(
        'Beams',
        _f(beamSteel, 1),
        'kg',
        'the bar schedule is one storey: ${_f(schedule.steelKg, 1)} x $storeys '
            'storeys; stirrups are outside that schedule',
        beamSteel,
      ),
      BoqLine(
        'Slabs',
        _f(slabSteel, 1),
        'kg',
        'the slab marks are one floor: ${_f(schedule.slabSteelKg, 1)} x $storeys '
            'floors',
        slabSteel,
      ),
      BoqLine(
        'Steel, total',
        _f(totalSteel / 1000, 3),
        't',
        'the lines above, added; laps and beam stirrups are in no page of this '
            'set, and a line marked — adds nothing',
        totalSteel,
        isTotal: true,
      ),
    ]),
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
      if (pileCap == null)
        const BoqLine(
          'Formwork, pile cap',
          '—',
          '',
          'not designed: no cap, so no formwork is priced for one',
          0,
          tag: 'NOT DESIGNED',
        )
      else
        BoqLine(
          'Formwork, pile cap',
          _f(pileCap!.formworkM2, 3),
          'm²',
          'the four sides of the cap',
          pileCap!.formworkM2,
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
      title: '${docTr(lang, 'Bill of quantities')} — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    final sheets = _sheets;
    for (var i = 0; i < sheets.length; i++) {
      doc.addPage(
        _sheetOf(
          f,
          doc,
          sectionsOf: sheets[i],
          first: i == 0,
          last: i == sheets.length - 1,
          sheetNumber: i + 1,
          sheetCount: sheets.length,
        ),
      );
    }
    return doc.save();
  }

  /// Priced lines one sheet carries.
  ///
  /// Measured on the Bill of quantities, 2026-12-26: the parity and export
  /// fixtures put the page 11.7 pt over its foot with every section on one
  /// sheet, and the sheet's own rows are 14.1 pt each, so one line's worth of
  /// air is the difference between printing and refusing. Twelve: the sheet
  /// also carries the scope paragraph, the totals and the five-row NOT CARRIED
  /// list, and at nineteen lines those together are 11.7 pt past the foot -
  /// twelve leaves the room the other sheets have, and the bill prints two
  /// sheets instead of one.
  static const int linesPerPage = 12;

  /// The sections split into sheets, in order: as many as fit, then the rest.
  /// A section is never cut in half - its heading and its lines travel
  /// together, or a reader meets a list of numbers under no name.
  List<List<BoqSection>> get _sheets {
    final secs = sections();
    final out = <List<BoqSection>>[];
    var cur = <BoqSection>[];
    var n = 0;
    for (final s in secs) {
      if (cur.isNotEmpty && n + s.lines.length > linesPerPage) {
        out.add(cur);
        cur = <BoqSection>[];
        n = 0;
      }
      cur.add(s);
      n += s.lines.length;
    }
    if (cur.isNotEmpty) out.add(cur);
    return out.isEmpty ? [<BoqSection>[]] : out;
  }

  /// How many sheets this bill takes. The set's cover and every footer read
  /// this number, so it is the same split the pages are built from.
  int get sheetCount => _sheets.length;

  /// Every sheet of the bill, numbered from [first] out of [total].
  List<pw.Page> pages(
    ReportFonts f,
    pw.Document doc, {
    required int first,
    required int total,
  }) {
    final sheets = _sheets;
    return [
      for (var i = 0; i < sheets.length; i++)
        _sheetOf(
          f,
          doc,
          sectionsOf: sheets[i],
          first: i == 0,
          last: i == sheets.length - 1,
          sheetNumber: first + i,
          sheetCount: total,
        ),
    ];
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => _sheetOf(
    f,
    doc,
    sectionsOf: _sheets.first,
    first: true,
    last: _sheets.length == 1,
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
  );

  /// The rest of the bill, on its own sheet.
  pw.Page continuationPage(
    ReportFonts f,
    pw.Document doc, {
    int index = 1,
    int sheetNumber = 2,
    int sheetCount = 2,
  }) => _sheetOf(
    f,
    doc,
    sectionsOf: _sheets[index],
    first: false,
    last: index == _sheets.length - 1,
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
  );

  pw.Page _sheetOf(
    ReportFonts f,
    pw.Document doc, {
    required List<BoqSection> sectionsOf,
    required bool first,
    required bool last,
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final secs = sectionsOf;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Bill of quantities',
      subtitle:
          'summed from the designs in this set, each line naming its sheets',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Bill of quantities',
      meta: [
        ('Concrete', '${_f(totalConcrete, 3)} m³'),
        ('Steel', '${_f(totalSteel / 1000, 3)} t'),
        ('Formwork', '${_f(totalFormwork, 3)} m²'),
        (
          'Families',
          '${footings.results.length} footings, ${columns.groups.length} column groups',
        ),
      ],
      flow: [
        if (first) ...[
          pw.Text(scopeText, style: f.t(7.4, color: ReportShell.muted)),
          pw.SizedBox(height: 8),
        ],
        for (var i = 0; i < secs.length; i++) ...[
          if (i > 0) pw.SizedBox(height: 6),
          ReportShell.section(f, lang, secs[i].heading, [
            for (final l in secs[i].lines)
              ReportShell.row(
                f,
                lang,
                l.label,
                l.value,
                l.unit,
                l.source,
                l.tag,
              ),
          ]),
        ],
        if (last) ...[
          pw.SizedBox(height: 8),
          ReportShell.section(f, lang, 'NOT CARRIED, AND WHY', [
            ReportShell.row(
              f,
              lang,
              'Walls',
              'no quantity',
              '',
              '$wallCount walls are designed on the Wall pages; that engine picks no bar and '
                  'rolls up no steel or concrete, so a line would be a guess',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Combined footing steel',
              'no quantity',
              '',
              'the sheet designs the area per metre and the bar count, but rolls nothing into '
                  'kilograms, so no line is printed',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Slabs and beams, concrete',
              'no quantity',
              '',
              'no page in this set computes their concrete; the bar schedule carries their '
                  'reinforcement only',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Wastage',
              'not applied',
              '',
              'no page in this set carries a wastage factor, so every figure here is net',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Laps',
              'not included',
              '',
              'no page in this set carries lap lengths, so no quantity may assume them',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Blockwork, finishes, waterproofing',
              'not in this set',
              '',
              'nothing in this set designs them',
              'REVIEW',
            ),
          ]),
        ],
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every figure here is the sum of numbers the pages in this set print, and each line names '
          'the sheets it came from, so a reader can walk a quantity back to the member that produced '
          'it. The lines under NOT CARRIED are as important as the totals: a bill that quietly '
          'omits a family looks complete and is not, and one that guesses it is worse. Read this '
          'page as the bill of what this set designs, not of the whole building.',
    );
  }
}
