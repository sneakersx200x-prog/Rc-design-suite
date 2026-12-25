import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../torsion_engine.dart';
import '../torsion_screen.dart';
import '../beam_design.dart';
import 'report_fonts.dart';
import '../bar_schedules.dart';
import '../schedule_engine.dart';
import 'drawing_palette.dart';
import 'report_shell.dart';

/// One beam as a sheet: the loads it carries, the section that came out, the
/// steel, the shear route and the fire line, with a section drawn to scale.
///
/// Every note is either arithmetic a man can repeat from numbers printed on
/// this page, or it is named as a source.
class BeamPdfReport {
  BeamPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.inputs,
    required this.design,
    required this.calls,
    this.member = 'Beam',
    this.isDemo = true,
    this.torsion,
    this.review,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final BeamDesignInputs inputs;
  final BeamDesign design;

  /// The bars, as the bar schedule prints them. The sheet is what the site
  /// reads, so it prints the schedule's call and draws the bars that call
  /// names: a sheet that worked out its own call put 3 phi 16 on a beam the
  /// schedule prices at 7Ø10.
  final DrawnCalls calls;
  final String member;
  final bool isDemo;

  /// The torsion design for this line, when it carries any. The section prints
  /// from the same rows the screen shows, so the sheet and the screen cannot
  /// print different numbers, and the closing line that counts how many of them
  /// are verified comes with it.
  final TorsionDesign? torsion;

  /// The engine's refusal for this row, when it has one. It prints as its own
  /// line above the numbers, not as a footnote under them: a row that is not a
  /// design must be read before the numbers it carries.
  final String? review;

  /// The strings that state a diameter, a cover or a section, in one place, so
  /// the strip, the note and the drawing cannot disagree: they all read this.
  Map<String, String> printed() => {
    'strip.section':
        '${design.widthMm.toStringAsFixed(0)} × ${design.depthMm.toStringAsFixed(0)} mm',
    'strip.cover': '${inputs.coverMm.toStringAsFixed(0)} mm',
    'strip.stirrups':
        '${design.stirrupLegs.toStringAsFixed(0)} legs T${design.stirrupBarMm.toStringAsFixed(0)}',
    'note.depth':
        '${design.depthMm.toStringAsFixed(0)} − ${inputs.coverMm.toStringAsFixed(0)} cover − '
        '${design.stirrupBarMm.toStringAsFixed(0)} stirrup − '
        'half a ${inputs.bottomBarMm.toStringAsFixed(0)} bar',
    'drawing.stirrups':
        'T${design.stirrupBarMm.toStringAsFixed(0)} stirrups at ${design.stirrupSpacingMm.toStringAsFixed(0)} mm',
    'drawing.section':
        '${design.widthMm.toStringAsFixed(0)} × ${design.depthMm.toStringAsFixed(0)} mm',
  };

  /// Every ratio this sheet prints, named, so a sweep can count them.
  List<String> get ratioCells => const [
    'shear stress  V over b d',
    'effective depth  depth less cover, stirrup and half a bar',
  ];

