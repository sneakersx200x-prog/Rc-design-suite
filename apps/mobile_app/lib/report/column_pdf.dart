import 'dart:math' as math;
import '../l10n.dart';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../column_engine.dart';
import '../frame3_for_model.dart';
import '../stiffness_note_text.dart';
import 'report_fonts.dart';
import 'drawing_palette.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import '../slab_two_way.dart';
import '../app_identity.dart';

/// One column group as a sheet: the numbers it was designed from, the section
/// that came out, the capacities, and the drawing of the section.
///
/// The tags say where each number comes from. HIS SHEET means the engine
/// reproduces the workbook's own cached cell for that quantity, pinned by
/// test/column_engine_test.dart row by row. ARITHMETIC ONLY means the
/// arithmetic was checked and the clause behind it was not. REVIEW means
/// something about the row could not be established.
class ColumnPdfReport {
  ColumnPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.config,
    required this.group,
    this.isDemo = true,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final ColumnsConfig config;
  final ColumnGroupResult group;
  final bool isDemo;

  /// The strings that state a cover, a bar or the section, in one place.
  Map<String, String> printed() => {
    'strip.section':
        '${group.bMm.toStringAsFixed(0)} × ${group.hMm.toStringAsFixed(0)} mm',
    'strip.cover': '${config.coverMm.toStringAsFixed(0)} mm',
    'strip.bars': group.barLayout,
    'drawing.section':
        '${group.bMm.toStringAsFixed(0)} × ${group.hMm.toStringAsFixed(0)} mm',
  };

  /// Every ratio this sheet prints, named, so a sweep can count them.
  List<String> get ratioCells => const [
    'axial utilisation  Pd / P cap',
    'steel ratio  As / (b h)',
    'bending utilisation  the higher of Meq x / M cap x and Meq y / M cap y',
  ];

  /// Everything on this page that could contradict something else on it.
  List<String> disagreements() {
    final g = group;
    final p = printed();
    final out = <String>[];
    if (p['strip.section'] != p['drawing.section']) {
      out.add(
        'section: the strip says ${p['strip.section']}, the drawing ${p['drawing.section']}',
      );
    }
    final axial = g.pdKN / (g.pCapKN == 0 ? 0.001 : g.pCapKN);
    if ((axial - g.axialUtil).abs() > 0.002) {
      out.add(
        'axial utilisation: Pd ${g.pdKN.toStringAsFixed(1)} over P cap '
        '${g.pCapKN.toStringAsFixed(1)} gives ${axial.toStringAsFixed(3)}, '
        'the design says ${g.axialUtil.toStringAsFixed(3)}',
      );
    }

    final pct = g.asProvidedMm2 / (g.bMm * g.hMm) * 100;
    if ((pct - g.steelPct).abs() > 0.02) {
      out.add(
        'steel ratio: As over b h gives ${pct.toStringAsFixed(2)} %, '
        'the design says ${g.steelPct.toStringAsFixed(2)} %',
      );
    }
    final rx = g.mEqXKNm / (g.mCapXKNm == 0 ? 0.001 : g.mCapXKNm);
    final ry = g.mEqYKNm / (g.mCapYKNm == 0 ? 0.001 : g.mCapYKNm);
    final worst = rx > ry ? rx : ry;
    if ((worst - g.bendingUtil).abs() > 0.002) {
      out.add(
        'bending utilisation: the two ratios give ${worst.toStringAsFixed(3)}, '
        'the design says ${g.bendingUtil.toStringAsFixed(3)}',
      );
    }
    return out;
  }

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final g = group;
    final doc = pw.Document(
      title: '${docTr(lang, 'Column')} ${g.code} — $projectName',
      author: 'Abdelrahman Mamdouh Khalaf',
      subject: '$kAppName design report',
      creator: kAppName,
    );

