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

/// The clause as a card prints it: the reference, not the description the
/// register sometimes stores beside it. «4-2-2-1-4-أ (لو q_u عدّى …)» is
/// printed as «4-2-2-1-4-أ», because the line beside a step is a citation, not
/// a paragraph. A reference with no clause-shaped head is printed whole.
String clauseRefLabel(String ref) {
  final t = ref.trim();
  final m = RegExp(r'^[\[\(]?[0-9٠-٩]+(?:-[0-9٠-٩]+)*(?:-[ء-ي])?[\]\)]?')
      .firstMatch(t);
  return m?.group(0) ?? t;
}

/// The page as the register holds it, with the word for "page" only when it
/// does not already carry one. Half the register writes «ص.4-66» and half
/// writes «4-66», and printing «ص ص.4-66» is the kind of detail that makes a
/// reader stop trusting the line it sits in.
String pageLabel(String page) {
  final p = page.trim();
  return p.startsWith('ص') ? p : 'ص $p';
}

/// The standing in the reader's words. Null when there is nothing to say,
/// which is the case for a table or a figure: the reference speaks for itself.
String? standingNote(CitationStanding standing, {required bool arabic}) =>
    switch (standing) {
      CitationStanding.verified =>
        arabic ? 'مقروء من صفحة الكود' : 'read on the printed page',
      CitationStanding.pending =>
        arabic
            ? 'من الفهرس — لسه ما اتقرأش من الصفحة'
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

/// Why a card prints no clause number, in the reader's words.
///
/// The card prints a number only when the page was read, so this line is what
/// stands in its place. It says which kind of unread reference it is: an index
/// entry, a cell in his sheet, a clause that is not in the 2025 copy. One
/// sentence, because a card that carries three lines of apology is a card the
/// reader scrolls past.
String withheldClauseLine(
  CitationStanding standing, {
  required bool arabic,
}) => switch (standing) {
  CitationStanding.workbook =>
    arabic
        ? 'مفيش رقم بند هنا: الخطوة دي بتشاور على خانة في الشيت، مش على بند من الكود.'
        : 'No clause number here: this step points at a cell in the sheet, not at a clause.',
  CitationStanding.absent =>
    arabic
        ? 'مفيش رقم بند هنا: البند ده مش مطبوع في نسخة ٢٠٢٥.'
        : 'No clause number here: the clause is not printed in the 2025 copy.',
  CitationStanding.printed =>
    arabic
        ? 'مفيش رقم بند هنا: ده رقم مطبوع، ومحدش قراه كبند.'
        : 'No clause number here: a printed number, not a clause anybody read.',
  CitationStanding.pending =>
    arabic
        ? 'مفيش رقم بند هنا: الإحالة دي من الفهرس، ولسه ماتقرتش على الصفحة.'
        : 'No clause number here: it comes from the index and has not been read on the page.',
  _ => arabic ? 'مفيش رقم بند هنا: الإحالة دي لسه ماتحققتش على الصفحة.' : 'No clause number here: the reference has not been checked on the page.',
};

/// Said only when the guide's own paragraph quotes the same number the card
/// withheld: without it the reader meets a number below a line that says there
/// is none, and concludes the app is careless rather than careful.
String guideQuotesNumberLine({required bool arabic}) => arabic
    ? 'ولو كلام الجايد تحت فيه رقم، ده كلام الجايد نفسه، مش مرجع متحقق.'
    : "Where the guide's own paragraph below quotes a number, that is the guide "
          'speaking, not a checked citation.';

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
