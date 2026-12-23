import '../eq/eq_node.dart';

// What a report is, before how it is drawn.
//
// One member, on one page: what it was designed on, what came out, what it was
// checked against, and the verdict. The rows carry where each number came from
// and whether the check behind it is code-verified or only arithmetic, because
// that difference is what makes the sheet something he can sign.

class ReportRow {
  const ReportRow({
    required this.label,
    required this.value,
    this.unit = '',
    this.source = '',
    this.tag = '',
    this.note = '',
  });
  final String label;
  final String value;
  final String unit;
  final String source;

  /// CODE-VERIFIED, ARITHMETIC ONLY, REVIEW, INVALID INPUT, or empty.
  final String tag;
  final String note;
}

class ReportSection {
  const ReportSection(
    this.heading,
    this.rows, {
    this.note = '',
    this.eqs = const [],
  });
  final String heading;
  final List<ReportRow> rows;
  final String note;

  /// The laws this section is built on, as parts, each with its clause and
  /// page. The page draws them with the same renderer the screens use, so a
  /// fraction is a fraction on paper too.
  final List<EqRef> eqs;
}

class ReportDoc {
  const ReportDoc({
    required this.projectName,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.sections,
    required this.verdictWord,
    required this.verdictNote,
    this.drawingNote = '',
  });

  final String projectName;
  final String title;
  final String subtitle;
  final List<ReportRow> meta;
  final List<ReportSection> sections;
  final String verdictWord;
  final String verdictNote;

  /// What the drawing on the page is, said in words under it.
  final String drawingNote;

  /// Every verification state that appears on the page, so the reader knows what
  /// the tags mean without being told.
  List<String> get tags => {
    for (final s in sections)
      for (final r in s.rows)
        if (r.tag.isNotEmpty) r.tag,
  }.toList()..sort();
}
