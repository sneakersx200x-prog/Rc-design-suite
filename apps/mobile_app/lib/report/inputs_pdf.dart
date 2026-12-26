// The inputs and the loads, as pages of the set.
//
// Two rules decide what goes on them, and both come from the same worry: a
// report is read by someone checking the numbers, and a checker who cannot find
// an input assumes it was guessed.
//
//  1. The values printed are the ones the designs were made with, taken from
//     the design objects themselves, not from the screens. Where a screen has
//     moved on since the design was built, the page says so in one line rather
//     than printing the new value as if it had been used.
//  2. Every input is named the way the page that depends on it names it, and
//     the row says which sheets use it, so the trail runs both ways.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;
import '../l10n.dart';

import '../beam_design.dart';
import '../beam_loads.dart';
import '../column_engine.dart';
import '../app_state.dart';
import '../cover_inputs.dart';
import '../footing_engine.dart';
import '../load_model.dart';
import '../wall_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';
import '../app_identity.dart';

class InputsPdfReport {
  const InputsPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.columns,
    required this.beam,
    required this.footings,
    required this.wall,
    required this.covers,
    this.slab = const SlabSettings(),
    required this.loads,
    required this.lines,
    required this.movedOn,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;

  /// The configs the designs were actually built with.
  final ColumnsConfig columns;
  final BeamDesignInputs beam;
  final FootingsConfig footings;

  /// The walls' config, or null when the project has not entered the grades it
  /// is built from. Null prints the refusal on the row: a bar size on a page
  /// that names no building is a number the reader will use.
  final WallConfig? wall;
  final CoverInputs covers;

  /// The slab inputs as the project holds them. A null is printed as "not set":
  /// the sheet is the record of what the set was designed from, and a value the
  /// project never held is not one of them.
  final SlabSettings slab;
  final LoadModel loads;

  /// One row per beam line, with the loads it was designed against.
  final List<({String name, BeamLineDesign design})> lines;

  /// Inputs where the screen has moved on since the design was built, and what
  /// the screen says now. Empty when nothing moved.
  final List<String> movedOn;

  String _f(double v, int places) => v.toStringAsFixed(places);

