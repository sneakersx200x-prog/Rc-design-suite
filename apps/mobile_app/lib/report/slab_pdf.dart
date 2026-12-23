import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../slab_engine.dart';
import '../slab_two_way.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

/// The slab's page as a PDF: vector text, a vector drawing, selectable words.
///
/// Nothing on this page is a picture of the app. The text is set in the two faces
/// the app bundles, so a man can search the file and a printer can set it at any
/// size, and the drawing is drawn with the page's own lines rather than captured.
class SlabPdfReport {
  SlabPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.inputs,
    required this.design,
    this.member = 'Two-way solid slab',
    this.isDemo = true,
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final SlabInputs inputs;
  final TwoWayDesign design;
  final String member;

  /// True when the numbers are the app's own default model and not a project he
  /// opened. The page says so, because a page that looks like his building when
  /// it is not is worse than no page.
  final bool isDemo;

  static const _ink = ReportShell.ink;
  static const _muted = ReportShell.muted;
  static const _rule = ReportShell.rule;

  static const _footerReserve = ReportShell.footerReserve;

  /// The page's bottom margin, in points from the page edge.
  static const bottomMargin = ReportShell.bottomMargin;

  /// Where the pinned footer's bottom edge sits, in points from the page bottom.
  static const footerBottomY = ReportShell.footerBottomY;

  /// The strings that state a cover, a bar or the panel, in one place, so the
  /// strip, the notes and the drawing cannot disagree.
  Map<String, String> printed() => {
    'strip.panel':
        '${design.shortSpan.toStringAsFixed(2)} × ${design.longSpan.toStringAsFixed(2)} m',
    // The cover strip carries the check, not only the number: the provided
    // cover against the greater of the durability value and the fire value, the
    // way the workbook's cov_s = MAX(durability, fire) takes it. On the page
    // this is one line at the top, so the sheet he signs says PASS or says the
    // durability leg is missing, instead of leaving the number unexamined.
    'strip.cover': inputs.governingCover == null
        ? '${inputs.cover.toStringAsFixed(0)} mm · REVIEW'
        : '${inputs.cover.toStringAsFixed(0)} mm · '
              '${inputs.cover >= inputs.governingCover! ? 'PASS' : 'FAIL'} '
              '≥ ${inputs.governingCover!.toStringAsFixed(0)}',
    'strip.bar': '${inputs.barDiameter.toStringAsFixed(0)} mm',
    'note.depth':
        '${design.thickness.toStringAsFixed(0)} − ${inputs.cover.toStringAsFixed(0)} cover − '
        'half a ${inputs.barDiameter.toStringAsFixed(0)} bar',
    'drawing.short': '${design.shortSpan.toStringAsFixed(2)} m',
    'drawing.long': '${design.longSpan.toStringAsFixed(2)} m',
  };

  /// Every ratio this sheet prints, named, so a sweep can count them.
  List<String> get ratioCells => const [
    'shear stress  w_u s/2 share factor over d',
    'effective depth  thickness less cover and half a bar',
  ];

