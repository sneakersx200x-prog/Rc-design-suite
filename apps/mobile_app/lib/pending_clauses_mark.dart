import 'pending_clauses.dart';

/// [text] with every pending clause number marked, and the numbers that were
/// read left alone. The mark is an asterisk, the one a reader of a sheet knows:
/// it points at the number rather than at the block.
String markClauses(String text) {
  var out = text;
  for (final n in kPendingClauses) {
    out = out.replaceAllMapped(
      RegExp('(?<![\\d-])${RegExp.escape(n)}(?![\\d-])'),
      (m) => '${m[0]}*',
    );
  }
  return out;
}

/// The line a block prints when it shows a marked number, and null when it does
/// not. One line under the block, never a counter: a count says something is
/// unread without saying which, and a reader can do nothing with it.
String? clauseFootnote(String text) =>
    markClauses(text) == text ? null : 'not verified against the 2025 print';
