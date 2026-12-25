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

class WallPdfReport {
  const WallPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.wall,
    required this.isDemo,
    this.config,
    this.twinSheet,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final WallDesign wall;
  final bool isDemo;

  /// The project's grades and its cover. The cover is the one number the
  /// elevation needs that the design does not carry: d-prime is cover plus the
  /// link plus half a bar, and a drawing that has to back d-prime out of itself
  /// prints a number nobody entered. Null when the project has no config, and
  /// the drawing then calls the cover '-' rather than assume one.
  final WallConfig? config;

  /// The sheet number of this wall's other page. A wall is two sheets - its
  /// numbers and its elevation - and each of them says where its twin is, or a
  /// man holding one of them is looking for a page he cannot name.
  final int? twinSheet;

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
      member: 'Wall ${i.id} \u00b7 1 of 2 \u00b7 checks and bars',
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
          ..._checkRow(f, 'Check', w.capacityCheck),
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
          ..._checkRow(
            f,
            'Check',
            w.momentCheck.isEmpty ? 'clears' : w.momentCheck,
          ),
        ]),
        pw.SizedBox(height: 6),
        // The steel and the seismic minimums of 6-8-3-3, on this sheet: a sheet
        // that sends a man to another page to find out why a wall failed has
        // lost him. Every check is printed with its own numbers, and the verdict
        // below reads all of them.
        ReportShell.section(f, lang, 'STEEL AND SEISMIC, 6-8-3-3', [
          ReportShell.row(
            f,
            lang,
            'Steel per face',
            _state(w.steelSpacingCheck),
            '',
            '',
            'ARITHMETIC ONLY',
          ),
          ..._steelRows(f),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      // The elevation is the wall's second sheet, so this page prints no
      // drawing and the checks take the room it would have had.
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The wall in elevation, to its own proportions, with the vertical bars as placed and the '
          'beam it carries across the top. Not computed here, as his own sheet says: the biaxial moment '
          '(6-42, 6-43) because a wall bends in its own plane, the β factor, and the distribution of '
          'the steel along the length. In-plane shear is not computed either: section 6-5 has one shear '
          'clause, 6-5-3-6 (p 6-64), and it is for walls treated as plain concrete, waived when the '
          'horizontal shear is under 0.25 of the axial or the working shear stress is under 0.40 N/mm². '
          'Nothing on this sheet is a shear pass for a reinforced wall. The bar on the drawing is '
          'the arrangement the engine picks for the area each face needs: the smallest diameter '
          'whose spacing holds the 3t/300 cap of 6-5 and still clears the bar itself. Anchorage is '
          'not checked here, so no Ld is printed. '
          'The elevation is on sheet ${twinSheet ?? '-'}.',
    );
  }

  /// The wall's second sheet: the elevation alone, at the largest scale the
  /// card allows, with the bars, the cover, the dimensions and the callouts on
  /// it, and one line naming the sheet its numbers are on.
  pw.Page elevationPage(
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
      member: 'Wall ${i.id} \u00b7 2 of 2 \u00b7 elevation',
      subtitle: 'ECP 203-2025 \u00b7 shear wall \u00b7 the elevation and the bars on it',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Wall ${i.id} elevation',
      meta: [
        ('t', i.t == null ? '-' : '${i.t!.toStringAsFixed(0)} mm'),
        ('L', i.length == null ? '-' : '${i.length!.toStringAsFixed(0)} mm'),
        ('H', i.height == null ? '-' : '${i.height!.toStringAsFixed(0)} mm'),
        ('Lf', i.lf == null ? '-' : '${i.lf!.toStringAsFixed(0)} mm'),
        (
          'cover',
          config == null ? '-' : '${config!.cover.toStringAsFixed(0)} mm',
        ),
      ],
      flow: [
        ReportShell.section(f, lang, 'THE BARS ON THIS ELEVATION', [
          ReportShell.row(
            f,
            lang,
            'Vertical, each face',
            _state(w.steelSpacingCheck),
            '',
            '',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Horizontal',
            _state(w.seismicHorizontalBarCheck),
            '',
            '',
            'ARITHMETIC ONLY',
          ),
        ]),
      ],
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(
          ReportShell.pageWidth - 2 * ReportShell.sideMargin,
          height,
        ),
        painter: (canvas, size) => _elevation(canvas, size, w, doc),
      ),
      note:
          'The wall in elevation, to its own proportions, with the vertical bars at the arrangement '
          'the engine picks for the area each face needs, the beam it carries across the top, and the '
          'cover off the concrete face. Nothing on this sheet is a design: the numbers it is drawn '
          'from, and the verdict they carry, are on sheet ${twinSheet ?? '-'}.',
    );
  }

  /// The checks of 6-8-3-3 and the steel maximum, one row each, with the
  /// engine's own numbers in the row: a check that says FAIL has to show what
  /// it failed on.
  /// A check row: the state word in the row, and the engine's sentence as a
  /// block under it when the sentence carries numbers the row cannot hold. The
  /// value column is 62 pt, so a sentence printed in it wraps to three lines of
  /// two words and reads as neither a state nor a reason.
  List<pw.Widget> _checkRow(ReportFonts f, String label, String sentence) {
    // 'clears' is the engine's word for a check it made and passed, so it is a
    // state, not a sentence to be reduced: reading it through _state turned it
    // into REVIEW and a passing route printed as an open question.
    final state = sentence == 'clears'
        ? 'clears'
        : (sentence.startsWith('FAIL')
              ? 'FAIL'
              : (sentence.startsWith('OK') ? 'OK' : _state(sentence)));
    final short = sentence == state || sentence == 'clears' || sentence.isEmpty;
    return [
      ReportShell.row(
        f,
        lang,
        label,
        state,
        '',
        '',
        'ARITHMETIC ONLY',
        valueWidth: 92,
      ),
      if (!short)
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 4, top: 1, bottom: 3),
          child: pw.Text(
            '$label: $sentence',
            style: f.t(7, color: ReportShell.ink),
          ),
        ),
    ];
  }

  List<pw.Widget> _steelRows(ReportFonts f) {
    final w = wall;
    final checks = <(String, String)>[
      ('Steel at its maximum, 4 % of Ac', w.steelMaxCheck),
      ('Vertical, 6-8-3-3-1', w.seismicVerticalCheck),
      ('Vertical bar and spacing, 6-8-3-3-1', w.seismicVerticalBarCheck),
      ('Horizontal, 6-8-3-3-2', w.seismicHorizontalCheck),
      ('Horizontal bar and spacing, 6-8-3-3-2', w.seismicHorizontalBarCheck),
      ('Ties, 6-8-3-3-3', w.seismicTieCheck),
      ('Total vertical, 6-5-2-2-1', w.seismicTotalVerticalCheck),
      ('Concentrated bars, 6-8-3-3-3', w.seismicConcentratedCheck),
    ];
    // The engine's own sentence is three lines long, and nine of them do not
    // fit on a page beside the two routes. So each check prints its state, and
    // the check that FAILS prints the whole sentence with its numbers: the one
    // case where the numbers are the reason the man is reading the row.
    // A failing check prints its state word in the row and its whole sentence
    // as a block under the table. The sentence carries the numbers the row
    // cannot hold - 2400 against 7373 mm2, and which clause asks which - and in
    // a 62 pt value column it wrapped to nine lines of two words each, which is
    // a number a man cannot read at arm's length on paper.
    return [
      for (final (label, value) in checks) ...[
        ReportShell.row(
          f,
          lang,
          label,
          value.startsWith('FAIL') ? 'FAIL' : _state(value),
          '',
          '',
          'ARITHMETIC ONLY',
          valueWidth: 92,
        ),
        if (value.startsWith('FAIL'))
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 4, top: 1, bottom: 3),
            child: pw.Text(
              '$label: $value',
              style: f.t(7, color: ReportShell.ink),
            ),
          ),
      ],
    ];
  }

  pw.Widget _verdict(ReportFonts f) {
    final w = wall;
    // The seismic minimum is the third way a wall fails: it can clear both
    // routes and still be under 0.25 % of 6-8-3-3-1, which is the wall this
    // clause exists for. A sheet that says PASS over it says the wrong thing.
    // Every check on the sheet, not the two routes and one seismic row: a PASS
    // printed over a failing tie is the same lie as a FAIL that points at a
    // number nobody printed.
    final all = [
      w.capacityCheck,
      w.momentCheck,
      w.steelMaxCheck,
      w.seismicVerticalCheck,
      w.seismicVerticalBarCheck,
      w.seismicHorizontalCheck,
      w.seismicHorizontalBarCheck,
      w.seismicTieCheck,
      w.seismicTotalVerticalCheck,
      w.seismicConcentratedCheck,
    ];
    final failed = all.any((c) => c.startsWith('FAIL'));
    final review = !failed && all.any((c) => c.startsWith('REVIEW'));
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

  /// The wall in elevation, drawn to its own proportions: the two faces, the
  /// vertical bars at the arrangement the engine chose, the horizontal steel
  /// when the wall has one, the beam across the top, and the callouts and
  /// dimensions a man fixing the steel reads.
  void _elevation(
    PdfGraphics canvas,
    PdfPoint size,
    WallDesign w,
    pw.Document doc,
  ) {
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    final ink = ReportShell.ink;
    final muted = ReportShell.muted;
    final l = w.input.length, h = w.input.height;

    // No elevation without the two numbers it is drawn from. The rest of the
    // sheet already refuses to print a number nobody entered; a wall drawn on a
    // length of 3000 that was never typed is the same lie in a picture.
    if (l == null || h == null || l <= 0 || h <= 0) {
      canvas
        ..setColor(muted)
        ..drawString(
          font,
          7.5,
          'no elevation: L and H are not entered',
          2,
          size.y - 10,
        );
      return;
    }

    // The pads are what the dimensions and the callouts need and nothing else:
    // the wall takes every point left over, so the elevation is drawn at the
    // largest scale the card allows instead of a fraction of it.
    const padL = 46.0; // the vertical dimension, outside the left face
    const padR = 106.0; // the callouts, outside the right face
    const padT = 26.0; // the beam above the wall and its word
    const padB = 30.0; // the length dimension, under the wall
    final boxW = size.x - padL - padR, boxH = size.y - padT - padB;
    if (boxW <= 0 || boxH <= 0) {
      canvas
        ..setColor(muted)
        ..drawString(font, 7, 'no room for the elevation', 2, size.y - 10);
      return;
    }
    final scale = (boxH / h).clamp(0.0, boxW / l);
    final wPix = l * scale, hPix = h * scale;
    final ox = padL + (boxW - wPix) / 2, oy = padT + (boxH - hPix) / 2;

    final coverMm = config?.cover;
    final coverPt = coverMm == null ? 0.0 : coverMm * scale;

    // The beam the wall carries, above the outline. This coordinate space has
    // y up, so above is a larger y, and the band sat under the wall for as long
    // as it was drawn at oy - 10.
    canvas
      ..setColor(ReportShell.band)
      ..drawRect(ox - 8, oy + hPix + 6, wPix + 16, 9)
      ..fillPath()
      ..setColor(ink)
      ..setLineWidth(0.6)
      ..drawRect(ox - 8, oy + hPix + 6, wPix + 16, 9)
      ..strokePath()
      ..setColor(muted)
      ..drawString(font, 6, 'beam above', ox, oy + hPix + 16);

    // The wall's own outline.
    canvas
      ..setColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeOutline)
      ..drawRect(ox, oy, wPix, hPix)
      ..strokePath();

    // The vertical bars at the arrangement the engine chose, the first one a
    // cover off the end face and the last one a cover off the other: the count
    // drawn is the count the callout names, which is the rule the column sheet
    // keeps too. No arrangement means no bars and a callout that says so.
    final dBar = w.barDiaMm, sBar = w.barSpacingMm;
    if (dBar != null && sBar != null && sBar > 0) {
      // The count the callout names, placed so the first bar sits a cover off
      // one face and the last a cover off the other. Drawing only at the
      // engine's spacing left the last bar a whole spacing short of the far
      // face - on a 2000 wall at 125 the gap was 100 mm of steel the elevation
      // said was not there - so the closing bar is placed on the cover and the
      // bars between it keep the engine's spacing.
      final xs = wallBarPositions(
        lengthMm: l,
        coverMm: coverPt / scale,
        spacingMm: sBar,
      );
      // A hairline for a bar: at 1:73 a 130 mm spacing is 1.7 mm of paper, and
      // the main-steel width would close the gaps into a red slab over the wall.
      canvas
        ..setColor(DrawingPalette.mainSteel)
        ..setLineWidth(0.4);
      for (final xMm in xs) {
        final x = ox + xMm * scale;
        canvas
          ..moveTo(x, oy + 1)
          ..lineTo(x, oy + hPix - 1);
      }
      canvas.strokePath();
    }

    // The horizontal steel, when the wall has a bar entered for it.
    final hBar = w.input.hBarDiaMm, hSpace = w.input.hBarSpacingMm;
    if (hBar != null && hSpace != null && hSpace > 0) {
      canvas
        ..setColor(DrawingPalette.mesh)
        ..setLineWidth(DrawingPalette.strokeMesh);
      for (var i = 0; i <= 400; i++) {
        final y = oy + coverPt + i * hSpace * scale;
        if (y > oy + hPix - coverPt + 0.5) break;
        canvas
          ..moveTo(ox + 1, y)
          ..lineTo(ox + wPix - 1, y);
      }
      canvas.strokePath();
    }

    // Dimensions, outside the outline, in the same hand as the column sheet:
    // the length under the wall, the height beside its left face.
    canvas
      ..setColor(muted)
      ..setLineWidth(DrawingPalette.strokeDim)
      ..moveTo(ox, oy - 10)
      ..lineTo(ox + wPix, oy - 10)
      ..moveTo(ox, oy - 7)
      ..lineTo(ox, oy - 13)
      ..moveTo(ox + wPix, oy - 7)
      ..lineTo(ox + wPix, oy - 13)
      ..moveTo(ox - 12, oy)
      ..lineTo(ox - 12, oy + hPix)
      ..moveTo(ox - 15, oy)
      ..lineTo(ox - 9, oy)
      ..moveTo(ox - 15, oy + hPix)
      ..lineTo(ox - 9, oy + hPix)
      ..strokePath()
      ..setColor(ink)
      ..drawString(
        font,
        7,
        '${l.toStringAsFixed(0)} mm',
        ox + wPix / 2 - 14,
        oy - 22,
      )
      ..drawString(
        font,
        7,
        '${h.toStringAsFixed(0)} mm',
        ox - 42,
        oy + hPix / 2 - 2,
      );

    // The callouts, to the right of the outline: the bar, the cover it sits off
    // the face, the thickness, the other direction's steel, and the ratio the
    // view is printed at - a reader who wants to measure the drawing needs to
    // know what a millimetre of paper is.
    final cx = ox + wPix + 12;
    var cy = oy + hPix - 1;
    void callout(String text, double size, PdfColor colour) {
      canvas
        ..setColor(colour)
        ..drawString(font, size, text, cx, cy);
      cy -= size + 3.2;
    }

    callout(
      dBar == null || sBar == null
          ? 'vertical steel -'
          : 'T${_f(dBar, 0)} @ ${_f(sBar, 0)} c/c, each face',
      7,
      ink,
    );
    callout(coverMm == null ? 'cover -' : 'cover ${_f(coverMm, 0)} mm', 7, ink);
    callout(w.input.t == null ? 't -' : 't ${_f(w.input.t, 0)} mm', 7, ink);
    callout(
      hBar == null || hSpace == null
          ? 'horizontal -'
          : 'H${_f(hBar, 0)} @ ${_f(hSpace, 0)} c/c',
      6,
      muted,
    );
    callout('scale 1:${(1 / (scale * 0.3528)).round()}', 6, muted);
  }

  /// The state word of a check: the whole sentence when it FAILS, because then
  /// the numbers are the reason the row is being read, and one word when it does
  /// not, because nine three-line sentences do not fit on the sheet.
  /// Where the vertical bars stand along the wall, in millimetres from the
  /// left face.
  ///
  /// The call on the sheet says "@ 125", so 125 is the largest spacing the
  /// drawing may show, never the average: the count is what fits at that
  /// spacing, and the bars are then spread evenly between the two covers, so
  /// the first bar is a cover off one face, the last a cover off the other, and
  /// every gap is under the spacing the call prints.
  static List<double> wallBarPositions({
    required double lengthMm,
    required double coverMm,
    required double spacingMm,
  }) {
    final clear = lengthMm - 2 * coverMm;
    if (clear <= 0 || spacingMm <= 0) return const [];
    final bars = (clear / spacingMm).ceil() + 1;
    if (bars < 2 || bars > 400) return const [];
    final step = clear / (bars - 1);
    return [for (var i = 0; i < bars; i++) coverMm + i * step];
  }

  static String _state(String v) =>
      v.startsWith('FAIL') ? v : (v.startsWith('OK') ? 'OK' : 'REVIEW');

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
String wallSheetStatus(WallDesign w) {
  if (w.capacityCheck.startsWith('FAIL')) return w.capacityCheck;
  if (w.momentCheck.startsWith('FAIL')) return w.momentCheck;
  // 6-8-3-3-1 fails a wall that both routes above pass, so it is asked before
  // the word PASS is printed anywhere.
  if (w.seismicVerticalCheck.startsWith('FAIL')) return w.seismicVerticalCheck;
  if (w.capacityCheck.startsWith('REVIEW')) return w.capacityCheck;
  if (w.momentCheck.startsWith('REVIEW')) return w.momentCheck;
  if (w.seismicVerticalCheck.startsWith('REVIEW')) {
    return w.seismicVerticalCheck;
  }
  return 'PASS on both routes; wall code/model not otherwise verified';
}