  /// Everything on this page that could contradict something else on it.
  List<String> disagreements() {
    final p = printed();
    final out = <String>[];
    final dFromNote = design.thickness - inputs.cover - inputs.barDiameter / 2;
    if ((dFromNote - design.dShortMm).abs() > 0.51) {
      out.add(
        'effective depth: the note gives ${dFromNote.toStringAsFixed(0)}, '
        'the design says ${design.dShortMm.toStringAsFixed(0)}',
      );
    }
    final qFrom =
        design.wuKnm2 *
        design.shortSpan /
        2 *
        design.shearShare *
        design.shearFactor /
        design.dShortMm;
    if ((qFrom - design.qu).abs() > 0.002) {
      out.add(
        'shear stress: w_u s/2 share factor over d gives ${qFrom.toStringAsFixed(3)}, '
        'the design says ${design.qu.toStringAsFixed(3)}',
      );
    }
    if (p['drawing.short'] != '${design.shortSpan.toStringAsFixed(2)} m' ||
        p['drawing.long'] != '${design.longSpan.toStringAsFixed(2)} m') {
      out.add('the drawing dimension does not match the panel');
    }
    if (!p['strip.panel']!.startsWith(design.shortSpan.toStringAsFixed(2))) {
      out.add('the strip panel does not match the design');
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
  }) => pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(38, 32, 38, 26),
    build: (ctx) => pw.Stack(
      children: [
        pw.Positioned.fill(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _titleBlock(f, sheetNumber: sheetNumber, sheetCount: sheetCount),
              pw.SizedBox(height: 8),
              _metaStrip(f),
              pw.SizedBox(height: 12),
              // Every cover check the screen prints, on the page he signs: the
              // fire value, the durability value, and the verdict against the
              // greater of the two. The word at the bottom of the sheet is only
              // as good as the rows above it.
              _section(f, 'COVER, cl 2-4-4-3-2-1', [
                for (final r in inputs.results)
                  if (r.label.contains('الغطاء'))
                    _row(
                      f,
                      _plain(r.label),
                      r.value,
                      r.unit,
                      _plain(r.note).length > 90
                          ? '${_plain(r.note).substring(0, 90)}…'
                          : _plain(r.note),
                      r.state == Verification.codeVerified
                          ? (r.value.startsWith('FAIL')
                                ? 'FAIL'
                                : 'CODE-VERIFIED')
                          : r.state.label.toUpperCase(),
                    ),
              ]),
              _section(f, 'GEOMETRY AND LOAD', [
                _row(
                  f,
                  'Thickness required',
                  design.thicknessRequired.toStringAsFixed(1),
                  'mm',
                  'his own solid-slab expression',
                  design.thicknessOk ? 'CODE-VERIFIED' : 'FAIL',
                ),
                _row(
                  f,
                  'Thickness adopted',
                  design.thickness.toStringAsFixed(0),
                  'mm',
                  'the model',
                  '',
                ),
                _row(
                  f,
                  'Design load w_u',
                  design.wuKnm2.toStringAsFixed(2),
                  'kN/m²',
                  'the loads screen',
                  '',
                ),
                _row(
                  f,
                  'Shear share  ratio⁴ / (1 + ratio⁴)',
                  design.shearShare.toStringAsFixed(4),
                  '',
                  '× ${design.shearFactor.toStringAsFixed(2)} for a continuous panel',
                  '',
                ),
                _row(
                  f,
                  'Effective depth d',
                  design.dShortMm.toStringAsFixed(0),
                  'mm',
                  printed()['note.depth']!,
                  '',
                ),
                _row(
                  f,
                  'Shear stress at the support q_u',
                  design.qu.toStringAsFixed(2),
                  'N/mm²',
                  'w_u × s / 2 × share × ${design.shearFactor.toStringAsFixed(2)}, over d',
                  '',
                ),
                _row(
                  f,
                  'Concrete shear q_cu',
                  design.qcu.toStringAsFixed(3),
                  'N/mm²',
                  'Eq 4-46',
                  '',
                ),
              ]),
              pw.SizedBox(height: 6),
              _section(f, 'MOMENTS, kN·m', [
                _row(
                  f,
                  'M+ short, code route',
                  design.mPosShortCode.toStringAsFixed(2),
                  'kN·m',
                  'Eq 4-82 / Eq 6-8',
                  'CODE-VERIFIED',
                ),
                _row(
                  f,
                  'M+ short, table route',
                  design.mPosShortTable.toStringAsFixed(2),
                  'kN·m',
                  'Table 6-1, cl 6-3-1-2-6, Eqs 6-7a/b/c and 6-8',
                  'CODE-VERIFIED',
                ),
                _row(
                  f,
                  'M+ short, design',
                  design.mPosShort.toStringAsFixed(2),
                  'kN·m',
                  'the larger of the two routes',
                  '',
                ),
                _row(
                  f,
                  'M+ long, design',
                  design.mPosLong.toStringAsFixed(2),
                  'kN·m',
                  'the larger of the two routes',
                  '',
                ),
                _row(
                  f,
                  'M− short / long',
                  '${design.mNegShort.toStringAsFixed(2)} / ${design.mNegLong.toStringAsFixed(2)}',
                  'kN·m',
                  'the table route alone',
                  '',
                ),
              ]),
              pw.SizedBox(height: 6),
              _section(f, 'STEEL, mm²/m', [
                _row(
                  f,
                  'Sagging, short',
                  design.asPosShort.toStringAsFixed(0),
                  '',
                  '',
                  '',
                ),
                _row(
                  f,
                  'Hogging, short',
                  design.asNegShort.toStringAsFixed(0),
                  '',
                  '',
                  '',
                ),
                _row(
                  f,
                  'Sagging, long',
                  design.asPosLong.toStringAsFixed(0),
                  '',
                  '',
                  '',
                ),
                _row(
                  f,
                  'Hogging, long',
                  design.asNegLong.toStringAsFixed(0),
                  '',
                  '',
                  '',
                ),
                _row(
                  f,
                  'Minimum',
                  design.asMin.toStringAsFixed(0),
                  '',
                  "the sheet's minimum-steel MAX",
                  '',
                ),
              ]),
              pw.SizedBox(height: 6),
              _verdict(f),
              pw.SizedBox(height: 5),
              _heading(f, 'PLAN OF THE PANEL'),
              pw.SizedBox(height: 2),
              // The drawing takes whatever height is left in the page box, so it is
              // never shrunk to fit a fixed band and never pushes anything off.
              pw.Expanded(
                child: pw.LayoutBuilder(
                  builder: (ctx, box) {
                    final left = (box?.maxHeight ?? 0) - 22;
                    // If the tables ever grow until nothing is left for the
                    // drawing, the page fails loudly instead of pushing words off
                    // the sheet the way the footer once was pushed.
                    // The floor was 120 pt, and a project whose numbers make the
                    // verdict paragraph longer than the sample's pushed the page
                    // over it and threw: a sheet that cannot be printed for some
                    // valid inputs. 60 pt is a drawing that is still legible at
                    // this page width; below that the page still fails loudly.
                    if (left < 60) {
                      throw StateError(
                        'page content does not fit: ${left.toStringAsFixed(0)} pt left for the plan',
                      );
                    }
                    return pw.CustomPaint(
                      size: PdfPoint(519, left),
                      painter: (canvas, size) => _plan(canvas, size, doc),
                    );
                  },
                ),
              ),
              pw.Text(
                'Both bar directions at the bar diameter above, drawn schematically; this design '
                'does not state a spacing, so none is printed. Hatched sides are the two continuous '
                '(supported) edges; the other two are free.',
                style: f.t(6.8, color: _muted),
              ),
              // Room kept for the pinned footer so the flow never runs under it.
              pw.SizedBox(height: _footerReserve),
            ],
          ),
        ),
        pw.Positioned(left: 0, right: 0, bottom: 0, child: _foot(f)),
      ],
    ),
  );

  pw.Widget _titleBlock(
    ReportFonts f, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => ReportShell.titleBlock(
    f,
    member: member,
    subtitle: 'ECP 203-2025 · two-way solid slab · one panel',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
  );

  pw.Widget _metaStrip(ReportFonts f) => ReportShell.metaStrip(f, [
    ('Panel', printed()['strip.panel']!),
    ('L/S', design.ratio.toStringAsFixed(3)),
    ('Case', '${design.caseNumber}'),
    ('f_cu', '${inputs.fcu.toStringAsFixed(0)} N/mm²'),
    ('f_y', '${inputs.fy.toStringAsFixed(0)} N/mm²'),
    ('Cover', printed()['strip.cover']!),
    ('Bar', printed()['strip.bar']!),
  ]);

  pw.Widget _heading(ReportFonts f, String text) =>
      ReportShell.heading(f, text);

  pw.Widget _section(ReportFonts f, String heading, List<pw.Widget> rows) =>
      ReportShell.section(f, heading, rows);

  pw.Widget _row(
    ReportFonts f,
    String label,
    String value,
    String unit,
    String source,
    String tag,
  ) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 176, child: pw.Text(label, style: f.t(8))),
        pw.SizedBox(
          width: 62,
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: f.t(8, weight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(
          width: 34,
          child: pw.Text(unit, style: f.t(7.2, color: _muted)),
        ),
        pw.Expanded(
          child: pw.Text(source, style: f.t(7.2, color: _muted)),
        ),
        if (tag.isNotEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 3,
              vertical: 0.6,
            ),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _rule, width: 0.5),
              borderRadius: pw.BorderRadius.circular(1.5),
            ),
            child: pw.Text(
              tag,
              style: f.t(6.2, weight: pw.FontWeight.bold, color: _muted),
            ),
          ),
      ],
    ),
  );

  /// The panel in plan, drawn with the page's own lines.
  void _plan(PdfGraphics canvas, PdfPoint size, pw.Document doc) {
    const pad = 26.0;
    final w = design.shortSpan, d = design.longSpan;
    final scale = ((size.x - 2 * pad) / w).clamp(0.0, (size.y - 2 * pad) / d);
    final ox = (size.x - w * scale) / 2, oy = (size.y - d * scale) / 2;

    PdfPoint p(double x, double y) =>
        PdfPoint(ox + x * scale, size.y - oy - y * scale);

    canvas
      ..setColor(_ink)
      ..setLineWidth(0.9)
      ..drawRect(ox, oy, w * scale, d * scale)
      ..strokePath();

    // The two continuous edges: the supports, hatched outside the outline so
    // the supported and the free sides cannot be read as the same edge.
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.7);
    for (var y = 0.0; y <= d * scale; y += 4) {
      canvas
        ..moveTo(ox - 4, oy + y)
        ..lineTo(ox, oy + y)
        ..moveTo(ox + w * scale, oy + y)
        ..lineTo(ox + w * scale + 4, oy + y);
    }
    canvas.strokePath();

    // Bars: short direction bottom, long direction top, at their real spacing.
    final barStep = (scale * 0.25).clamp(4.0, 9.0);
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.45);
    for (var x = barStep / 2; x < w * scale; x += barStep) {
      canvas
        ..moveTo(ox + x, oy + 2)
        ..lineTo(ox + x, oy + d * scale - 2);
    }
    for (var y = barStep / 2; y < d * scale; y += barStep) {
      canvas
        ..moveTo(ox + 2, oy + y)
        ..lineTo(ox + w * scale - 2, oy + y);
    }
    canvas.strokePath();

    // Dimensions, outside the outline.
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.5)
      ..moveTo(p(0, 0).x, p(0, 0).y + 14)
      ..lineTo(p(w, 0).x, p(w, 0).y + 14)
      ..moveTo(p(0, 0).x, p(0, 0).y + 11)
      ..lineTo(p(0, 0).x, p(0, 0).y + 17)
      ..moveTo(p(w, 0).x, p(w, 0).y + 11)
      ..lineTo(p(w, 0).x, p(w, 0).y + 17)
      ..strokePath();

    // The numbers a site reads first.
    // A canvas font for the drawing's own numbers, built against this page's
    // document so the text in the drawing is text and not a shape.
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    canvas
      ..setColor(_ink)
      ..drawString(
        font,
        7,
        printed()['drawing.short']!,
        p(0, 0).x + w * scale / 2 - 11,
        p(0, 0).y + 27,
      )
      ..drawString(
        font,
        7,
        printed()['drawing.long']!,
        ox - 30,
        oy + d * scale / 2 - 2,
      );
  }

  pw.Widget _verdict(ReportFonts f) {
    final rows = inputs.results;
    // A row that says FAIL is a failure of the element, and the word on the page
    // is the worst of what the rows say. The cover verdict is the case that made
    // this necessary: the screen printed FAIL 20 < 25 while this sheet printed
    // REVIEW, because only the row's verification state was read and not its
    // answer.
    final word = rows.any((r) => r.state == Verification.invalid)
        ? Verification.invalid
        : rows.any((r) => r.value.startsWith('FAIL'))
        ? Verification.invalid
        : rows.any((r) => r.state == Verification.review)
        ? Verification.review
        : rows.any((r) => r.state == Verification.arithmeticOnly)
        ? Verification.arithmeticOnly
        : Verification.codeVerified;
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Text(
                'VERDICT',
                style: f.t(7.4, weight: pw.FontWeight.bold, color: _muted),
              ),
              pw.SizedBox(width: 8),
              pw.Text(word.label, style: f.t(10.5, weight: pw.FontWeight.bold)),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Thickness ${design.thicknessOk ? 'meets' : 'does not meet'} the required '
            '${design.thicknessRequired.toStringAsFixed(1)} mm; flexure ${design.flexureOk ? 'passes' : 'fails'}, '
            'shear ${design.shearOk ? 'passes' : 'fails'}, deflection '
            '${design.deflectionOk ? 'passes' : 'fails'} on the span/depth rule that set the thickness.'
            '${design.reviews.isEmpty ? '' : ' ${design.reviews.join('; ').replaceAll(RegExp(r'\.$'), '')}.'}'
            '${_openReviews()}',
            style: f.t(6.6),
          ),
          pw.SizedBox(height: 2),
          pw.Text(ReportShell.tagLegend, style: f.t(6.6, color: _muted)),
        ],
      ),
    );
  }

  /// The rows this sheet leaves open, named on the page. A verdict word of
  /// REVIEW with no sentence beside it is a word a man has to go hunting for.
  String _openReviews() {
    final open = inputs.results
        .where((r) => r.state == Verification.review)
        .toList();
    final failed = inputs.results
        .where((r) => r.value.startsWith('FAIL'))
        .toList();
    final parts = <String>[
      for (final r in failed) '${_plain(r.label)} ${r.value}',
      if (open.any((r) => r.label.contains('الحد الأدنى')))
        'minimum steel, cl 6-2-1-2-3; this sheet puts 0.6/fy on d instead of Ac and reads the steel '
            'class from fy instead of the steel type',
      for (final r in open)
        if (!r.label.contains('الحد الأدنى'))
          '${_plain(r.label)}: ${_plain(r.note)}',
    ];
    if (parts.isEmpty) return '';
    return ' Open: ${parts.join('; ')}.';
  }

  /// The bilingual label with its Arabic half dropped, for a Latin sentence.
  String _plain(String s) {
    final bar = s.indexOf('|');
    return (bar >= 0 ? s.substring(bar + 1) : s).trim();
  }

  pw.Widget _foot(ReportFonts f) => ReportShell.footer(f);
}
