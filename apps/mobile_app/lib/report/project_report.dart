// The project report: one page a man can hand over - what the project holds,
// what the design takes to build, and what those materials cost at his prices.
//
// Why this file imports nothing from Flutter: the page is built from three
// fonts and a plain data object, so the same code that the button runs on the
// phone can also be run headlessly (tool/report_preview.dart) to produce the
// very file a reviewer opens. A report that can only be built on a device is a
// report nobody can check before it ships.
//
// Every number on the page arrives in [ProjectReportData] from the engines that
// computed it. Nothing here measures, sums or invents: the report's only
// arithmetic is the product of a quantity and a price, which is the cost line
// the card shows.

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../materials/material_cost.dart';
import 'arabic_shape.dart';
import 'drawing_palette.dart';

/// A label and its value, already in the reader's language.
class ReportRow {
  const ReportRow(this.label, this.value, {this.unit});

  final String label;
  final String value;
  final String? unit;
}

/// A titled block of [ReportRow]s.
class ReportSection {
  const ReportSection(this.title, this.rows);

  final String title;
  final List<ReportRow> rows;
}

/// Everything the page prints, gathered by the caller.
class ProjectReportData {
  const ProjectReportData({
    required this.projectName,
    required this.date,
    required this.lang,
    required this.sections,
    required this.cost,
    this.isDemo = false,
    this.revision,
    this.quantitiesNotes = const [],
    this.costNote,
    this.ownershipAr,
    this.ownershipEn,
    this.productLine,
  });

  final String projectName;
  final DateTime date;

  /// 'ar' or 'en': the language of every label the report itself writes. The
  /// rows handed in are already in it.
  final String lang;

  final List<ReportSection> sections;
  final MaterialCost cost;

  /// True when the numbers belong to the app's sample building rather than a
  /// project of his: the page says so instead of letting a clean report imply
  /// a project that does not exist.
  final bool isDemo;

  final String? revision;

  /// The sentences under the quantities table, one paragraph each: what a
  /// figure is taken from when it is not the whole of it, what the figure
  /// leaves out, and - on the sheet's own building - what his take-off gives.
  ///
  /// One string per paragraph, never one string joined with spaces: two Arabic
  /// sentences in one run are laid out as one, and the second opens inside the
  /// first.
  final List<String> quantitiesNotes;

  /// A sentence under the cost table: what is not priced, or why.
  final String? costNote;

  final String? ownershipAr, ownershipEn, productLine;
}

/// The three faces, handed in already loaded. The phone loads them from its
/// asset bundle; the headless build reads the same files from disk.
class ReportFaces {
  const ReportFaces({
    required this.latin,
    required this.bold,
    required this.arabic,
  });

  final pw.Font latin, bold, arabic;

  pw.TextStyle t(
    double size, {
    PdfColor color = ProjectReport.ink,
    bool strong = false,
  }) => pw.TextStyle(font: strong ? bold : latin, fontSize: size, color: color);

  pw.TextStyle ar(
    double size, {
    PdfColor color = ProjectReport.ink,
    bool strong = false,
  }) => pw.TextStyle(
    font: strong ? bold : arabic,
    fontFallback: [latin],
    fontSize: size,
    color: color,
  );
}

class ProjectReport {
  ProjectReport({required this.data, required this.faces});

  final ProjectReportData data;
  final ReportFaces faces;

  static const ink = PdfColor.fromInt(0xFF11161C);
  static const muted = PdfColor.fromInt(0xFF5C6672);
  static const rule = PdfColor.fromInt(0xFFB9C0C7);
  static const band = PdfColor.fromInt(0xFFF2F4F6);

  bool get _ar => data.lang == 'ar';

  /// The report's own words. A fixed sentence is written once, in both
  /// languages, so a missing key shows up here rather than as an English line
  /// on an Arabic page.
  String _s(String en, String ar) => _ar ? ar : en;

  /// Any string that may carry Arabic goes through the shaper: the pdf writer
  /// lays text out left to right and does not join letters.
  String _shape(String s) => shapeArabic(s);

  bool _isArabic(String s) => s.runes.any((c) => c >= 0x0600 && c <= 0x06FF);

  /// A label or value in whichever face its own script asks for.
  pw.Widget _text(
    String s,
    double size, {
    bool strong = false,
    PdfColor color = ink,
    pw.TextAlign? align,
  }) {
    final shaped = _shape(s);
    return pw.Text(
      shaped,
      textAlign: align,
      style: _isArabic(s)
          ? faces.ar(size, color: color, strong: strong)
          : faces.t(size, color: color, strong: strong),
    );
  }

  /// Where a name starts and where a number sits, in the reader's script. In an
  /// Arabic row the name starts at the right edge and the number is pushed to
  /// the far left of its column, so the two do not meet in the middle.
  pw.TextAlign get _nameAlign => _ar ? pw.TextAlign.right : pw.TextAlign.left;
  pw.TextAlign get _numAlign => _ar ? pw.TextAlign.left : pw.TextAlign.right;

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Two decimals for a price, three for a quantity: a cubic metre printed to
  /// two places loses the difference between 12.004 and 12.00, and a bill is
  /// read against the engine's own figure.
  /// A count is a whole thing - a bag, a brick - and a volume or a weight is
  /// not. Three decimals on a brick count reads as a measurement it is not.
  String _qty(double v, CostItem item) => switch (item) {
    CostItem.brick || CostItem.cement => v.toStringAsFixed(0),
    _ => v.toStringAsFixed(2),
  };

