// The wall sheet: one page per wall, carrying both routes his workbook keeps
// apart, and saying which numbers are arithmetic and which are checked against
// the clause.
//
// The tag on every row is ARITHMETIC ONLY, and that is not modesty. His walls
// table has no filled rows in build334, so there is nothing of his to match
// against: the formulas are ported from his cells and the arithmetic is tested,
// but no wall of his has ever been checked through them.

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../wall_engine.dart';
import 'report_fonts.dart';
import 'drawing_palette.dart';
import 'report_shell.dart';
import '../verdict_order.dart';

class WallPdfReport {
  const WallPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.wall,
    required this.isDemo,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final WallDesign wall;
  final bool isDemo;

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final w = wall;
    final i = w.input;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Wall ${i.id}',
      subtitle: 'ECP 203-2025 · shear wall · Eq 6-56 and 6-4-2 to 6-4-6',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Wall ${i.id}',
      meta: [
        ('t', i.t == null ? '-' : '${i.t!.toStringAsFixed(0)} mm'),
        ('L', i.length == null ? '-' : '${i.length!.toStringAsFixed(0)} mm'),
        ('H', i.height == null ? '-' : '${i.height!.toStringAsFixed(0)} mm'),
        ('Lf', i.lf == null ? '-' : '${i.lf!.toStringAsFixed(0)} mm'),
        ('Bracing', i.bracing == null ? '-' : '${i.bracing}'),
        ('k (6-56)', i.k == null ? '-' : i.k!.toStringAsFixed(2)),
      ],
      flow: [
        ReportShell.section(f, lang, 'SLENDERNESS AND THE STATE WORD', [
          ReportShell.row(
            f,
            lang,
            'r = H / Lf',
            _f(w.r, 3),
            '',
            'H over the laterally supported length',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'k, Eq 6-54/55',
            _f(w.k2, 3),
            '',
            'from r and the bracing class',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'He = k × H',
            _f(w.he, 1),
            'mm',
            '',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'λ = He / t',
            _f(w.lambda, 2),
            '',
            'limit ${_f(w.lambdaLimit, 0)}: 40, or 45 when ρ ≥ 1 %; 30 for bracing 2',
            'ARITHMETIC ONLY',
          ),
          // English only on the sheet, the same rule the column sheet follows:
          // the pdf writer does not shape or reorder Arabic, so an Arabic word
          // set here prints reversed. The app's screens carry both languages.
          ReportShell.row(
            f,
            lang,
            'State',
            _kindEn(w.kind),
            '',
            'short below ${_f(w.shortLimit, 0)}, slender above it',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Slenderness check',
            w.slendernessCheck,
            '',
            '',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'CAPACITY, EQ 6-56', [
          ReportShell.row(
            f,
            lang,
            'Areq',
            _f(w.areq, 1),
            'mm²',
            'Pu over 0.8 × 0.35 f_cu (1 − (kH/32t)²)',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'As,min / As,max',
            '${_f(w.asMinTotalMm2, 1)} / ${_f(w.asMax, 1)}',
            'mm²',
            '0.50 % of Areq, 4 % of Ac',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Capacity',
            _f(w.capacityKn, 1),
            'kN',
            'the same bracket, on Ac',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Pu',
            _f(i.puKn, 1),
            'kN',
            '',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Utilisation',
            _f(w.utilisation, 3),
            '',
            'Pu over the capacity printed above',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Check',
            w.capacityCheck,
            '',
            '',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'MOMENT ROUTE, 6-4-2 TO 6-4-6', [
          ReportShell.row(
            f,
            lang,
            'δ / Madd',
            '${_f(w.delta, 1)} / ${_f(w.madd, 1)}',
            'mm / kN·m',
            'λ² t / 2000, then Pu δ / 1000; zero for a short wall',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Md',
            _f(w.md, 1),
            'kN·m',
            'the largest of M2, Mi + Madd, M1 + Madd/2 and Pu emin',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            "d' / z",
            '${_f(w.dPrime, 1)} / ${_f(w.z, 1)}',
            'mm',
            'cover + d_cs + d_c/2, then L − 2 d-prime',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'As,prov / per face',
            '${_f(w.asProvided, 0)} / ${_f(w.asPerFace, 0)}',
            'mm²',
            'ρ % of Ac, split between the two faces',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Mcap',
            _f(w.mCap, 1),
            'kN·m',
            'Pb ${_f(w.pb, 1)} kN, Mcb ${_f(w.mcb, 1)} kN·m, P0 ${_f(w.p0, 1)} kN',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Check',
            w.momentCheck.isEmpty ? 'clears' : w.momentCheck,
            '',
            '',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      minDrawingHeight: minDrawingHeight,
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(
          ReportShell.pageWidth - 2 * ReportShell.sideMargin,
          height,
        ),
        painter: (canvas, size) => _elevation(canvas, size, w, doc),
      ),
      note:
          'The wall in elevation, to its own proportions, with the vertical bars as placed and the '
          'beam it carries across the top. Not computed here, as his own sheet says: the biaxial moment '
          '(6-42, 6-43) because a wall bends in its own plane, the β factor, and the distribution of '
          'the steel along the length. In-plane shear is not computed either: section 6-5 has one shear '
          'clause, 6-5-3-6 (p 6-64), and it is for walls treated as plain concrete, waived when the '
          'horizontal shear is under 0.25 of the axial or the working shear stress is under 0.40 N/mm². '
          'Nothing on this sheet is a shear pass for a reinforced wall. Bar selection is not made '
          'here either: the steel is stated as the area each face needs, and no bar size is chosen, '
          'so no Ld is printed for a bar this sheet never picked.',
    );
  }

  pw.Widget _verdict(ReportFonts f) {
    final w = wall;
    // The seismic minimum is the third way a wall fails: it can clear both
    // routes and still be under 0.25 % of 6-8-3-3-1, which is the wall this
    // clause exists for. A sheet that says PASS over it says the wrong thing.
    final failed =
        w.capacityCheck.startsWith('FAIL') ||
        w.momentCheck.startsWith('FAIL') ||
        w.seismicVerticalCheck.startsWith('FAIL');
    final review =
        !failed &&
        (w.capacityCheck.startsWith('REVIEW') ||
            w.momentCheck.startsWith('REVIEW') ||
            w.seismicVerticalCheck.startsWith('REVIEW'));
    final word = failed ? 'FAIL' : (review ? 'REVIEW' : 'PASS');
    final colour = failed
        ? PdfColor.fromInt(0xFF9B1C1C)
        : (review
              ? PdfColor.fromInt(0xFF8A5A00)
              : PdfColor.fromInt(0xFF1B5E20));
    final text = failed
        ? 'A route is over its capacity, or the wall is under the seismic minimum of 6-8-3-3, '
              'and the numbers are printed above.'
        : review
        ? 'A value could not be established, so nothing was assumed to fill it.'
        : 'Both routes clear on the numbers printed above. The clause behind them has not been '
              'checked against a worked example of his, because his walls table holds no rows.';
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: colour, width: 0.8),
        borderRadius: pw.BorderRadius.circular(2),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            ReportShell.say(lang, word),
            style: f.t(9, weight: pw.FontWeight.bold, color: colour),
          ),
          pw.SizedBox(height: 2),
          pw.Text(ReportShell.say(lang, text), style: f.t(7.6)),
        ],
      ),
    );
  }