    doc.addPage(page(f, doc));
    return doc.save();
  }

  /// This sheet as a page of its own, so a set can carry it beside the others.
  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final g = group;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Column ${g.code}',
      subtitle: 'ECP 203-2025 · tied column · group ${g.group}',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Column ${g.code}',
      meta: [
        ('Section', printed()['strip.section']!),
        ('Type', _typeEn(g.type)),
        ('Group', '${g.group}'),
        ('f_cu', '${config.fcu!.toStringAsFixed(0)} N/mm²'),
        ('f_y', '${config.fy!.toStringAsFixed(0)} N/mm²'),
        ('Cover', printed()['strip.cover']!),
        ('Bars', printed()['strip.bars']!),
        ('Stirrups', 'Φ${g.stirrupDiaMm.toStringAsFixed(0)}'),
      ],
      flow: [
        ReportShell.section(f, lang, 'LOADS AND MOMENTS', [
          ReportShell.row(
            f,
            lang,
            'Axial  Pu',
            g.puKN.toStringAsFixed(1),
            unitOf('kN'),
            'the beam line\'s reaction at this column',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Design moment  Md x / y',
            '${g.mdXKNm.toStringAsFixed(2)} / ${g.mdYKNm.toStringAsFixed(2)}',
            unitOf('kN·m'),
            'checked against these; each already carries his ${g.type.name} factor '
                '${config.momentFactor(g.type).toStringAsFixed(2)}',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Slenderness  λ',
            g.lambda.toStringAsFixed(2),
            '',
            'his own slenderness expression',
            'HIS SHEET',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'SECTION AND STEEL', [
          ReportShell.row(
            f,
            lang,
            'Section  b × h',
            '${g.bMm.toStringAsFixed(0)} × ${g.hMm.toStringAsFixed(0)}',
            'mm',
            g.sizeFromRowAbove
                ? 'raised to the group above'
                : g.sizeCarriedByStep
                ? 'settled one grid step up, where its own demand asked for it'
                : 'the engine sized it from the load',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Steel required  As, axial route',
            g.axialAsMm2.toStringAsFixed(0),
            unitOf('mm²'),
            'from the axial demand',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Steel minimum  As,min',
            g.asMinMm2.toStringAsFixed(0),
            unitOf('mm²'),
            'his own minimum rule',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Steel provided  As',
            g.asProvidedMm2.toStringAsFixed(0),
            unitOf('mm²'),
            '${g.barLayout}, ratio ${g.steelPct.toStringAsFixed(2)} %; '
                '${g.barsPerFaceB} bars on b, ${g.barsPerFaceH} on h',
            'HIS SHEET',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'CAPACITIES AND UTILISATIONS', [
          ReportShell.row(
            f,
            lang,
            'Axial capacity  P cap',
            g.pCapKN.toStringAsFixed(1),
            unitOf('kN'),
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Design axial  Pd',
            g.pdKN.toStringAsFixed(1),
            unitOf('kN'),
            'Pu raised for slenderness and the joint moments',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Axial utilisation  Pd / P cap',
            g.axialUtil.toStringAsFixed(3),
            '',
            'Pd ${g.pdKN.toStringAsFixed(1)} / ${g.pCapKN.toStringAsFixed(1)}',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Equivalent moment  Meq x / y',
            '${g.mEqXKNm.toStringAsFixed(2)} / ${g.mEqYKNm.toStringAsFixed(2)}',
            unitOf('kN·m'),
            'the joint moments after the biaxial beta',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Moment capacity  Mx / My',
            '${g.mCapXKNm.toStringAsFixed(2)} / ${g.mCapYKNm.toStringAsFixed(2)}',
            unitOf('kN·m'),
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Bending utilisation',
            g.bendingUtil.toStringAsFixed(3),
            '',
            _bendingNote(g),
            'HIS SHEET',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'STIRRUPS AND QUANTITIES', [
          ReportShell.row(
            f,
            lang,
            'Stirrup spacing, middle',
            g.stirrupMidMm.toStringAsFixed(0),
            'mm',
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Stirrup spacing, ends',
            g.stirrupEndMm.toStringAsFixed(0),
            'mm',
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Confinement length',
            g.confineLengthMm.toStringAsFixed(0),
            'mm',
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Stirrup count',
            '${g.stirrupCount}',
            '',
            '',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Steel, main / stirrups',
            '${g.mainSteelKg.toStringAsFixed(1)} / ${g.stirrupSteelKg.toStringAsFixed(1)}',
            'kg',
            'main steel and stirrups for this group',
            'HIS SHEET',
          ),
          ReportShell.row(
            f,
            lang,
            'Concrete',
            g.concreteM3.toStringAsFixed(3),
            'm³',
            '',
            'HIS SHEET',
          ),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      // The floor under the drawing is this section's own geometry at the
      // smallest scale the sheet may print at, not a round number: a 450 mm
      // column at 1:25 is 51 pt on paper, and the drawing pads 16 pt above and
      // below. A sheet whose tables leave less than that is a sheet whose
      // drawing would be a thumbnail, and it says so by name.
      minDrawingHeight: minDrawingHeight,
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(
          ReportShell.pageWidth - 2 * ReportShell.sideMargin,
          height,
        ),
        painter: (canvas, size) => _section(canvas, size, doc),
      ),
      note:
          'To scale: the bars as placed, the link hooked at 135 degrees, the '
          'corner bars ringed. HIS SHEET = his own cell, reproduced · '
          'ARITHMETIC ONLY = arithmetic checked, clause not · REVIEW = a value '
          'not established, nothing assumed. '
          'The bars are drawn where the layout puts them, not to their own scale. '
          // What stiffness the joint moments on this sheet were solved on. The
          // clause's numbers are the default and the project may declare its
          // own, so the sentence is built from this project's config.
          '${stiffnessLineFor(config.columnStiffnessFactor, config.beamStiffnessFactor, clauseColumn: kColumnStiffnessFactor, clauseBeam: kBeamStiffnessFactor, arabic: lang == 'ar')}',
    );
  }

  /// The ratio the utilisation is, spelled out from the two numbers printed
  /// beside it, so a man with a calculator can reach the same figure.
  static String _bendingNote(ColumnGroupResult g) {
    final rx = g.mEqXKNm / (g.mCapXKNm == 0 ? 0.001 : g.mCapXKNm);
    final ry = g.mEqYKNm / (g.mCapYKNm == 0 ? 0.001 : g.mCapYKNm);
    final x =
        'Meq x ${g.mEqXKNm.toStringAsFixed(2)} / ${g.mCapXKNm.toStringAsFixed(2)}';
    final y =
        'Meq y ${g.mEqYKNm.toStringAsFixed(2)} / ${g.mCapYKNm.toStringAsFixed(2)}';
    return rx >= ry
        ? '$x = ${rx.toStringAsFixed(3)}, the higher of the two'
        : '$y = ${ry.toStringAsFixed(3)}, the higher of the two';
  }

  /// The English half of the type label. The sheet is English, so the Arabic
  /// half is not printed here; the app's own screens carry both.
  static String _typeEn(ColumnType t) => switch (t) {
    ColumnType.interior => 'interior',
    ColumnType.edge => 'edge',
    ColumnType.corner => 'corner',
    ColumnType.none => '-',
  };

  pw.Widget _verdict(ReportFonts f) {
    final g = group;
    final String word;
    // A key and the values that go in it, never a finished sentence: the sheet
    // fills it in its own language, and a translated finished sentence breaks
    // the moment the engine changes a word.
    final ReviewLine text;
    if (!g.publishedCarriesDemand) {
      word = 'REVIEW';
      text = ReviewLine(
        'The published size does not carry its own demand: at {0} x {1} mm the '
        'demand asks for {2} x {3} mm, and the capacity at the published size '
        'is {4} kN against a demand of {5} kN at that same size. The numbers '
        'below belong to the size shown, and the size itself is a decision, '
        'not a result.',
        [
          '${g.bMm.round()}',
          '${g.hMm.round()}',
          '${g.requiredBAtSizeMm.round()}',
          '${g.requiredHAtSizeMm.round()}',
          g.pCapKN.toStringAsFixed(1),
          g.pdKN.toStringAsFixed(1),
        ],
      );
    } else if (g.sizeFromRowAbove) {
      word = 'REVIEW';
      text = const ReviewLine(
        'The section was raised to the size of the group above: this group '
        'sized smaller on its own load and was lifted to match. The numbers '
        'below belong to the size shown.',
        [],
      );
    } else {
      word = 'ARITHMETIC ONLY';
      text = const ReviewLine(
        'Every quantity tagged HIS SHEET reproduces the workbook\'s own cached '
        'cell for this row, pinned row by row by the column engine test. The '
        'quantities tagged ARITHMETIC ONLY are the engine\'s own route and were '
        'checked as arithmetic; the clause behind them was not checked. Nothing '
        'on this sheet is claimed as verified against a code clause.',
        [],
      );
    }
    // Six points, not eight. The block is the tallest thing on the sheet that
    // is not a number, and the 500 mm column needs 88.7 pt for its section at
    // 1:25 where the page had 87: four points from here put it back inside its
    // floor without touching the drawing's scale. A 550 mm section would still
    // be 5.4 pt short, and that one wants the table split, not a smaller
    // drawing.
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: ReportShell.ink, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                ReportShell.say(lang, 'VERDICT'),
                style: f.t(
                  7,
                  weight: pw.FontWeight.bold,
                  color: ReportShell.muted,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(ReportShell.say(lang, word), style: f.t(10.5)),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            ReportShell.sayf(lang, text.key, text.values),
            style: f.t(7.6),
          ),
        ],
      ),
    );
  }

  /// The smallest scale this sheet may print the section at. 1:25 is a shop
  /// scale for a column section: the bar, the link and the cover are still
  /// readable on paper at it.
  static const double smallestScale = 1 / 25;

  /// The height the drawing needs to print at [smallestScale]: the section's
  /// larger dimension at that scale, plus the pad the drawing keeps above and
  /// below it. The scale label sits inside that pad, so it takes no more.
  ///
  /// A 450 mm column at 1:25 is 51.0 pt, so its floor is 83.0 pt; a 500 mm one
  /// is 88.7 pt. The sheet with 87 pt for a 450 column therefore prints it at
  /// 1:23 and is inside its floor, where the shell's round 90 refused it.
  double get minDrawingHeight {
    const pad = 16.0;
    const ptPerMm = 2.834645669;
    final longest = group.bMm > group.hMm ? group.bMm : group.hMm;
    return longest * smallestScale * ptPerMm + 2 * pad;
  }

  /// The section to scale: concrete outline, stirrup, main bars, dimensions.
  void _section(PdfGraphics canvas, PdfPoint size, pw.Document doc) {
    final g = group;
    final b = g.bMm, h = g.hMm;
    const pad = 16.0;
    final scale = ((size.y - 2 * pad) / h).clamp(0.0, (size.x - 2 * pad) / b);
    final w = b * scale, d = h * scale;
    final ox = (size.x - w) / 2, oy = (size.y - d) / 2;

    final ink = ReportShell.ink;

    canvas
      ..setColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeOutline)
      ..drawRect(ox, oy, w, d)
      ..strokePath();

    // The stirrup, one cover inside the face.
    final cover = config.coverMm * scale;
    final sInset = cover + g.stirrupDiaMm * scale / 2;
    canvas
      ..setColor(DrawingPalette.links)
      ..setLineWidth(DrawingPalette.strokeLinks)
      ..drawRect(ox + sInset, oy + sInset, w - 2 * sInset, d - 2 * sInset)
      ..strokePath();

    // The stirrup's hook, at 135 degrees: a closed rectangle reads as an open
    // link, and the hook is the detail a bar bender works to.
    final hookLen = math.max(6.0, 9 * g.stirrupDiaMm * scale);
    final hx = ox + w - sInset;
    final hy = oy + d - sInset;
    canvas
      ..setColor(DrawingPalette.links)
      ..setLineWidth(DrawingPalette.strokeLinks)
      ..moveTo(hx, hy)
      ..lineTo(hx - hookLen, hy)
      ..moveTo(hx - hookLen, hy)
      ..lineTo(hx - hookLen + hookLen * 0.7071, hy - hookLen * 0.7071)
      ..strokePath();

    // Main bars: the ones along each face, inset a cover plus half a bar.
    final barInset = cover + g.stirrupDiaMm * scale + g.barDiaMm * scale / 2;
    final r = (g.barDiaMm * scale / 2).clamp(1.4, 3.4);
    // Bars are placed so that the number drawn is the number stated. The
    // engine's per-face counts do not always multiply out to the bar count on
    // an oscillated row, and a drawing that shows six bars beside "8Φ16" is a
    // contradiction on the sheet.
    final n = g.barCount;
    final kB = ((n + 4) / 4).ceil();
    final kH = (n + 4) ~/ 2 - kB;
    final xs = _spread(ox + barInset, ox + w - barInset, kB);
    final ys = _spread(oy + barInset, oy + d - barInset, kH < 2 ? 2 : kH);
    canvas.setColor(DrawingPalette.mainSteel);
    for (final x in xs) {
      for (final y in [oy + barInset, oy + d - barInset]) {
        canvas.drawEllipse(x, y, r, r);
      }
    }
    for (final y in ys) {
      for (final x in [ox + barInset, ox + w - barInset]) {
        canvas.drawEllipse(x, y, r, r);
      }
    }
    canvas.fillPath();
    // The four corner bars carry a second ring: the same bar in the corner and
    // in the face are the same bar to the schedule and not the same bar to the
    // man fixing them.
    canvas
      ..setColor(DrawingPalette.mainSteel)
      ..setLineWidth(0.7);
    for (final x in [ox + barInset, ox + w - barInset]) {
      for (final y in [oy + barInset, oy + d - barInset]) {
        canvas.drawEllipse(x, y, r * 2.2, r * 2.2);
      }
    }
    canvas.strokePath();

    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    // The ratio the section is printed at. "To scale" in a caption is not a
    // scale: a reader who wants to measure the drawing needs to know what one
    // millimetre of paper is.
    canvas
      ..setColor(ReportShell.muted)
      ..drawString(
        font,
        6.6,
        '1:${(1 / (scale * 0.3528)).round()}',
        ox + 2,
        oy - 10,
      );
    canvas
      ..setColor(ink)
      ..setLineWidth(0.5)
      // The two dimensions, outside the outline.
      ..moveTo(ox, oy + d + 16)
      ..lineTo(ox + w, oy + d + 16)
      ..moveTo(ox, oy + d + 13)
      ..lineTo(ox, oy + d + 19)
      ..moveTo(ox + w, oy + d + 13)
      ..lineTo(ox + w, oy + d + 19)
      ..moveTo(ox - 16, oy)
      ..lineTo(ox - 16, oy + d)
      ..moveTo(ox - 19, oy)
      ..lineTo(ox - 13, oy)
      ..moveTo(ox - 19, oy + d)
      ..lineTo(ox - 13, oy + d)
      ..strokePath()
      ..drawString(
        font,
        7,
        '${b.toStringAsFixed(0)} mm',
        ox + w / 2 - 13,
        oy + d + 24,
      )
      ..drawString(
        font,
        7,
        '${h.toStringAsFixed(0)} mm',
        ox - 33,
        oy + d / 2 - 2,
      )
      ..drawString(font, 8, g.barLayout, ox + w + 10, oy + d / 2)
      ..drawString(
        font,
        7,
        'Φ${g.stirrupDiaMm.toStringAsFixed(0)} @ '
        '${g.stirrupEndMm.toStringAsFixed(0)} ends, ${g.stirrupMidMm.toStringAsFixed(0)} middle',
        ox + w + 10,
        oy + d / 2 - 11,
      );
  }

  /// Evenly spaced bar centres between two edges, ends included.
  static List<double> _spread(double a, double b, int n) {
    if (n <= 1) return [(a + b) / 2];
    return [for (var i = 0; i < n; i++) a + (b - a) * i / (n - 1)];
  }
}