  String _price(double? v) => v == null
      ? _s('nothing to total yet', 'لا شيء لإجماله بعد')
      : v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2);

  String _itemName(CostItem item) => switch (item) {
    CostItem.concrete => _s('Concrete', 'خرسانة'),
    CostItem.steel => _s('Steel', 'حديد تسليح'),
    CostItem.cement => _s('Cement', 'أسمنت'),
    CostItem.sand => _s('Sand', 'رمل'),
    CostItem.dolomite => _s('Dolomite', 'دولوميت'),
    CostItem.brick => _s('Brick', 'طوب'),
  };

  /// A unit a row hands in may be one of the cost card's own; the page prints
  /// it in the reader's script so a page of Arabic does not carry "m3" beside
  /// "م³" for the same cubic metre.
  String _unitLabel(String unit) => switch (unit) {
    'm3' || 'm³' || 'm^3' => _s('m3', 'م³'),
    'ton' || 't' => _s('ton', 'طن'),
    'bag' => _s('bag', 'شيكارة'),
    'pcs' => _s('pcs', 'عدد'),
    _ => unit,
  };

  String _unitName(String unit) => switch (unit) {
    'm3' => _s('m3', 'م³'),
    'ton' => _s('ton', 'طن'),
    'bag' => _s('bag', 'شيكارة'),
    'pcs' => _s('pcs', 'عدد'),
    _ => unit,
  };

  pw.Widget _heading(String text) => pw.Container(
    // The width is what makes the alignment mean anything: a container that
    // shrinks to its text has nowhere to move it, and the headings of an Arabic
    // page sat against the left edge with the words reversed inside them.
    width: double.infinity,
    margin: const pw.EdgeInsets.only(top: 12, bottom: 4),
    padding: const pw.EdgeInsets.only(bottom: 2),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.5)),
    ),
    child: _text(text, 9.5, strong: true, align: _nameAlign),
  );

  /// A label and its value, laid out for the reader's script. In Arabic the
  /// label takes the right edge and the value its left, and the value keeps its
  /// own order - the number first, its unit beside it - because a number is
  /// read in the same order in both scripts.
  pw.Widget _pair(ReportRow row) {
    final label = pw.Expanded(
      flex: 3,
      child: _text(row.label, 7.8, color: muted, align: _nameAlign),
    );
    final value = pw.Expanded(
      flex: 2,
      child: pw.Row(
        // "303.52 م3" is written with the number on the right in both scripts,
        // so the unit box changes sides with the script and the number stays
        // where a number is read from.
        children: _cells([
          pw.Expanded(
            child: pw.Text(
              _shape(row.value),
              textAlign: pw.TextAlign.right,
              style: _isArabic(row.value)
                  ? faces.ar(7.8, strong: true)
                  : faces.t(7.8, strong: true),
            ),
          ),
          if (row.unit != null)
            pw.SizedBox(
              width: 30,
              child: pw.Text(
                _shape(_unitLabel(row.unit!)),
                textAlign: pw.TextAlign.right,
                style: _isArabic(_unitLabel(row.unit!))
                    ? faces.ar(7.2, color: muted)
                    : faces.t(7.2, color: muted),
              ),
            ),
        ]),
      ),
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: _ar ? [value, label] : [label, value],
      ),
    );
  }

  /// The cells of one row, in the order the reader's script lays them out: an
  /// Arabic row is written right to left, so its first cell is at the right
  /// edge. A Directionality would reverse the runs inside a cell and leave the
  /// cells where they were, which printed a value on top of its label.
  List<pw.Widget> _cells(List<pw.Widget> cells) =>
      _ar ? cells.reversed.toList() : cells;

  /// The cost table: item, quantity, unit, price, amount. A line with no price
  /// prints the word for it in the amount column, never a zero.
  pw.Widget _costTable() {
    final header = [
      _s('Item', 'البند'),
      _s('Quantity', 'الكمية'),
      _s('Unit', 'الوحدة'),
      _s('Price', 'السعر'),
      _s('Amount', 'الإجمالي'),
    ];
    final rows = <List<String>>[
      for (final line in data.cost.lines)
        [
          _itemName(line.item),
          // A zero quantity is a design that has not produced the element, not
          // an element worth nothing: it prints as not computed, never as 0.
          line.computed
              ? _qty(line.quantity, line.item)
              : _s('not computed', 'غير محسوب'),
          _unitName(line.unit),
          line.price == null ? '-' : _price(line.price!),
          line.amount == null
              ? _s('not priced', 'بدون سعر')
              : _price(line.amount!),
        ],
    ];
    return pw.Column(
      children: [
        pw.Container(
          color: band,
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: pw.Row(
            children: _cells([
              for (var i = 0; i < header.length; i++)
                pw.Expanded(
                  flex: i == 0 ? 3 : 2,
                  child: pw.Text(
                    _shape(header[i]),
                    textAlign: i == 0 ? _nameAlign : _numAlign,
                    style: _ar
                        ? faces.ar(7.2, strong: true)
                        : faces.t(7.2, strong: true),
                  ),
                ),
            ]),
          ),
        ),
        for (final row in rows)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 2.4,
            ),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.3)),
            ),
            child: pw.Row(
              children: _cells([
                for (var i = 0; i < row.length; i++)
                  pw.Expanded(
                    flex: i == 0 ? 3 : 2,
                    child: pw.Text(
                      _shape(row[i]),
                      textAlign: i == 0 ? _nameAlign : _numAlign,
                      style: _isArabic(row[i]) ? faces.ar(7.2) : faces.t(7.2),
                    ),
                  ),
              ]),
            ),
          ),
        pw.SizedBox(height: 3),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: ink, width: 0.8)),
          ),
          child: pw.Row(
            children: _cells([
              pw.Expanded(
                flex: 3,
                child: _text(
                  _s('Total', 'الإجمالي'),
                  8.6,
                  strong: true,
                  align: _nameAlign,
                ),
              ),
              pw.Expanded(
                flex: 6,
                child: pw.Text(
                  _price(data.cost.total),
                  textAlign: _numAlign,
                  style: faces.t(9.2, strong: true),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  pw.Widget _footer() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(height: 0.5, color: rule),
      pw.SizedBox(height: 4),
      if (data.ownershipAr != null)
        pw.Text(shapeArabic(data.ownershipAr!), style: faces.ar(7.2)),
      if (data.ownershipEn != null)
        pw.Text(data.ownershipEn!, style: faces.t(6.8, color: muted)),
      if (data.productLine != null)
        pw.Text(data.productLine!, style: faces.t(6.8, color: muted)),
      pw.Text(_shape(DrawingPalette.legend), style: faces.t(5.8, color: muted)),
    ],
  );

  pw.Document build() {
    final doc = pw.Document(
      title: '${data.projectName} - ${_s('Project report', 'تقرير المشروع')}',
      author: data.ownershipEn ?? '',
      theme: pw.ThemeData.withFont(
        base: faces.latin,
        bold: faces.bold,
        fontFallback: [faces.arabic],
      ),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 26, 28, 22),
        build: (context) => [
          // Title block: what this page is, of which project, made when.
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: ink, width: 1)),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: _cells([
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: _ar
                        ? pw.CrossAxisAlignment.end
                        : pw.CrossAxisAlignment.start,
                    children: [
                      _text(
                        _s('PROJECT REPORT', 'تقرير المشروع'),
                        15,
                        strong: true,
                        align: _nameAlign,
                      ),
                      pw.SizedBox(height: 2),
                      _text(data.projectName, 11, align: _nameAlign),
                      pw.SizedBox(height: 2),
                      _text(
                        data.isDemo
                            ? _s(
                                'the app sample building - not a project of his',
                                'مبنى تجريبي داخل التطبيق - ليس مشروعًا له',
                              )
                            : _s(
                                'from the project on this phone',
                                'من المشروع المحفوظ على هذا الجهاز',
                              ),
                        7.2,
                        color: muted,
                        align: _nameAlign,
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _text(_date(data.date), 8, strong: true),
                    if (data.revision != null)
                      _text(data.revision!, 7, color: muted),
                    _text(
                      _s('FOR REVIEW ONLY', 'للمراجعة فقط'),
                      7.2,
                      color: muted,
                    ),
                  ],
                ),
              ]),
            ),
          ),
          for (final section in data.sections) ...[
            _heading(section.title),
            for (final row in section.rows) _pair(row),
          ],
          // The quantities are a design's own volumes and the sheet's mix, not
          // a measured take-off of a drawn building: the page says which it is
          // before a reader prices a tender from it.
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 3),
            child: _text(
              _s(
                'Quantity estimate - not a construction take-off',
                'تقدير كميات - ليس حصر تنفيذي',
              ),
              7.2,
              color: muted,
              align: _nameAlign,
            ),
          ),
          for (final note in data.quantitiesNotes)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 3),
              child: _text(note, 7, color: muted, align: _nameAlign),
            ),
          _heading(_s('MATERIAL COST', 'تكلفة المواد')),
          _costTable(),
          if (data.costNote != null)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: _text(data.costNote!, 7, color: muted, align: _nameAlign),
            ),
          pw.SizedBox(height: 6),
          _text(
            _s(
              'The quantities above are the designs\' own; the prices are the '
                  'ones entered on the cost screen. A line without a price is '
                  'not counted in the total.',
              'الكميات أعلاه من التصميم نفسه، والأسعار هي المدخلة في شاشة '
                  'التكلفة. البند الذي بلا سعر لا يدخل في الإجمالي.',
            ),
            6.6,
            color: muted,
            align: _nameAlign,
          ),
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            child: _footer(),
          ),
        ],
      ),
    );
    return doc;
  }
}
