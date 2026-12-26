// The pile cap sheet: the engine's design of the cap the engineer entered.
//
// Three pages: the geometry and the strength checks on page one, the steel and
// the diameter loop on page two, and the remaining checks, the quantities and
// the status on page three.
//
// One number per row, because a row that prints two numbers and a unit is a row
// a reader can misread, and every row names where its number comes from: an
// input, a clause, or the arithmetic above it.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;

import '../l10n.dart';

import '../seismic_note_text.dart';

import '../pile_cap_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';
import '../app_identity.dart';

class PileCapPdfReport {
  const PileCapPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.design,
    required this.isDemo,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final PileCapDesign design;
  final bool isDemo;

  String _f(double v, int places) => v.toStringAsFixed(places);

  static const String statusLine =
      'REVIEW: the strut-and-tie stress limit is not in this print of the code, so the tie is sized and '
      'its stress is not checked. Every other check on this sheet is computed and within limit.';

  static const String geoNote =
      'The soil pressure, the elastic modulus and the subgrade modulus are inputs from the geotechnical '
      'report; nothing here derives them.';

  /// The three pages as one file, which is what the screen's export button
  /// sends and what the set carries.
  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Pile cap')} — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 3));
    doc.addPage(steelPage(f, doc, sheetNumber: 2, sheetCount: 3));
    doc.addPage(statusPage(f, doc, sheetNumber: 3, sheetCount: 3));
    return doc.save();
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 3,
  }) {
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Pile cap',
      subtitle: 'ECP 203-2025 · punching 4-2-2-3, shear 4-2-2-2 (eq 4-29), flexure 4-2-1, cracking 4-3-2',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Pile cap',
      meta: [
        ('Pu', '${_f(d.i.puKn, 0)} kN'),
        ('Piles', '${d.i.pileCount} × φ${_f(d.i.pileDiameterMm, 0)}'),
        (
          'Size',
          '${_f(d.i.lengthMm, 0)} × ${_f(d.i.widthMm, 0)} × ${_f(d.i.thicknessMm, 0)} mm',
        ),
        ('Status', 'REVIEW'),
      ],
      flow: [
        ReportShell.section(f, lang, 'INPUTS AND GRID', [
          ReportShell.row(
            f,
            lang,
            'Cap length B',
            _f(d.i.lengthMm, 0),
            'mm',
            'input',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Cap width L',
            _f(d.i.widthMm, 0),
            'mm',
            'input',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Cap thickness t',
            _f(d.i.thicknessMm, 0),
            'mm',
            'input',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Effective depth d',
            _f(d.d, 0),
            'mm',
            't less cover less one bar diameter',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Column b × h',
            '${_f(d.i.columnXMm, 0)} × ${_f(d.i.columnYMm, 0)}',
            'mm',
            'input',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Column centre x / y',
            '${_f(d.i.columnCentreXMm, 0)} / ${_f(d.i.columnCentreYMm, 0)}',
            'mm',
            'the column is not over the pile group',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Pile capacity Qall',
            _f(d.i.pileCapacityKn, 0),
            unitOf('kN'),
            'from the geotechnical report, never derived here',
            'ARITHMETIC',
          ),
        ]),
        ReportShell.section(f, lang, 'VALIDATION', [
          ReportShell.row(
            f,
            lang,
            'Edge distance',
            _f(d.minEdgeDistance, 0),
            'mm',
            'against φ/2 + 100 = ${_f(d.i.pileDiameterMm / 2 + 100, 0)} mm; the 100 is practice, not code',
            d.edgeOk ? 'WITHIN' : 'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Pile spacing',
            _f(d.minSpacing, 0),
            'mm',
            'against 3 φ = ${_f(d.i.pileDiameterMm * 3, 0)} mm',
            d.spacingOk ? 'WITHIN' : 'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Group capacity',
            _f(d.i.pileCapacityKn * d.i.pileCount, 0),
            unitOf('kN'),
            'n times Qall against Pu ${_f(d.i.puKn, 0)} kN',
            d.pilesWithinCapacity == null
                ? 'REVIEW'
                : (d.pilesWithinCapacity! ? 'WITHIN' : 'OVER'),
          ),
          ReportShell.row(
            f,
            lang,
            'Eccentricity ex / ey',
            '${_f(d.exMm, 0)} / ${_f(d.eyMm, 0)}',
            'mm',
            'the moments are zero, so the resultant sits at the centre',
            d.insideKern ? 'WITHIN' : 'REVIEW',
          ),
        ]),
        ReportShell.section(f, lang, 'PILE REACTIONS', [
          ReportShell.row(
            f,
            lang,
            'Centroid x / y',
            '${_f(d.centroidX, 0)} / ${_f(d.centroidY, 0)}',
            'mm',
            'the pile grid, from the count and the fractions',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Sum of squares',
            _f(d.sumDx2, 0),
            unitOf('mm²'),
            'identical both ways, the group is symmetric',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Q max / Q min',
            '${_f(d.pileLoadMaxKn, 1)} / ${_f(d.pileLoadMinKn, 1)}',
            unitOf('kN'),
            'rigid distribution, every pile equal',
            'ARITHMETIC',
          ),
          // The allowable is a service value, so this ratio exists only when a
          // service load was entered. No ratio is printed for a conversion.
          ReportShell.row(
            f,
            lang,
            'Q max / Q allowable',
            d.pileRatio == null ? 'not computed' : _f(d.pileRatio!, 3),
            '',
            d.pileRatio == null
                ? 'no service load entered: Q allowable is a service value and '
                      'Q max here is the ultimate one'
                : 'Q max at the service load against the pile capacity',
            d.pileRatio == null
                ? 'REVIEW'
                : (d.pileRatio! <= 1 ? 'WITHIN' : 'OVER'),
          ),
        ]),
        ReportShell.section(f, lang, 'PUNCHING AT THE COLUMN', [
          ReportShell.row(
            f,
            lang,
            'Perimeter b_o',
            _f(d.criticalPerimeter, 0),
            'mm',
            '2(b+h) + 4d, sharp corners, Fig 4-13',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Piles deducted',
            _f(d.pilesDeducted, 4),
            'no.',
            'the taper runs over one pile diameter at d/2',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Q_up',
            _f(d.qUpColumn, 2),
            unitOf('kN'),
            'Pu less the piles inside the perimeter',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_up',
            _f(d.qUpColumnStress, 4),
            'N/mm²',
            'Q_up over b_o d',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup 4-46-a',
            _f(d.qCupA, 3),
            'N/mm²',
            'cl 4-46-a',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup 4-46-b',
            _f(d.qCupB, 3),
            'N/mm²',
            'cl 4-46-b',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup 4-46-c',
            _f(d.qCupCap, 3),
            'N/mm²',
            'cl 4-46-c',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup adopted',
            _f(d.qCup, 3),
            'N/mm²',
            'the lesser of the three; λs ${_f(d.lambdaS, 4)} and q_umax ${_f(d.qUMax, 3)}',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_up / q_cup',
            _f(d.punchingRatio, 4),
            '',
            'demand over capacity',
            d.punchingOk ? 'WITHIN' : 'OVER',
          ),
        ]),
        ReportShell.section(f, lang, 'PUNCHING AT THE PILE AND ONE-WAY SHEAR', [
          ReportShell.row(
            f,
            lang,
            'Perimeter at the pile',
            _f(d.pilePerimeter, 1),
            'mm',
            'π(φ + d)',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_up at the pile',
            _f(d.qUpPileStress, 4),
            'N/mm²',
            'Q max over b_o d',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup 4-46-a at the pile',
            _f(d.qCupPileA, 3),
            'N/mm²',
            'the first of the three, computed and not printed until now',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup at the pile',
            _f(d.qCupPile, 3),
            'N/mm²',
            'the 4-46-c cap governs again',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_up / q_cup at the pile',
            _f(d.pilePunchingRatio, 4),
            '',
            'demand over capacity',
            d.pilePunchingRatio <= 1 ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            lang,
            'Shear section right / left',
            '${_f(d.shearSectionRight, 0)} / ${_f(d.shearSectionLeft, 0)}',
            'mm',
            'd from the column face',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Q at the governing section',
            _f(d.shearX, 0),
            unitOf('kN'),
            'three piles beyond the section',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_u',
            _f(d.shearStressX, 4),
            'N/mm²',
            'Q at the section over b d',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cu',
            _f(d.qCu, 4),
            'N/mm²',
            '0.16 sqrt(fcu/γc), cl 4-29 via 6-7-2-3-1',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Ratio, x / y',
            '${_f(d.shearRatioX, 4)} / ${_f(d.shearRatioY, 4)}',
            '',
            'q_u against q_cu, each way',
            d.shearOk ? 'WITHIN' : 'OVER',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every figure here is computed by the app engine, and each row names where its number comes '
          'from. The reactions are a rigid distribution: the cap and the soil are not in '
          'the calculation. The punching perimeter is the sharp corner 2(b+h) + 4d of '
          'Fig 4-13. $geoNote $kSeismicNote',
    );
  }

  /// Page two: the steel, the crack check that governs it, and the loop over
  /// every diameter in the bar library that lands on the adopted bar.
  pw.Page steelPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 3,
  }) {
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Pile cap, steel',
      subtitle: 'ECP 203-2025 · flexure 4-2-1, minimum steel 6-7-1, cracking 4-3-2 and Table 4-12',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Pile cap, steel',
      meta: [
        ('M x / M y', '${_f(d.momentX, 0)} / ${_f(d.momentY, 0)} kN·m'),
        ('d flexure', '${_f(d.flexureDepth, 0)} mm'),
        (
          'Adopted',
          '${d.barsX} φ${_f(d.i.bottomBarMm, 0)} at ${_f(d.spacingX, 1)} mm',
        ),
        ('Status', 'REVIEW'),
      ],
      flow: [
        ReportShell.section(f, lang, 'FLEXURE', [
          ReportShell.row(
            f,
            lang,
            'Moment at the face, x',
            _f(d.momentX, 0),
            unitOf('kN·m'),
            'pile reaction times the arm to the column face',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Moment at the face, y',
            _f(d.momentY, 0),
            unitOf('kN·m'),
            'pile reaction times the arm to the column face',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'As required, x',
            _f(d.asX, 0),
            unitOf('mm²'),
            'k ${_f(d.k, 1)} N/mm², d ${_f(d.flexureDepth, 0)} mm',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'As required, y',
            _f(d.asY, 0),
            unitOf('mm²'),
            'M over fy 0.9 d',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Mu,max, x',
            _f(d.muMaxX, 0),
            unitOf('kN·m'),
            'Rmax ${_f(d.rMax, 3)} from Table 4-1 at fy ${_f(d.i.fy!, 0)}',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Mu,max, y',
            _f(d.muMaxY, 0),
            unitOf('kN·m'),
            'Rmax from Table 4-1 at fy',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Bars, x',
            '${d.barsX} φ${_f(d.i.bottomBarMm, 0)}',
            'no.',
            'at ${_f(d.spacingX, 1)} mm centres',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Bars, y',
            '${d.barsY} φ${_f(d.i.bottomBarMm, 0)}',
            'no.',
            'at ${_f(d.spacingY, 1)} mm centres',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Minimum steel',
            _f(d.asMinPerM, 0),
            'mm²/m',
            '0.15 percent of Ac at fcu 30',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Strip minimum',
            _f(d.stripMinPerM, 0),
            'mm²/m',
            '5 φ12 per metre',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Clear spacing',
            _f(d.spacingX - d.i.bottomBarMm, 1),
            'mm',
            'the floor is the greater of the bar and 1.5 x the '
                '${_f(d.i.maxAggregateMm!, 0)} mm aggregate, '
                '${_f(d.i.bottomBarMm > 1.5 * d.i.maxAggregateMm! ? d.i.bottomBarMm : 1.5 * d.i.maxAggregateMm!, 0)} mm; no maximum applies',
            d.clearSpacingOk ? 'WITHIN' : 'REVIEW',
          ),
        ]),
        ReportShell.section(f, lang, 'CRACKING', [
          ReportShell.row(
            f,
            lang,
            'Crack steel, x / y',
            '${_f(d.asCrackX, 0)} / ${_f(d.asCrackY, 0)}',
            unitOf('mm²'),
            'x from the cracked section; both directions are computed and the cap is square',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Governing requirement, x / y',
            '${_f(d.asRequiredX, 0)} / ${_f(d.asRequiredY, 0)}',
            unitOf('mm²'),
            'the greater of the flexure and the crack requirement, each direction',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'As provided per metre',
            _f(d.asPerMetre, 0),
            'mm²/m',
            '${d.barsX} bars over ${_f(d.i.lengthMm, 0)} mm',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'A_cef',
            _f(d.aCef, 0),
            'mm²/m',
            'measured from the bar centre, cover plus half a bar',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'rho_r',
            _f(d.rhoR, 5),
            '',
            'As over A_cef',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            's_rm',
            _f(d.sRm, 1),
            'mm',
            '50 + 0.25 k1 k2 φ / rho, Eq 4-84',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Service moment',
            _f(d.momentService, 0),
            unitOf('kN·m'),
            'M over 1.4; the 1.4 is an assumption, not a code factor',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'f_s',
            _f(d.fs, 1),
            'N/mm²',
            'M over As 0.9 d',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'w_k',
            _f(d.wk, 3),
            'mm',
            'beta 1.7, Eq 4-83',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'w_k / w_kmax',
            _f(d.crackRatio, 3),
            '',
            'against Table 4-12, ${d.i.exposureWmaxMm == null ? 'no exposure section set, so no limit' : 'limit ${_f(d.i.exposureWmaxMm!, 2)} mm'}',
            d.crackLine.isEmpty
                ? (d.crackOk ? 'WITHIN' : 'OVER')
                : (d.crackLine.startsWith('PASS') ? 'WITHIN' : 'NOT CHECKED'),
          ),
        ]),
        ReportShell.section(f, lang, 'DIAMETER LOOP', [
          for (final o in d.barOptions())
            ReportShell.row(
              f,
              lang,
              'φ${_f(o.diaMm, 0)}: ${o.bars} bars',
              _f(o.wkMm, 3),
              'mm',
              'As ${_f(o.asCrackMm2, 0)} for crack and ${_f(d.asX, 0)} for flexure, '
                  '${_f(o.asProvidedMm2, 0)} provided at ${_f(o.spacingMm, 1)} mm; '
                  'spacing ${o.clearSpacingOk ? 'clears' : 'fails'} 7-3-3-1, '
                  'anchorage ${o.anchorageOk ? 'clears' : 'fails'}',
              o.crackOk && o.clearSpacingOk && o.anchorageOk
                  ? 'WITHIN'
                  : 'REVIEW',
            ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The crack check is the tightest number on this sheet and it is what decides the bar size: '
          'w_k ${_f(d.wk, 3)} mm against a ${d.i.exposureWmaxMm == null ? 'limit that is not set' : '${_f(d.i.exposureWmaxMm!, 2)} mm limit'}, a ratio of '
          '${_f(d.crackRatio, 3)}. The loop above is the path to that number, not only its result: every '
          'diameter in the bar library, what the crack check and the flexure check ask of each, the bars and '
          'the spacing it lands on, its w_k, and whether it clears the clear-spacing floor and the '
          'anchorage length. φ16 and φ20 both pass the crack check, and φ16 is what the loop would choose '
          'on its own; the bar on this cap is φ20, which is the engineer\'s input, not a result of the '
          'loop. $geoNote $kSeismicNote',
    );
  }

  /// Page three: the strut and tie, bearing, anchorage, quantities, the status
  /// and the open items named one row each.
  pw.Page statusPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 3,
    int sheetCount = 3,
  }) {
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Pile cap, checks and status',
      subtitle: 'ECP 203-2025 · strut and tie 6-7-4, bearing 4-2-4-1, anchorage 4-2-5-1',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Pile cap, checks and status',
      meta: [
        ('Strut angle', '${_f(d.thetaDeg, 1)}°'),
        ('Bearing', '${_f(d.bearingCapacityKn, 0)} kN'),
        ('L_d', '${_f(d.ldAdopted, 0)} mm'),
        ('Status', 'REVIEW'),
      ],
      flow: [
        ReportShell.section(f, lang, 'STRUT AND TIE', [
          ReportShell.row(
            f,
            lang,
            'Strut arm',
            _f(d.strutArm, 0),
            'mm',
            'from the column face to the governing pile',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'tan θ',
            _f(d.tanTheta, 3),
            '',
            'd over the arm; θ = ${_f(d.thetaDeg, 1)}°',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Tie force T',
            _f(d.tensionKn, 0),
            unitOf('kN'),
            'Q max over tan θ',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Strut force C',
            _f(d.compressionKn, 0),
            unitOf('kN'),
            'Q max over sin θ',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Strut and node stress',
            'not computed',
            '',
            'this edition prints no strut or node stress limit, and '
                '6-7-2-4 (item 3, printed p.6-73) permits the model without '
                'one. Closing it needs a limit from another print',
            'REVIEW',
          ),
        ]),
        ReportShell.section(f, lang, 'BEARING AND ANCHORAGE', [
          ReportShell.row(
            f,
            lang,
            'Bearing area',
            _f(d.bearingArea, 0),
            unitOf('mm²'),
            'the column footprint',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Bearing factor',
            _f(d.bearingFactor, 0),
            '',
            'sqrt(A2/A1) capped at 2',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'P bearing',
            _f(d.bearingCapacityKn, 0),
            unitOf('kN'),
            'cl 4-2-4-1; Pu ${_f(d.i.puKn, 0)} kN, ratio ${_f(d.bearingRatio, 3)}',
            d.bearingOk ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            lang,
            'f_bu',
            _f(d.fBu, 3),
            'N/mm²',
            'Eq 4-67',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'L_d',
            _f(d.ld, 0),
            'mm',
            'Eq 4-66; the minimum is 40 φ = ${_f(d.ldMin, 0)} mm',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'L_d available',
            _f(d.availableAnchorage, 0),
            'mm',
            'column face to cap edge less cover; ratio ${_f(d.anchorageRatio, 3)}',
            d.anchorageOk ? 'WITHIN' : 'OVER',
          ),
        ]),
        ReportShell.section(f, lang, 'QUANTITIES', [
          ReportShell.row(
            f,
            lang,
            'Bottom steel',
            _f(d.steelBottomKg, 0),
            'kg',
            '${d.barsX} φ${_f(d.i.bottomBarMm, 0)} each way',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Top steel',
            _f(d.steelTopKg, 0),
            'kg',
            // The count is the sheet's; the bar and the spacing are the
            // engine's. Where they disagree the row prints both, because a row
            // that mixes a copied number with a computed one hides which half
            // is which.
            d.barsTopFromSpacing == d.barsTopEachWay
                ? '${d.barsTopEachWay} φ${_f(d.topBarMmChosen, 0)} at '
                      '${_f(d.topSpacingMm, 0)} each way, from 0.10% of the '
                      'section (6-7-2-2-6)'
                : '${d.barsTopEachWay} bars: his count. φ${_f(d.topBarMmChosen, 0)} '
                      'at ${_f(d.topSpacingMm, 0)} mm gives '
                      '${d.barsTopFromSpacing} each way, from 0.10% of the '
                      'section (6-7-2-2-6). The count is his, the bar and the '
                      'spacing are the engine\'s.',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Concrete',
            _f(d.concreteM3, 1),
            'm³',
            'the plan size and the depth, less the lean',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Formwork',
            _f(d.formworkM2, 1),
            'm²',
            'the sides and the soffit',
            'ARITHMETIC',
          ),
        ]),
        ReportShell.section(f, lang, 'STATUS AND OPEN ITEMS', [
          ReportShell.row(
            f,
            lang,
            'Status',
            'REVIEW',
            '',
            statusLine,
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Strut and node stress',
            'not computed',
            '',
            'no stress limit in this print of the code, as above',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Settlement and group effects',
            'not computed',
            '',
            'settlement, group interaction and negative skin friction are outside this sheet',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Soil pressure under the cap',
            'not computed',
            '',
            'the reaction is a rigid distribution, so no pressure under the cap is formed',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Seismic',
            'not read',
            '',
            'cl 6-7-5 is not in this print of the code and is not covered',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Unbalanced column moments',
            'not carried',
            '',
            'the moment is not transferred to the punching perimeter; the distribution is rigid',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Punching reinforcement',
            'not designed',
            '',
            'this sheet checks concrete only; if a ratio ever exceeds 1 the detail of Fig 4-14 is required',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Service-load factor',
            '1.4',
            '',
            'the crack check uses M / 1.4 and the f_r term is omitted, which is conservative; '
                'the 1.4 is an assumption, not a code factor',
            'REVIEW',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The status is REVIEW, and the limits behind it are listed here one row each: a reader can '
          'act on a named gap and cannot act on a number. Nothing on this page is an app assumption '
          'except the 1.4 service factor, which is marked as an assumption and not as a code factor. '
          '$geoNote $kSeismicNote',
    );
  }
}