  /// Everything on this page that could contradict something else on it. Empty
  /// means the page agrees with itself.
  List<String> disagreements() {
    final p = printed();
    final out = <String>[];
    final strip = RegExp(r'T(\d+)').firstMatch(p['strip.stirrups']!)?.group(1);
    final note = RegExp(r'− (\d+) stirrup')
        .firstMatch(p['note.depth']!)
        ?.group(1);
    final drawing = RegExp(r'^T(\d+)')
        .firstMatch(p['drawing.stirrups']!)
        ?.group(1);
    if (strip == null || note == null || drawing == null) {
      out.add(
        'a stirrup diameter is missing from the strip, the note or the drawing',
      );
    } else if (strip != note || strip != drawing) {
      out.add(
        'stirrup diameter: strip T$strip, depth note $note, drawing T$drawing',
      );
    }
    final dFromNote =
        design.depthMm -
        inputs.coverMm -
        design.stirrupBarMm -
        inputs.bottomBarMm / 2;
    if ((dFromNote - design.dBottomMm).abs() > 0.51) {
      out.add(
        'effective depth: the note gives ${dFromNote.toStringAsFixed(0)}, '
        'the design says ${design.dBottomMm.toStringAsFixed(0)}',
      );
    }
    final qFrom = design.shearKN * 1000 / (design.widthMm * design.dBottomMm);
    if ((qFrom - design.qMPa).abs() > 0.002) {
      out.add(
        'shear stress: V over b d gives ${qFrom.toStringAsFixed(3)}, '
        'the design says ${design.qMPa.toStringAsFixed(3)}',
      );
    }
    final cover = RegExp(r'^(\d+)').firstMatch(p['strip.cover']!)?.group(1);
    if (cover != inputs.coverMm.toStringAsFixed(0)) {
      out.add(
        'cover: the strip says $cover, the inputs say ${inputs.coverMm.toStringAsFixed(0)}',
      );
    }
    if (p['strip.section'] != p['drawing.section']) {
      out.add(
        'section: the strip says ${p['strip.section']}, the drawing ${p['drawing.section']}',
      );
    }
    return out;
  }

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '$member — $projectName',
      author: 'Abdelrahman Mamdouh Khalaf',
      subject: 'ASTRUCT design report',
      creator: 'ASTRUCT',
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
    final d = design;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: member,
      subtitle: 'ECP 203-2025 · reinforced concrete beam · one line',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: member,
      meta: [
        ('Section', printed()['strip.section']!),
        ('f_cu', '${inputs.fcu.toStringAsFixed(0)} N/mm²'),
        ('f_y', '${inputs.fy.toStringAsFixed(0)} N/mm²'),
        ('Cover', printed()['strip.cover']!),
        // The call as the bar schedule prints it, not the diameter the inputs
        // happen to name. A row the schedule could not count says so here
        // instead of leaving the line looking like a bar call.
        ('Bars', '${calls.bottomLabel} / ${calls.topLabel}'),
        ('Stirrups', printed()['strip.stirrups']!),
      ],
      flow: [
        if (review != null) ...[
          ReportShell.section(f, lang, 'REVIEW', [
            ReportShell.row(
              f,
              lang,
              'This row is not a design',
              '',
              '',
              review!,
              '',
            ),
          ]),
          pw.SizedBox(height: 8),
        ],
        ReportShell.section(f, lang, 'LOADS AND SECTION', [
          ReportShell.row(
            f,
            lang,
            'Design moment  M+',
            d.muKNm.toStringAsFixed(2),
            'kN·m',
            'the beam line\'s own solve',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Hogging moment  M-',
            d.hoggingKNm.toStringAsFixed(2),
            'kN·m',
            'the beam line\'s own solve',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Design shear  V',
            d.shearKN.toStringAsFixed(2),
            'kN',
            'taken at the face of the {0} m column'.replaceAll(
              '{0}',
              d.columnWidthM.toStringAsFixed(2),
            ),
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Depth',
            d.depthMm.toStringAsFixed(0),
            'mm',
            'the shallowest section that works, in 50 mm steps',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Effective depth  d',
            d.dBottomMm.toStringAsFixed(0),
            'mm',
            printed()['note.depth']!,
            '',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'STEEL', [
          ReportShell.row(
            f,
            lang,
            'Sagging  As',
            d.asPosMm2.toStringAsFixed(0),
            'mm²',
            'the flexure route on M+',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Hogging  As',
            d.asNegMm2.toStringAsFixed(0),
            'mm²',
            'the flexure route on M-',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Minimum  As,min',
            d.asMinMm2.toStringAsFixed(0),
            'mm²',
            'his own minimum rule',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Moment capacity  Mu,lim',
            d.muLimKNm.toStringAsFixed(2),
            'kN·m',
            'his own Mu,lim expression',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'SHEAR AND STIRRUPS', [
          ReportShell.row(
            f,
            lang,
            'Shear stress  q',
            d.qMPa.toStringAsFixed(3),
            'N/mm²',
            'V × 1000 over b × d = ${d.shearKN.toStringAsFixed(1)} × 1000 over '
                '${d.widthMm.toStringAsFixed(0)} × ${d.dBottomMm.toStringAsFixed(0)}',
            '',
          ),
          ReportShell.row(
            f,
            lang,
            'Concrete shear  q_cu',
            d.qcuMPa.toStringAsFixed(3),
            'N/mm²',
            '0.16 × √(f_cu / 1.5) = 0.16 × √(${inputs.fcu.toStringAsFixed(0)} / 1.5), '
                '0.12 when q exceeds it',
            '',
          ),
          ReportShell.row(
            f,
            lang,
            'Stirrup spacing',
            d.stirrupSpacingMm.toStringAsFixed(0),
            'mm',
            review != null
                ? 'not a design: this is the minimum-spacing fallback, and the '
                      'review at the top of this sheet says why'
                : 'from the shear the concrete does not carry',
            review != null ? 'NOT A DESIGN' : 'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Maximum spacing',
            d.stirrupMaxSpacingMm.toStringAsFixed(0),
            'mm',
            'his own cap on the spacing',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 8),
        if (torsion != null) ...[
          pw.SizedBox(height: 8),
          ReportShell.section(f, lang, 'TORSION', [
            for (final r in torsionCardRows(torsion!))
              ReportShell.row(
                f,
                lang,
                r.label,
                r.value,
                '',
                r.source.isEmpty ? r.note : r.source,
                r.badge.isEmpty ? 'WORKBOOK' : r.badge,
              ),
          ]),
        ],
        ReportShell.section(f, lang, 'FIRE, AND WHAT GOVERNED THE SECTION', [
          _quote(
            f,
            'HIS SHEET · the sheet\'s own fire line, quoted',
            d.fireLine,
          ),
          _quote(f, 'ARITHMETIC ONLY · what governed the section', d.governing),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(
          ReportShell.pageWidth - 2 * ReportShell.sideMargin,
          height,
        ),
        painter: (canvas, size) => _section(canvas, size, doc),
      ),
      note:
          'The section to scale, the stirrup inside the cover and a bar at each corner of it. '
          'The steel areas are the ones in the table; this drawing is not a bar schedule.',
    );
  }

  /// His line carries an Arabic table name inside an English sentence. The PDF
  /// has no bidi, so the Latin part is set left to right and the Arabic part is
  /// set on its own line, right to left, in the Arabic face. Nothing is dropped
  /// and nothing is reordered by guesswork.
  static List<pw.Widget> _runs(ReportFonts f, String text) {
    final clean = text
        .replaceAll('\u2068', '')
        .replaceAll('\u2069', '')
        .replaceAll('\u200f', '')
        .replaceAll('\u200e', '');
    final m = RegExp(r'[\u0600-\u06FF][\u0600-\u06FF\u0660-\u06690-9\-.,()\s]*')
        .firstMatch(clean);
    if (m == null) return [pw.Text(clean, style: f.t(8))];
    final prefix = clean.substring(0, m.start).trimRight();
    final arabic = m.group(0)!.trim();
    final suffix = clean.substring(m.end).trim();
    return [
      if (prefix.isNotEmpty) pw.Text(prefix, style: f.t(8)),
      pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Text(arabic, style: f.ar(8)),
      ),
      if (suffix.isNotEmpty) pw.Text(suffix, style: f.t(8)),
    ];
  }

  /// A sentence, not a value: full width, with the tag above it.
  pw.Widget _quote(ReportFonts f, String tag, String text) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          ReportShell.say(lang, tag),
          style: f.t(6.2, weight: pw.FontWeight.bold, color: ReportShell.muted),
        ),
        pw.SizedBox(height: 1),
        ..._runs(f, text),
      ],
    ),
  );

  pw.Widget _verdict(ReportFonts f) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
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
              pw.Text(
                ReportShell.say(lang, 'ARITHMETIC ONLY'),
                style: f.t(10.5),
              ),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            ReportShell.say(
              lang,
              'The section, the steel and the stirrups are the beam engine\'s own route, and their '
              'arithmetic was checked. Nothing on this sheet is claimed as verified against a code '
              'clause. The fire line is his sheet\'s own words, printed as they are.',
            ),
            style: f.t(7.6),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            ReportShell.say(
              lang,
              'ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. '
              'HIS SHEET means the line is the workbook\'s own, reproduced. REVIEW would mean a value '
              'could not be established and nothing was assumed to fill it.',
            ),
            style: f.t(6.6, color: ReportShell.muted),
          ),
        ],
      ),
    );
  }

  void _section(PdfGraphics canvas, PdfPoint size, pw.Document doc) {
    final d = design;
    final b = d.widthMm, h = d.depthMm;
    // A section with no size is not a section. Without this the scale is a
    // division by zero, the width becomes 0 x infinity, and the PDF writer
    // asserts on a NaN - so a beam that has no section did not print a refusal,
    // it crashed the sheet.
    if (b <= 0 || h <= 0 || size.x <= 80 || size.y <= 80) return;
    // The pads are what the dimensions and the callouts need, and the section
    // takes the rest: 40 on every side was a section drawn small in a card that
    // had the room for it.
    const padL = 44.0, padR = 104.0, padT = 34.0, padB = 40.0;
    final boxW = size.x - padL - padR, boxH = size.y - padT - padB;
    if (boxW <= 0 || boxH <= 0) return;
    final scale = (boxH / h).clamp(0.0, boxW / b);
    if (!scale.isFinite || scale <= 0) return;
    final w = b * scale, ht = h * scale;
    final ox = padL + (boxW - w) / 2, oy = padB + (boxH - ht) / 2;
    final ink = ReportShell.ink;

    canvas
      ..setColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeOutline)
      ..drawRect(ox, oy, w, ht)
      ..strokePath();

    final cover = inputs.coverMm * scale;
    final sInset = cover + inputs.stirrupMm * scale / 2;
    canvas
      ..setColor(DrawingPalette.links)
      ..setLineWidth(DrawingPalette.strokeLinks)
      ..drawRect(ox + sInset, oy + sInset, w - 2 * sInset, ht - 2 * sInset)
      ..strokePath();

    // The bars the schedule prints, at the count and the diameter it prints
    // them at: a fixer builds what is drawn, and three bars drawn under a call
    // of seven is a cage four bars light. When the count does not fit one line
    // in the web the engine says how many lines it needs, and the drawing puts
    // them in that many: seven T12 drawn in one line of a 250 web is a cage
    // that cannot be built, and the sheet would have shown it as if it could.
    final clearMm = b - 2 * inputs.coverMm - 2 * inputs.stirrupMm;
    double gapFor(double diaMm) => diaMm > 25 ? diaMm : 25.0;
    int perLayer(double diaMm) {
      final g = gapFor(diaMm);
      return ((clearMm + g) / (diaMm + g)).floor();
    }

    void group(int count, double diaMm, double edgeY, double dir) {
      if (count <= 0 || diaMm <= 0) return;
      final r = (diaMm * scale / 2).clamp(1.4, 3.2);
      final per = perLayer(diaMm);
      if (per <= 0) return;
      final layers = (count / per).ceil();
      final pitch = (diaMm + gapFor(diaMm)) * scale;
      canvas.setColor(DrawingPalette.mainSteel);
      var left = count;
      for (var layer = 0; layer < layers && left > 0; layer++) {
        final n = left < per ? left : per;
        left -= n;
        final inset = cover + inputs.stirrupMm * scale + diaMm * scale / 2;
        final cy = edgeY + dir * (inset + layer * pitch);
        final span = w - 2 * inset;
        for (var k = 0; k < n; k++) {
          final x = n == 1
              ? ox + inset + span / 2
              : ox + inset + span * k / (n - 1);
          canvas.drawEllipse(x, cy, r, r);
        }
      }
      canvas.fillPath();
    }

    final bottomLayers = layersInWeb(
      widthMm: b,
      coverMm: inputs.coverMm,
      stirrupMm: inputs.stirrupMm,
      groups: [(calls.bottomCount, calls.bottomDiaMm)],
    );
    final topLayers = layersInWeb(
      widthMm: b,
      coverMm: inputs.coverMm,
      stirrupMm: inputs.stirrupMm,
      groups: [(calls.topCount, calls.topDiaMm)],
    );

    group(calls.bottomCount, calls.bottomDiaMm, oy + cover, 1);
    group(calls.topCount, calls.topDiaMm, oy + ht - cover, -1);

    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    canvas
      ..setColor(ink)
      ..setLineWidth(0.5)
      ..moveTo(ox, oy + ht + 16)
      ..lineTo(ox + w, oy + ht + 16)
      ..moveTo(ox, oy + ht + 13)
      ..lineTo(ox, oy + ht + 19)
      ..moveTo(ox + w, oy + ht + 13)
      ..lineTo(ox + w, oy + ht + 19)
      ..moveTo(ox - 16, oy)
      ..lineTo(ox - 16, oy + ht)
      ..moveTo(ox - 19, oy)
      ..lineTo(ox - 13, oy)
      ..moveTo(ox - 19, oy + ht)
      ..lineTo(ox - 13, oy + ht)
      ..strokePath()
      ..drawString(
        font,
        7,
        '${b.toStringAsFixed(0)} mm',
        ox + w / 2 - 13,
        oy + ht + 24,
      )
      ..drawString(
        font,
        7,
        '${h.toStringAsFixed(0)} mm',
        ox - 34,
        oy + ht / 2 - 2,
      );

    // The callouts, beside the section and in the order the bars sit: the top
    // steel, the bottom steel, the stirrups, the cover and the ratio the section
    // is printed at. "As 509 / 692 mm2" did not say which was which, and a
    // number a man cannot place is a number he has to guess at.
    final cx = ox + w + 12;
    var cy = oy + ht - 2;
    void callout(String text, double size, PdfColor colour) {
      canvas
        ..setColor(colour)
        ..drawString(font, size, text, cx, cy);
      cy -= size + 3.2;
    }

    callout(
      'top ${calls.topLabel}${topLayers > 1 ? ' in $topLayers layers' : ''}',
      7.5,
      ink,
    );
    callout(
      'bottom ${calls.bottomLabel}'
      '${bottomLayers > 1 ? ' in $bottomLayers layers' : ''}',
      7.5,
      ink,
    );
    // The stirrups come off the design, not off the schedule row: the row's
    // spacing is 0 on a beam whose links were never counted, and a section
    // printed "T10 @ 0" is a call no fixer can build. The sheet's own table
    // prints the same design value, so the two agree.
    callout(
      'stirrups T${d.stirrupBarMm.toStringAsFixed(0)} @ '
      '${d.stirrupSpacingMm.toStringAsFixed(0)} mm',
      7,
      ink,
    );
    callout('cover ${inputs.coverMm.toStringAsFixed(0)} mm', 7, ink);
    callout(
      'scale 1:${(1 / (scale * 0.3528)).round()}',
      6.5,
      ReportShell.muted,
    );
  }
}