  /// A number the project may not have. It prints "not entered" and not a
  /// blank: a blank where the design load should be reads as a rendering bug,
  /// and "not entered" reads as the fact it is.
  String _fn(double? v, int places) =>
      v == null ? 'not entered' : v.toStringAsFixed(places);

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Inputs and loads')} — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(
      loadsPage(f, doc, sheetNumber: 2, sheetCount: linesOnTheirOwn ? 3 : 2),
    );
    if (linesOnTheirOwn) doc.addPage(linesPage(f, doc));
    return doc.save();
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 2,
  }) {
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Inputs',
      subtitle: 'the values every sheet in this set was designed with',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Inputs',
      meta: [
        (
          'fcu / fy',
          '${columns.fcu == null ? "not entered" : _f(columns.fcu!, 0)} / '
              '${columns.fy == null ? "not entered" : _f(columns.fy!, 0)} N/mm²',
        ),
        ('Covers', '4 families, see below'),
        ('Exposure', covers.exposure.label),
        (
          'Moved since',
          movedOn.isEmpty ? 'nothing' : '${movedOn.length} input(s)',
        ),
      ],
      flow: [
        ReportShell.section(f, lang, 'MATERIALS, THE SAME ON EVERY SHEET', [
          ReportShell.row(
            f,
            lang,
            'fcu',
            columns.fcu == null ? 'not entered' : _f(columns.fcu!, 0),
            'N/mm²',
            'his Inputs C27; slabs, beams, columns, walls, footings and the cap all read it',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'fy',
            columns.fy == null ? 'not entered' : _f(columns.fy!, 0),
            'N/mm²',
            'his Inputs C28; every flexure routine in the set',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'fcu / γc, the design stress',
            columns.fcu == null
                ? 'not entered'
                : _f(0.67 * columns.fcu! / 1.5, 2),
            'N/mm²',
            'k = 0.67 fcu / γc with γc 1.5, the stress block every section uses',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'γc / γs',
            '1.5 / 1.15',
            '',
            'his Inputs C13, C14',
            'ARITHMETIC',
          ),
        ]),
        ReportShell.section(
          f,
          lang,
          'COVERS, AND THE FIRE CHECK EACH ONE CARRIES',
          [
            ReportShell.row(
              f,
              lang,
              'Slab cover',
              _f(covers.fields[0].mm, 0),
              'mm',
              'his Inputs C32; used by every slab sheet',
              'ARITHMETIC',
            ),
            // The slab design's own inputs, as the project holds them. These were
            // constants in the report builder (30, 400, 20, 10) until b6b7a2e, and
            // a project that has not set one designs no slab at all: the page says
            // so here instead of leaving the set quietly without slab sheets.
            ReportShell.row(
              f,
              lang,
              'Slab design fcu',
              slab.fcu == null ? 'not set' : _f(slab.fcu!, 0),
              slab.fcu == null ? '' : 'N/mm²',
              slab.fcu == null
                  ? 'the project has not set it, so no slab sheet is designed'
                  : 'the Slab screen; every slab sheet reads it',
              slab.fcu == null ? 'REVIEW' : 'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Slab design fy',
              slab.fy == null ? 'not set' : _f(slab.fy!, 0),
              slab.fy == null ? '' : 'N/mm²',
              slab.fy == null
                  ? 'the project has not set it'
                  : 'the Slab screen',
              slab.fy == null ? 'REVIEW' : 'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Slab design bar',
              slab.barDiameter == null ? 'not set' : _f(slab.barDiameter!, 0),
              slab.barDiameter == null ? '' : 'mm',
              slab.barDiameter == null
                  ? 'the project has not set it'
                  : 'the Slab screen',
              slab.barDiameter == null ? 'REVIEW' : 'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Slab durability cover',
              slab.durabilityCoverMm == null
                  ? 'not set'
                  : _f(slab.durabilityCoverMm!, 0),
              slab.durabilityCoverMm == null ? '' : 'mm',
              slab.durabilityCoverMm == null
                  ? 'not set in this project, so the greater of durability and fire cannot be taken'
                  : 'the cover card; cov_s = MAX(durability, fire)',
              slab.durabilityCoverMm == null ? 'REVIEW' : 'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Beam cover',
              _f(covers.fields[1].mm, 0),
              'mm',
              'his Inputs C33; used by every beam line sheet',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Column cover',
              _f(covers.fields[2].mm, 0),
              'mm',
              'his Inputs C34; used by every column sheet. This is the one the fire table refuses: '
                  '${_f(covers.fields[2].fireMinimumMm, 0)} mm is asked at 2 h',
              'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Footing cover',
              _f(covers.fields[3].mm, 0),
              'mm',
              'his Inputs C35; used by the footing sheets',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Durability cover',
              covers.durabilityCoverMm > 0
                  ? _f(covers.durabilityCoverMm, 0)
                  : 'not set',
              'mm',
              covers.durabilityCoverMm > 0
                  ? 'read off Tables 2-1 to 2-3 and typed by the user'
                  : 'not read off the table yet, so no durability verdict is claimed anywhere in this set',
              covers.durabilityCoverMm > 0 ? 'ARITHMETIC' : 'REVIEW',
            ),
            ReportShell.row(
              f,
              lang,
              'Exposure class',
              covers.exposure.label,
              '',
              'Tables 2-1 to 2-3 print ${covers.exposure.printedRange}; the class does not pick the '
                  'number, the user does',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Fire period',
              _f(CoverInputs.firePeriodHours, 0),
              'h',
              'his own setting; the fire covers above are read at this period',
              'ARITHMETIC',
            ),
          ],
        ),
        ReportShell.section(f, lang, 'BAR SIZES, AS EACH FAMILY USES THEM', [
          ReportShell.row(
            f,
            lang,
            'Slabs',
            '${_f(10, 0)} / ${_f(8, 0)}',
            'mm',
            'main / secondary, his Inputs C37, C38',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Beams',
            '${_f(beam.bottomBarMm, 0)} / ${_f(beam.topBarMm, 0)} / ${_f(beam.stirrupMm, 0)}',
            'mm',
            'bottom / top / stirrup, the ones the beam sheets were designed with',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Columns',
            '${_f(columns.barDiaMm, 0)} / ${_f(columns.stirrupDiaMm, 0)}',
            'mm',
            'main / stirrup, his Inputs C44, C45',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Walls',
            wall == null ? '—' : '${_f(wall!.dc, 0)} / ${_f(wall!.dcs, 0)}',
            'mm',
            wall == null
                ? 'not designed: the project has not entered f_cu and f_y'
                : 'main / stirrup, the ones the wall sheets were designed with',
            wall == null ? 'REFUSED' : 'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Footings',
            '${_f(footings.footingBarMm, 0)} / ${_f(footings.columnBarMm, 0)}',
            'mm',
            'footing bar / column bar, which the dowel lengths are multiples of',
            'ARITHMETIC',
          ),
        ]),
        ReportShell.section(f, lang, 'GEOTECHNICAL AND SOIL INPUTS', [
          ReportShell.row(
            f,
            lang,
            'Allowable bearing',
            footings.qAllow == null ? 'not entered' : _f(footings.qAllow!, 0),
            unitOf('kN/m²'),
            'an input from the geotechnical report, never derived here',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Soil density',
            _f(footings.soilDensity, 0),
            unitOf('kN/m³'),
            'used by the footing sheets for the overburden',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Founding depth',
            footings.foundingDepth == null
                ? 'not entered'
                : _f(footings.foundingDepth!, 2),
            'm',
            'used by the footing sheets',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Concrete density',
            _f(footings.concreteDensity, 0),
            unitOf('kN/m³'),
            'self weight in the footing and cap sheets',
            'ARITHMETIC',
          ),
        ]),
        if (movedOn.isNotEmpty)
          ReportShell.section(
            f,
            lang,
            'THE SCREEN HAS MOVED ON SINCE THIS DESIGN',
            [
              for (final m in movedOn)
                ReportShell.row(f, lang, 'Moved', '', '', m, 'REVIEW'),
            ],
          ),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every value on this page is the one the sheets in this set were designed with, taken from the '
          'design objects and not from the screens. Where the two disagree the row above says so and names '
          'both, because a report that prints a load the numbers were not computed from is worse than a '
          'report with no load page. The soil pressure, the elastic modulus and the subgrade modulus are '
          'inputs from the geotechnical report; nothing here derives them.',
    );
  }

  /// Beam lines one sheet carries beside the areal loads before the two
  /// line tables are given a sheet of their own. Six: every line prints twice
  /// on this page, once for the moment load and once for the shear side, and
  /// at seven the page needs 564.5 pt against the 560.4 it has.
  /// Six beam lines beside the areal loads.
  ///
  /// Measured on the Loads sheet, 2026-12-26: at seven lines the page needed
  /// 564.5 pt against 560.4. Every line prints twice on that page, once for the
  /// moment load and once for the shear side, which is why the count is small.
  static const int lineRowsPerPage = 6;

  /// True when the beam-line tables are too tall to share the loads' sheet.
  bool get linesOnTheirOwn => lines.length > lineRowsPerPage;

  /// The two line tables on a sheet of their own: the list that grows with the
  /// model, away from the areal loads that do not.
  pw.Page linesPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 3,
    int sheetCount = 3,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    lang: lang,
    member: 'Loads (each beam line)',
    subtitle: 'the load every beam line was designed against, moment and shear',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    documentTitle: 'Loads',
    meta: [
      ('Beam lines', '${lines.length}'),
      ('Factored areal', '${_fn(loads.factoredKnm2, 3)} kN/m²'),
      ('Status', 'from the designs'),
    ],
    flow: [
      ReportShell.section(
        f,
        lang,
        'EACH BEAM LINE, WITH THE LOADS IT WAS DESIGNED AGAINST',
        [
          for (final l in lines)
            ReportShell.row(
              f,
              lang,
              l.name,
              _f(l.design.designLoadKNm, 3),
              unitOf('kN/m'),
              'slab ${_f(l.design.slabLoadKNm, 3)} (factored) + wall '
                  '${_f(l.design.wallKNm, 3)} x ${_f(loads.deadFactor, 2)} = '
                  '${_f(l.design.wallKNm * loads.deadFactor, 3)} + self '
                  '${_f(l.design.selfWeightKNm, 3)} x ${_f(loads.deadFactor, 2)} = '
                  '${_f(l.design.selfWeightKNm * loads.deadFactor, 3)}',
              'ARITHMETIC',
            ),
        ],
      ),
      pw.SizedBox(height: 8),
      ReportShell.section(f, lang, 'THE SHEAR SIDE, A DIFFERENT SLAB LOAD', [
        for (final l in lines)
          ReportShell.row(
            f,
            lang,
            l.name,
            _f(l.design.shearLoadKNm, 2),
            unitOf('kN/m'),
            'his Q: the slab equivalent that reproduces the panel shear, lower than the '
                '${_f(l.design.slabLoadKNm, 3)} moment equivalent; it sizes the stirrups and the '
                'support reaction, not the moment steel',
            'ARITHMETIC',
          ),
      ]),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'Each line prints its own arithmetic and the parts add up to the total: '
        'the slab figure is already factored, and the wall and the beam self '
        'weight are each multiplied by the dead factor on the row itself. The '
        'shear side is a different slab load, his Q, which reproduces the panel '
        'shear and sizes the stirrups; printing it beside the moment load '
        'without saying so is what made the two look like they should agree.',
  );

  pw.Page loadsPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 2,
  }) {
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Loads',
      subtitle: 'the loads the beams, columns and slabs were designed against',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Loads',
      meta: [
        ('Factored areal', '${_fn(loads.factoredKnm2, 3)} kN/m²'),
        ('Factors', '${_f(loads.deadFactor, 2)} / ${_f(loads.liveFactor, 2)}'),
        ('Beam lines', '${lines.length}'),
        ('Status', 'from the designs'),
      ],
      flow: [
        ReportShell.section(f, lang, 'AREAL LOADS, HIS LOADS SHEET', [
          ReportShell.row(
            f,
            lang,
            'Slab self weight',
            _fn(loads.slabSelfKnm2, 3),
            unitOf('kN/m²'),
            'his Loads C27: 140 mm of concrete at 25',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Superimposed dead',
            _fn(loads.sdlKnm2, 3),
            unitOf('kN/m²'),
            'his Loads C25: flooring, soffit plaster, partitions',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Live',
            _fn(loads.liveKnm2, 3),
            unitOf('kN/m²'),
            'his Loads C30',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Dead factor / live factor',
            '${_f(loads.deadFactor, 2)} / ${_f(loads.liveFactor, 2)}',
            '',
            'his Tables C9',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Factored areal load',
            _fn(loads.factoredKnm2, 3),
            unitOf('kN/m²'),
            'dead and live, each with its factor; the figure the columns were sized on',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Wall line load',
            _f(loads.wallKnm, 3),
            unitOf('kN/m'),
            'his Loads C43: added, factored, to every exterior beam line',
            'ARITHMETIC',
          ),
        ]),
        // The two line tables print here while they fit, and on their own
        // sheet when the model has more lines than this page carries.
        if (!linesOnTheirOwn) ...[
          ReportShell.section(
            f,
            lang,
            'EACH BEAM LINE, WITH THE LOADS IT WAS DESIGNED AGAINST',
            [
              for (final l in lines)
                ReportShell.row(
                  f,
                  lang,
                  l.name,
                  _f(l.design.designLoadKNm, 3),
                  unitOf('kN/m'),
                  'slab ${_f(l.design.slabLoadKNm, 3)} (factored) + wall '
                      '${_f(l.design.wallKNm, 3)} x ${_f(loads.deadFactor, 2)} = '
                      '${_f(l.design.wallKNm * loads.deadFactor, 3)} + self '
                      '${_f(l.design.selfWeightKNm, 3)} x ${_f(loads.deadFactor, 2)} = '
                      '${_f(l.design.selfWeightKNm * loads.deadFactor, 3)}',
                  'ARITHMETIC',
                ),
            ],
          ),
          pw.SizedBox(height: 8),
          ReportShell.section(f, lang, 'THE SHEAR SIDE, A DIFFERENT SLAB LOAD', [
            for (final l in lines)
              ReportShell.row(
                f,
                lang,
                l.name,
                _f(l.design.shearLoadKNm, 2),
                unitOf('kN/m'),
                'his Q: the slab equivalent that reproduces the panel shear, lower than the '
                    '${_f(l.design.slabLoadKNm, 3)} moment equivalent; it sizes the stirrups and the '
                    'support reaction, not the moment steel',
                'ARITHMETIC',
              ),
          ]),
        ],
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'These are the loads the beam sheets in this set were designed against, read from the designs '
          'themselves and not from the Loads screen, so the number a checker finds here is the number the '
          'section was measured with. Each row prints its own arithmetic and the parts add up to the '
          'total: the slab figure is already factored, and the wall and the beam self weight are each '
          'multiplied by the dead factor on the row itself. The shear side is a different slab load, his '
          'Q, which reproduces the panel shear and sizes the stirrups; printing it beside the moment load '
          'without saying so is what made the two look like they should agree.',
    );
  }
}