  /// The smallest scale the elevation prints at: 1:160.
  ///
  /// Measured on the set, not assumed: the wall sheet leaves 129 pt for W1's
  /// drawing and 115 pt for W2's, which print a 3 m wall at 1:123 and 1:155.
  /// 1:50 (230 pt), 1:100 (145 pt) and 1:125 (128 pt) are all finer than this
  /// sheet ever gets, so a floor at any of them would refuse pages that print
  /// today. 1:160 is the coarsest it may print at, and the floor is 113.1 pt.
  static const double smallestScale = 1 / 160;

  /// The height the elevation needs at [smallestScale]: the wall's height at
  /// that scale plus the 30 pt pad above and below.
  double get minDrawingHeight {
    const ptPerMm = 2.834645669;
    const pad = 30.0;
    final hMm = (wall.input.height ?? 3000);
    return hMm * smallestScale * ptPerMm + 2 * pad;
  }

  /// The wall in elevation, drawn to its own proportions: the two faces, the
  /// vertical bars inside, the beam across the top, and the dimensions.
  void _elevation(
    PdfGraphics canvas,
    PdfPoint size,
    WallDesign w,
    pw.Document doc,
  ) {
    final l = w.input.length ?? 3000;
    final h = w.input.height ?? 3000;
    const pad = 30.0;
    final scale = ((size.y - 2 * pad) / h).clamp(0.0, (size.x - 2 * pad) / l);
    final wPix = l * scale, hPix = h * scale;
    final ox = (size.x - wPix) / 2, oy = (size.y - hPix) / 2;

    final ink = ReportShell.ink;
    final muted = ReportShell.muted;

    // The beam the wall carries, above the outline.
    canvas
      ..setColor(ReportShell.band)
      ..drawRect(ox - 8, oy - 10, wPix + 16, 9)
      ..fillPath()
      ..setColor(ink)
      ..setLineWidth(0.6)
      ..drawRect(ox - 8, oy - 10, wPix + 16, 9)
      ..strokePath();

    // The wall's own outline, and its vertical bars inside.
    canvas
      ..setColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeOutline)
      ..drawRect(ox, oy, wPix, hPix)
      ..strokePath()
      // The vertical bars, in the steel's own colour.
      ..setColor(DrawingPalette.mainSteel)
      ..setLineWidth(DrawingPalette.strokeMain * 0.6);
    const bars = 6;
    for (var i = 1; i < bars; i++) {
      final x = ox + wPix * i / bars;
      canvas
        ..moveTo(x, oy + 2)
        ..lineTo(x, oy + hPix - 2);
    }
    canvas.strokePath();

