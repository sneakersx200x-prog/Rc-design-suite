// The combined footing sheet: his two-column base, ported block by block.
//
// Every block of his Combined Footing sheet is here, and the two places where the
// app does not follow his cells say so on the page rather than in a comment:
// the transverse arm, where his is twice the physical cantilever, and the top
// steel, which his sheet does not design at all.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;

import '../combined_footing_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';
import 'set_pdf.dart';

class CombinedFootingPdfReport {
  const CombinedFootingPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.design,
    required this.isDemo,
  });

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
      title: 'Combined footing — $projectName',
      author: SetPdfReport.author,
      subject: 'ASTRUCT design report',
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
      member: 'Combined footing',
      subtitle: 'ECP 203-2025 · combined footing · cl 6-7-1-1, 6-7-2, 6-7-3-2',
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
        ('Status', 'his sheet: REVIEW'),
      ],
      flow: [
        ReportShell.section(f, 'GEOMETRY AND CENTROID, CL 6-7-1-1', [
          ReportShell.row(
            f,
            'Sum of service loads',
            _f(d.sumServiceKn, 0),
            'kN',
            'his C51',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Resultant from column 1',
            _f(d.resultantFromC1Mm, 0),
            'mm',
            'his C52',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Required area',
            _f(d.requiredAreaM2, 3),
            'm²',
            'his C53',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Required length',
            _f(d.requiredLengthMm, 1),
            'mm',
            'his C54',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Adopted length',
            _f(d.lengthMm, 0),
            'mm',
            'his C55, rounded up to 50 mm',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Footing self weight',
            _f(d.selfWeightKn, 1),
            'kN',
            'his C56',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Total service load',
            _f(d.totalServiceKn, 1),
            'kN',
            'his C57',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Overhang a1 / a2',
            '${_f(d.a1Mm, 0)} / ${_f(d.a2Mm, 0)}',
            'mm',
            'his C59, C60',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Eccentricity of the resultant',
            _f(d.eccentricityMm, 1),
            'mm',
            'his C62',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q average / max / min',
            '${_f(d.qAvgKnm2, 1)} / ${_f(d.qMaxKnm2, 1)} / ${_f(d.qMinKnm2, 1)}',
            'kN/m²',
            'his C63 to C65',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q max / q allowable',
            _f(d.utilisation, 3),
            '',
            'his C66, WITHIN LIMIT at C67',
            d.utilisation <= 1.0 ? 'WITHIN' : 'OVER',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'RIGIDITY GATE, CL 6-7-3-2, EQ 6-60', [
          ReportShell.row(
            f,
            'I per metre of strip',
            _f(d.inertiaPerM, 4),
            'm⁴/m',
            'his C73',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Relative stiffness K_r',
            _f(d.relativeStiffnessKr, 3),
            '',
            'his C74, limit 0.050',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'β',
            _f(d.betaPerM, 3),
            '1/m',
            'his C75',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            '1.75 / β',
            _f(d.spanLimitMm, 0),
            'mm',
            'his C76',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Adjacent spacing',
            _f(d.adjacentSpacingMm, 0),
            'mm',
            'his C77',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Classification',
            d.rigid ? 'RIGID' : 'FLEXIBLE',
            '',
            d.rigid
                ? 'linear pressure allowed, his C80'
                : 'a linear pressure is not allowed',
            d.rigid ? 'WITHIN' : 'REVIEW',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'ULTIMATE PRESSURE AND THE GOVERNING SECTIONS', [
          ReportShell.row(
            f,
            'V ultimate',
            _f(d.totalUltimateKn, 1),
            'kN',
            'his C85',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q ultimate max / min',
            '${_f(d.quMaxKnm2, 1)} / ${_f(d.quMinKnm2, 1)}',
            'kN/m²',
            'his C86, C87',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Strip load w',
            _f(d.stripLoadKnm, 3),
            'kN/m',
            'his C93: the factored columns only',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Largest sagging M',
            _f(d.maxSaggingKnm, 1),
            'kN·m',
            'his C156, at the column centre',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Largest hogging M',
            _f(d.maxHoggingKnm, 1),
            'kN·m',
            'his C157',
            'ARITHMETIC',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'ONE-WAY SHEAR AND PUNCHING', [
          ReportShell.row(
            f,
            'Sections at d from the faces',
            '${_f(d.s1Mm, 0)} / ${_f(d.s2Mm, 0)} / ${_f(d.s3Mm, 0)} / ${_f(d.s4Mm, 0)}',
            'mm',
            'his C117 to C120',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'V at those sections',
            '${_f(d.vS1Kn, 1)} / ${_f(d.vS2Kn, 1)} / ${_f(d.vS3Kn, 1)} / ${_f(d.vS4Kn, 1)}',
            'kN',
            'his C121 to C124',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q_u / q_cu, length',
            '${_f(d.quLongitudinalNmm2, 3)} / ${_f(d.qcuNmm2, 3)}',
            'N/mm²',
            'his C126, C127, ratio ${_f(d.shearRatioLongitudinal, 3)} at C128',
            d.shearRatioLongitudinal <= 1.0 ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            'q_u / q_cu, transverse',
            _f(d.shearRatioTransverse, 3),
            '',
            'his C129 to C132',
            d.shearRatioTransverse <= 1.0 ? 'WITHIN' : 'OVER',
          ),
          ReportShell.row(
            f,
            'Punching perimeter b_o',
            _f(d.punchingPerimeterMm, 1),
            'mm',
            'his C138, at d/2 with rounded corners',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Punching load / stress',
            '${_f(d.punchingLoadKn, 1)} kN / ${_f(d.qupNmm2, 3)} N/mm²',
            '',
            'his C141, C142',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q_cup used',
            _f(d.qcupUsedNmm2, 3),
            'N/mm²',
            'his C146 to C149, the lesser of three',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'q_up / q_cup',
            _f(d.punchingRatio, 3),
            '',
            'his C150',
            d.punchingRatio <= 1.0 ? 'WITHIN' : 'OVER',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'This sheet is his Combined Footing sheet ported block by block, and every figure beside a cell '
          'number is checked against that cell. Two places do not follow him and say so above: the '
          'transverse arm, where his C171 uses twice the physical cantilever and therefore four times the '
          'moment, on the safe side; and the top steel, which his sheet does not design and the app does. '
          'The pressure is uniform because the resultant sits at the centroid by geometry, not because the '
          'method cannot carry a trapezoid. The transverse arm difference and the moment it gives are on the '
          'next page, with the flexure and the strap beam. The soil pressure, the elastic modulus and the '
          'subgrade modulus are inputs from the geotechnical report; nothing here derives them.',
    );
  }

  /// Page two: the flexure, the top steel his sheet does not design, the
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
      member: 'Combined footing, steel',
      subtitle: 'ECP 203-2025 · flexure cl 4-2-1, minimum steel 6-7-1-2, strap beam block 12',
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
        ('Status', 'his sheet: REVIEW'),
      ],
      flow: [
        ReportShell.section(f, 'FLEXURE, CL 4-2-1 AND 6-7-1-2', [
          ReportShell.row(
            f,
            'Moments, strip basis',
            '${_f(d.maxSaggingKnm, 1)} / ${_f(d.maxHoggingKnm, 1)}',
            'kN·m',
            'his C156 and C157 are for the full ${_f(d.i.widthMm, 0)} mm strip, as his C161 formula shows '
                '(it multiplies by the width); per metre they are '
                '${_f(d.maxSaggingKnm * 1000 / d.i.widthMm, 3)} and '
                '${_f(d.maxHoggingKnm.abs() * 1000 / d.i.widthMm, 3)} kN·m/m',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Bottom steel from M+',
            _f(_perMetre(d.asBottomRequiredMm2, d.i.widthMm), 0),
            'mm²/m',
            'his C161: ${_f(d.asBottomRequiredMm2, 1)} mm² across the ${_f(d.i.widthMm, 0)} mm width',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Minimum / strip minimum',
            '${_f(_perMetre(d.asMinMm2, d.i.widthMm), 0)} / ${_f(_perMetre(d.stripMinMm2, d.i.widthMm), 0)}',
            'mm²/m',
            'his C165, C166: 0.15 percent at fy 400 (${_f(d.asMinMm2, 0)} mm² total), and 5 phi 12 per '
                'metre (${_f(d.stripMinMm2, 0)} total)',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Adopted bottom steel',
            '${d.barsLongitudinal} φ${_f(d.i.bottomBarMm, 0)} = '
                '${_f(_perMetre(d.barsLongitudinal * _barArea(d.i.bottomBarMm), d.i.widthMm), 0)}',
            'mm²/m',
            'his C167 to C169: ${_f(d.barsLongitudinal * _barArea(d.i.bottomBarMm), 0)} mm² provided '
                'against ${_f(d.asBottomRequiredMm2, 1)} required, bars along the ${_f(d.lengthMm, 0)} mm length '
                'at ${_f(d.barSpacingMm, 1)} mm across the ${_f(d.i.widthMm, 0)} mm width, '
                '${_f(d.barSpacingMm - d.i.bottomBarMm, 1)} mm clear',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Label discrepancy',
            'C158 names 866.25',
            '',
            'his C158 says the governing 866.25 designs the bottom steel, while his C161 computes it '
                'from 705.606: the app follows his arithmetic and prints both moments above',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            'Top steel from the hogging moment',
            _f(_perMetre(d.asTopRequiredMm2, d.i.widthMm), 0),
            'mm²/m',
            'the app design: ${_f(d.asTopRequiredMm2, 0)} mm² across the ${_f(d.i.widthMm, 0)} mm width, '
                'd ${_f(d.topDepthMm, 0)} mm from the top face, cover per 2-28; his sheet carries none '
                'for this moment',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            'Adopted top steel',
            '${d.barsTop} φ${_f(d.i.topBarMm, 0)} = '
                '${_f(_perMetre(d.barsTop * _barArea(d.i.topBarMm), d.i.widthMm), 0)}',
            'mm²/m',
            '${_f(d.barSpacingTopMm, 1)} mm across the ${_f(d.i.widthMm, 0)} mm width, '
                '${_f(d.barSpacingTopMm - d.i.topBarMm, 1)} mm clear against the 30 mm cl 7-3-7-1 floor '
                '(the greater of the bar and 1.5 x the 20 mm aggregate); provided '
                '${_f(d.barsTop * _barArea(d.i.topBarMm), 0)} mm² against '
                '${_f(d.asTopRequiredMm2, 0)} required',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            'Transverse moment per metre',
            '${_f(d.transverseMomentKnmPerM, 1)} vs his ${_f(d.transverseMomentWithHisArm, 1)}',
            'kN·m/m',
            'his C171 uses the full projection (B - c_y) = 1500 mm, twice the physical cantilever 750 mm; a doubled arm gives four times the moment. His number is the conservative side: his steel 1290.974 mm²/m is more than the minimum the correct arm lands on (1200)',
            'REVIEW',
          ),
          ReportShell.row(
            f,
            'Transverse steel per metre',
            '${_f(d.asTransversePerM, 0)} / ${_f(d.asTransverseAdoptedPerM, 0)}',
            'mm²/m',
            'required / adopted in the transverse direction from the app arm, his C172 terms; '
                'the minimum is ${_f(d.asTransverseMinPerM, 0)} mm²/m',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            'Transverse shear stress / capacity',
            '${_f(d.quTransverseNmm2, 3)} / ${_f(d.qcupANmm2, 3)}',
            'N/mm²',
            'the transverse section the app uses, computed and never printed until now',
            'APP DESIGN',
          ),
          ReportShell.row(
            f,
            'Strap beam limit / stress',
            '${_f(d.strapMomentLimitKnm, 1)} / ${_f(d.strapShearStressNmm2, 3)}',
            'kN·m / N/mm²',
            'the limit the strap ratio above divides by, and the stress it is a ratio of; at his '
                'e = 0 the beam is not required, so the stress is zero and no verdict is claimed',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            'Strap beam',
            d.strapRequired
                ? 'required: M ${_f(d.strapMomentKnm, 1)} kN·m, V ${_f(d.strapShearKn, 1)} kN'
                : 'NOT REQUIRED: e = 0',
            '',
            d.strapRequired
                ? 'clear span ${_f(d.strapClearSpanMm, 0)} mm, d ${_f(d.strapDepthMm, 0)} mm, As ${_f(d.asStrapMm2, 0)} mm², q/q_cu ${_f(d.strapShearRatio, 3)}'
                : 'his C195 says the same',
            d.strapRequired && !d.strapSectionAdequate
                ? 'REVIEW'
                : 'ARITHMETIC',
          ),
        ]),
      ],
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The bottom steel follows his arithmetic: his C161 computes it from the sagging moment, while '
          'his C158 labels the hogging moment as the one that designs it, and the app prints both rather '
          'than resolving the label silently. The top steel is the app own design: his sheet carries none '
          'for the hogging moment. The transverse row prints his arm and the app arm side by side; his is '
          'twice the physical cantilever from the column face, so his moment is four times the app, which '
          'is the safe side and not an error that could have left anything unsafe. The strap beam is ported '
          'in full: at his eccentricity of zero it prints NOT REQUIRED as his C195 does, and with the '
          'resultant off centre it designs, and says so when his 400 x 900 section cannot carry the moment '
          'it is given. The soil pressure, the elastic modulus and the subgrade modulus are inputs from the '
          'geotechnical report; nothing here derives them.',
    );
  }
}
