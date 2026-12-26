// The combined footing sheet: a two-column base, ported block by block.
//
// Every block of the design is here, and the two places where the
// app chooses for itself say so on the page rather than in a comment:
// the transverse arm, where the ported cell doubled the cantilever, and the top
// steel, which the ported sheet does not design at all.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;

import '../l10n.dart';

import '../seismic_note_text.dart';

import '../combined_footing_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';
import '../app_identity.dart';

class CombinedFootingPdfReport {
  const CombinedFootingPdfReport({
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
  final CombinedFootingDesign design;
  final bool isDemo;

  static double _perMetre(double areaMm2, double widthMm) =>
      areaMm2 * 1000 / widthMm;

  double _barArea(double diaMm) => 3.14159265358979 * diaMm * diaMm / 4;

  String _f(double v, int places) => v.toStringAsFixed(places);

  /// The two pages as one file, which is what the screen's export button sends
  /// and what the set carries: the same builder, so the file cannot drift.
  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Combined footing')} — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(page(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(flexurePage(f, doc, sheetNumber: 2, sheetCount: 2));
    return doc.save();
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Combined footing',
      subtitle: 'ECP 203-2025 · combined footing · cl 6-7-1-1, 6-7-2, 6-7-2-3',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Combined footing',
      meta: [
        ('P1 / P2', '${_f(d.i.p1Kn, 0)} / ${_f(d.i.p2Kn, 0)} kN'),
        ('Spacing', '${_f(d.i.spacingMm, 0)} mm c/c'),
        (
          'Size',
          '${_f(d.i.widthMm, 0)} × ${_f(d.lengthMm, 0)} × ${_f(d.i.thicknessMm, 0)} mm',
        ),
        ('Status', 'REVIEW'),
      ],
      flow: [
        ReportShell.section(f, lang, 'GEOMETRY AND CENTROID, CL 6-7-1', [
          ReportShell.row(
            f,
            lang,
            'Sum of service loads',
            _f(d.sumServiceKn, 0),
            unitOf('kN'),
            'the two columns service loads, summed',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Resultant from column 1',
            _f(d.resultantFromC1Mm, 0),
            'mm',
            'each column load times its distance from column 1',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Required area',
            _f(d.requiredAreaM2, 3),
            'm²',
            'the service load over the allowable bearing pressure',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Required length',
            _f(d.requiredLengthMm, 1),
            'mm',
            'the required area over the width',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Adopted length',
            _f(d.lengthMm, 0),
            'mm',
            'rounded up to 50 mm',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Footing self weight',
            _f(d.selfWeightKn, 1),
            unitOf('kN'),
            'the footings own weight, from its size and depth',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Total service load',
            _f(d.totalServiceKn, 1),
            unitOf('kN'),
            'the service loads plus the footing self weight',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Overhang a1 / a2',
            '${_f(d.a1Mm, 0)} / ${_f(d.a2Mm, 0)}',
            'mm',
            'the adopted length less the columns, halved',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Eccentricity of the resultant',
            _f(d.eccentricityMm, 1),
            'mm',
            'the resultant against the centre of the adopted length',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q average / max / min',
            '${_f(d.qAvgKnm2, 1)} / ${_f(d.qMaxKnm2, 1)} / ${_f(d.qMinKnm2, 1)}',
            unitOf('kN/m²'),
            'the load over the area, with the eccentricity both ways',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q max / q allowable',
            _f(d.utilisation, 3),
            '',
            'q max against the allowable pressure',
            d.utilisation <= 1.0 ? 'WITHIN' : 'OVER',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'RIGIDITY GATE, CL 6-7-2-3, EQ 6-60', [
          ReportShell.row(
            f,
            lang,
            'I per metre of strip',
            _f(d.inertiaPerM, 4),
            'm⁴/m',
            'b t cubed over 12 for a metre strip',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Relative stiffness K_r',
            _f(d.relativeStiffnessKr, 3),
            '',
            'the column stiffness against the strips, limit 0.050',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'β',
            _f(d.betaPerM, 3),
            '1/m',
            'from the relative stiffness K_r',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            '1.75 / β',
            _f(d.spanLimitMm, 0),
            'mm',
            '1.75 over beta',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Adjacent spacing',
            _f(d.adjacentSpacingMm, 0),
            'mm',
            'the clear distance to the adjacent footing',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Classification',
            d.rigid ? 'RIGID' : 'FLEXIBLE',
            '',
            d.rigid
                ? 'linear pressure allowed, so no redistribution is taken'
                : 'a linear pressure is not allowed',
            d.rigid ? 'WITHIN' : 'REVIEW',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(
          f,
          lang,
          'ULTIMATE PRESSURE AND THE GOVERNING SECTIONS',
          [
            ReportShell.row(
              f,
              lang,
              'V ultimate',
              _f(d.totalUltimateKn, 1),
              unitOf('kN'),
              'the factored loads of the two columns',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'q ultimate max / min',
              '${_f(d.quMaxKnm2, 1)} / ${_f(d.quMinKnm2, 1)}',
              unitOf('kN/m²'),
              'the factored load over the area, with the eccentricity',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Strip load w',
              _f(d.stripLoadKnm, 3),
              unitOf('kN/m'),
              'the factored columns only, spread over the strip',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Largest sagging M',
              _f(d.maxSaggingKnm, 1),
              unitOf('kN·m'),
              'the factored strip load on the span, at the column centre',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Largest hogging M',
              _f(d.maxHoggingKnm, 1),
              unitOf('kN·m'),
              'the factored strip load at the support',
              'ARITHMETIC',
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'ONE-WAY SHEAR AND PUNCHING', [
          ReportShell.row(
            f,
            lang,
            'Sections at d from the faces',
            '${_f(d.s1Mm, 0)} / ${_f(d.s2Mm, 0)} / ${_f(d.s3Mm, 0)} / ${_f(d.s4Mm, 0)}',
            'mm',
            'd from each column face',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'V at those sections',
            '${_f(d.vS1Kn, 1)} / ${_f(d.vS2Kn, 1)} / ${_f(d.vS3Kn, 1)} / ${_f(d.vS4Kn, 1)}',
            unitOf('kN'),
            'the factored load outside each section',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_u / q_cu, length',
            '${_f(d.quLongitudinalNmm2, 3)} / ${_f(d.qcuNmm2, 3)}',
            'N/mm²',
            'demand against capacity, ratio ${_f(d.shearRatioLongitudinal, 3)}',
            d.shearRatioLongitudinal <= 1.0 ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            lang,
            'q_u / q_cu, transverse',
            _f(d.shearRatioTransverse, 3),
            '',
            'the transverse section, demand against capacity',
            d.shearRatioTransverse <= 1.0 ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            lang,
            'Punching perimeter b_o',
            _f(d.punchingPerimeterMm, 1),
            'mm',
            'at d/2 from the column, with rounded corners',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Punching load / stress',
            '${_f(d.punchingLoadKn, 1)} kN / ${_f(d.qupNmm2, 3)} N/mm²',
            '',
            'the punching load over the perimeter area',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_cup used',
            _f(d.qcupUsedNmm2, 3),
            'N/mm²',
            'the lesser of the three 4-46 expressions',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'q_up / q_cup',
            _f(d.punchingRatio, 3),
            '',
            'demand against capacity',
            d.punchingRatio <= 1.0 ? 'WITHIN' : 'OVER',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'Every figure on this sheet is the app engine\'s, and each row names where its number comes '
          'from. Two places the app chooses for itself are named above: the transverse arm, taken from '
          'the column face rather than the full projection, which would be four times the moment; and '
          'the top steel, which is the app own design. '
          'The pressure is uniform because the resultant sits at the centroid by geometry, not because the '
          'method cannot carry a trapezoid. The transverse arm difference and the moment it gives are on the '
          'next page, with the flexure and the strap beam. The soil pressure, the elastic modulus and the '
          'subgrade modulus are inputs from the geotechnical report; nothing here derives them. '
          '$kSeismicNote',
    );
  }

  /// Page two: the flexure, the top steel the app designs itself, the
  /// transverse arm it doubles, and the strap beam.
  pw.Page flexurePage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Combined footing, steel',
      subtitle: 'ECP 203-2025 · flexure cl 4-2-1, minimum steel 6-7-1, strap beam block 12',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Combined footing, steel',
      meta: [
        (
          'M+ / M-',
          '${_f(d.maxSaggingKnm, 1)} / ${_f(d.maxHoggingKnm, 1)} kN·m',
        ),
        ('d flexure', '${_f(d.flexureDepthMm, 0)} mm'),
        (
          'Size',
          '${_f(d.i.widthMm, 0)} × ${_f(d.lengthMm, 0)} × ${_f(d.i.thicknessMm, 0)} mm',
        ),
        ('Status', 'REVIEW'),
      ],
      flow: [
        ReportShell.section(f, lang, 'FLEXURE, CL 4-2-1 AND 6-7-1', [
          ReportShell.row(
            f,
            lang,
            'Moments, strip basis',
            '${_f(d.maxSaggingKnm, 1)} / ${_f(d.maxHoggingKnm, 1)}',
            unitOf('kN·m'),
            'the moments are for the full ${_f(d.i.widthMm, 0)} mm strip, as the steel formula above shows '
                '(it multiplies by the width); per metre they are '
                '${_f(d.maxSaggingKnm * 1000 / d.i.widthMm, 3)} and '
                '${_f(d.maxHoggingKnm.abs() * 1000 / d.i.widthMm, 3)} kN·m/m',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Bottom steel from M+',
            _f(_perMetre(d.asBottomRequiredMm2, d.i.widthMm), 0),
            'mm²/m',
            '${_f(d.asBottomRequiredMm2, 1)} mm² across the ${_f(d.i.widthMm, 0)} mm width',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Minimum / strip minimum',
            '${_f(_perMetre(d.asMinMm2, d.i.widthMm), 0)} / ${_f(_perMetre(d.stripMinMm2, d.i.widthMm), 0)}',
            'mm²/m',
            '0.15 percent at fy 400 (${_f(d.asMinMm2, 0)} mm² total), and 5 phi 12 per '
                'metre (${_f(d.stripMinMm2, 0)} total)',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Adopted bottom steel',
            '${d.barsLongitudinal} φ${_f(d.i.bottomBarMm, 0)} = '
                '${_f(_perMetre(d.barsLongitudinal * _barArea(d.i.bottomBarMm), d.i.widthMm), 0)}',
            'mm²/m',
            '${_f(d.barsLongitudinal * _barArea(d.i.bottomBarMm), 0)} mm² provided '
                'against ${_f(d.asBottomRequiredMm2, 1)} required, bars along the ${_f(d.lengthMm, 0)} mm length '
                'at ${_f(d.barSpacingMm, 1)} mm across the ${_f(d.i.widthMm, 0)} mm width, '
                '${_f(d.barSpacingMm - d.i.bottomBarMm, 1)} mm clear',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Which moment designs the bottom steel',
            'the sagging one',
            '',
            'the bottom steel is designed from the sagging moment at the column centre; the hogging '
                'moment at the support designs the top steel. Both moments are printed above, so the '
                'basis of each is on the page',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Top steel from the hogging moment',
            _f(_perMetre(d.asTopRequiredMm2, d.i.widthMm), 0),
            'mm²/m',
            'the app design: ${_f(d.asTopRequiredMm2, 0)} mm² across the ${_f(d.i.widthMm, 0)} mm width, '
                'd ${_f(d.topDepthMm, 0)} mm from the top face, cover per 2-28; the ported sheet carries none '
                'for this moment',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            lang,
            'Adopted top steel',
            '${d.barsTop} φ${_f(d.i.topBarMm, 0)} = '
                '${_f(_perMetre(d.barsTop * _barArea(d.i.topBarMm), d.i.widthMm), 0)}',
            'mm²/m',
            '${_f(d.barSpacingTopMm, 1)} mm across the ${_f(d.i.widthMm, 0)} mm width, '
                '${_f(d.clearSpacingTopMm, 1)} mm clear against the cl 7-3-3-1 floor of '
                '${d.clearSpacingFloorMm == null ? 'the bar (no aggregate entered)' : '${_f(d.clearSpacingFloorMm!, 1)} mm (the bar and 1.5 x the ${_f(d.i.maxAggregateMm!, 0)} mm aggregate)'}'
                '${d.clearSpacingOk == null ? '; no verdict: the aggregate is not entered' : d.clearSpacingOk! ? '; WITHIN' : '; REVIEW'}; provided '
                '${_f(d.barsTop * _barArea(d.i.topBarMm), 0)} mm² against '
                '${_f(d.asTopRequiredMm2, 0)} required',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            lang,
            'Transverse moment per metre',
            _f(d.transverseMomentKnmPerM, 1),
            'kN·m/m',
            'the cantilever measured from the column face, half the projection, not the full '
                'projection: a doubled arm would give four times the moment. The transverse steel is '
                'the minimum either way, so the choice of arm does not change it',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            lang,
            'Transverse steel per metre',
            '${_f(d.asTransversePerM, 0)} / ${_f(d.asTransverseAdoptedPerM, 0)}',
            'mm²/m',
            'required / adopted in the transverse direction from the app arm, the same terms in the transverse direction; '
                'the minimum is ${_f(d.asTransverseMinPerM, 0)} mm²/m',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            lang,
            'Transverse shear stress / capacity',
            '${_f(d.quTransverseNmm2, 3)} / ${_f(d.qcupANmm2, 3)}',
            'N/mm²',
            'the transverse section the app uses, computed and never printed until now',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            lang,
            'Strap beam limit / stress',
            '${_f(d.strapMomentLimitKnm, 1)} / ${_f(d.strapShearStressNmm2, 3)}',
            'kN·m / N/mm²',
            'the limit the strap ratio above divides by, and the stress it is a ratio of; with the resultant at '
                'e = 0 the beam is not required, so the stress is zero and no verdict is claimed',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Strap beam',
            d.strapRequired
                ? 'required: M ${_f(d.strapMomentKnm, 1)} kN·m, V ${_f(d.strapShearKn, 1)} kN'
                : 'NOT REQUIRED: e = 0',
            '',
            d.strapRequired
                ? 'clear span ${_f(d.strapClearSpanMm, 0)} mm, d ${_f(d.strapDepthMm, 0)} mm, As ${_f(d.asStrapMm2, 0)} mm², q/q_cu ${_f(d.strapShearRatio, 3)}'
                : 'the resultant sits at the centre, so there is no eccentricity for the beam to carry',
            d.strapRequired && !d.strapSectionAdequate
                ? 'REVIEW'
                : 'ARITHMETIC',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The bottom steel is designed from the sagging moment at the column centre and the top steel '
          'from the hogging moment at the support; both moments are printed above so the basis of each '
          'is on the page. The top steel is the app own design - the sheet this was ported from carries '
          'none for the hogging moment. The transverse arm is the cantilever from the column face, half '
          'the projection, because a doubled arm gives four times the moment; the transverse steel is '
          'the minimum either way. The strap beam is designed in full: with the resultant at the centre '
          'there is no eccentricity, so it prints NOT REQUIRED, and with the resultant off centre it '
          'designs and says so when a 400 x 900 section cannot carry the moment it is given. The soil '
          'pressure, the elastic modulus and the subgrade modulus are inputs from the geotechnical '
          'report; nothing here derives them.',
    );
  }
}
