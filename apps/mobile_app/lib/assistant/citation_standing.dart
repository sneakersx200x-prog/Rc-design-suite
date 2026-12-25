// Whether the clause an answer prints was read on the page, or only taken from
// an index.
//
// The register (tool/citations.txt, copied into citation_status.dart) keeps
// that distinction, and the assistant carries it into every answer. The reason
// is a defect found in the guides themselves: a citation can be perfectly
// formatted, sit in the right place, and point at a clause that does not exist
// or at a real clause about something else. An answer that prints it with the
// same confidence as a read one teaches the engineer to trust the wrong thing.
//
// So the standing is shown beside the citation, in the register's own words,
// and a number the register has never seen says so rather than borrowing a
// word it has not earned.
import '../citation_status.dart';

enum CitationStanding {
  /// Read on the printed page, and the number is the one read.
  verified,

  /// The app cites it and nobody has read it yet.
  pending,

  /// Printed as a number, not read as a clause.
  printed,

  /// A cell in his sheet, not a clause of the code.
  workbook,

  /// Not printed in the 2025 copy.
  absent,

  /// Printed in an earlier edition and not in this one.
  oldEdition,

  /// The register has never seen this number.
  unlisted,

  /// A table, a figure or an equation: not a clause, so no claim is made about
  /// whether it was read as one.
  notAClause,
}

/// The standing of one citation, as the register gives it.
CitationStanding standingOf(String ref) {
  if (notAClause(ref)) return CitationStanding.notAClause;
  final number = clauseNumber(ref);
  if (number == null) return CitationStanding.notAClause;
  return switch (kCitationStanding[number]) {
    'verified' => CitationStanding.verified,
    'pending' => CitationStanding.pending,
    'printed' => CitationStanding.printed,
    'workbook' => CitationStanding.workbook,
    'absent' => CitationStanding.absent,
    'old edition' => CitationStanding.oldEdition,
    _ => CitationStanding.unlisted,
  };
}

/// True when the reference names a table, a figure or an equation. Those are
/// read as tables, not as clauses, and the register does not grade them here.
bool notAClause(String ref) =>
    RegExp(r'جدول|شكل|معادلة|Table|Fig|Eq', caseSensitive: false).hasMatch(ref);

/// The clause number inside a reference: «بند ٤-٢-٢-١-٤-أ» is 4-2-2-1-4.
///
/// The letter suffix the code prints («أ», «ب») is part of the reference but not
/// part of the number the register keeps, so it is dropped with the digits it
/// follows. Arabic-Indic digits are read as Latin, because the guides print one
/// and the register the other.
String? clauseNumber(String ref) {
  final latin = StringBuffer();
  for (final rune in ref.runes) {
    final c = String.fromCharCode(rune);
    final d = '٠١٢٣٤٥٦٧٨٩'.indexOf(c);
    latin.write(d >= 0 ? d : c);
  }
  final m = RegExp(r'\d+(?:-\d+)+').firstMatch(latin.toString());
  return m?.group(0);
}

/// The standing in the reader's words. Null when there is nothing to say,
/// which is the case for a table or a figure: the reference speaks for itself.
String? standingNote(CitationStanding standing, {required bool arabic}) =>
    switch (standing) {
      CitationStanding.verified =>
        arabic ? 'مقروء من صفحة الكود' : 'read on the printed page',
      CitationStanding.pending =>
        arabic
            ? 'من الفهرس — لسه ما اتقراش من الصفحة'
            : 'from the index, not read on the page yet',
      CitationStanding.printed =>
        arabic ? 'رقم مطبوع — مش مقروء كبند' : 'printed as a number, not read',
      CitationStanding.workbook =>
        arabic ? 'من الشيت — مش بند من الكود' : 'from his sheet, not a clause',
      CitationStanding.absent =>
        arabic ? 'مش مطبوع في نسخة ٢٠٢٥' : 'not printed in the 2025 copy',
      CitationStanding.oldEdition =>
        arabic ? 'من طبعة أقدم' : 'from an earlier edition',
      CitationStanding.unlisted =>
        arabic
            ? 'مش في سجل البنود المقروءة'
            : 'not in the register of read clauses',
      CitationStanding.notAClause => null,
    };

/// The one word the online model is given, so it can say the same thing. Kept
/// short: the model is told what the standing is, not asked to judge it.
String standingForPrompt(CitationStanding standing) => switch (standing) {
  CitationStanding.verified => 'VERIFIED ON THE PAGE',
  CitationStanding.pending => 'FROM THE INDEX, NOT READ',
  CitationStanding.printed => 'PRINTED NUMBER, NOT READ',
  CitationStanding.workbook => 'FROM THE SHEET, NOT THE CODE',
  CitationStanding.absent => 'NOT PRINTED IN THE 2025 COPY',
  CitationStanding.oldEdition => 'FROM AN EARLIER EDITION',
  CitationStanding.unlisted => 'NOT IN THE REGISTER',
  CitationStanding.notAClause => 'A TABLE OR FIGURE, NOT A CLAUSE',
};