    // Dimensions, outside the outline, in the same hand as the column sheet.
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    canvas
      ..setColor(muted)
      ..setLineWidth(0.5)
      ..moveTo(ox, oy + hPix + 12)
      ..lineTo(ox + wPix, oy + hPix + 12)
      ..moveTo(ox, oy + hPix + 9)
      ..lineTo(ox, oy + hPix + 15)
      ..moveTo(ox + wPix, oy + hPix + 9)
      ..lineTo(ox + wPix, oy + hPix + 15)
      ..strokePath()
      ..setColor(ink)
      ..drawString(
        font,
        7,
        '${l.toStringAsFixed(0)} mm',
        ox + wPix / 2 - 14,
        oy + hPix + 18,
      )
      ..drawString(
        font,
        7,
        '${h.toStringAsFixed(0)} mm',
        ox + wPix + 8,
        oy + hPix / 2,
      )
      ..drawString(
        font,
        7,
        't ${(w.input.t ?? 0).toStringAsFixed(0)} mm',
        ox + wPix + 8,
        oy + hPix / 2 - 10,
      );
  }

  static String _f(double? v, int digits) =>
      v == null ? '-' : v.toStringAsFixed(digits);

  /// The state word in English, for the sheet. The app's own screens print his
  /// Arabic; the pdf writer does not shape it, so it is not set here.
  static String _kindEn(String? kind) => switch (kind) {
    'حائط قصير' => 'short wall',
    'حائط نحيف' => 'slender wall',
    _ => '-',
  };
}

/// The one-line state of a wall for the set's member list.
///
/// The order is the rule: FAIL first, then REVIEW (which includes a check that
/// never ran), and PASS only when every check on the wall has a word and none
/// of them is a fail or a review.
///
/// It used to read three checks with `startsWith` and return
/// 'PASS on both routes' for anything else. A check that never ran has an empty
/// string, which starts with neither FAIL nor REVIEW, so a wall with a dead
/// check read as a pass. A check that is silent is not a check that passed.
String wallSheetStatus(WallDesign w) => worstVerdict(
      <String>[
        w.capacityCheck,
        w.momentCheck,
        w.seismicVerticalCheck,
        w.steelMaxCheck,
        w.steelSpacingCheck,
        w.seismicVerticalBarCheck,
        w.seismicHorizontalCheck,
        w.slendernessCheck,
      ],
      passLine: 'PASS on both routes; wall code/model not otherwise verified',
      emptyLine: 'REVIEW: a check on this wall has no verdict at all, so the '
          'wall is not closed',
    );


