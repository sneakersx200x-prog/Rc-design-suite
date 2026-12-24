import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The rules the report writers keep, held by a test rather than by memory.
///
/// Each of these was a defect that was fixed once and could come back the next
/// time a sheet is written:
///
///  * a `pw.Text` with a literal in it. It never reaches the shell, so it is
///    never translated, and an English sentence lands on an Arabic sheet. This
///    is how 83 English blocks survived a dictionary that already held them.
///  * a private row builder in a writer. Two sheets had one, set left to right
///    and in English; fixing one did not fix the other.
///  * a `MultiPage`. It let an Arabic sheet flow to a second page, so sheet 10
///    was page 11 in Arabic and page 10 in English, and "look at sheet 10" was
///    wrong in one of the two languages.
void main() {
  final dir = Directory('lib/report');
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      // The writers are the files that build a pdf. report_page.dart is the
      // screen that previews one, and its rows are laid out for the app's own
      // language, not the document's.
      .where((f) => f.readAsStringSync().contains('pw.'))
      .toList();

  /// The literals that are still set directly, per file. The number may only go
  /// down: it is the count this branch still owes, not a licence for new ones.
  ///
  /// Every one of these is a sentence with a value embedded in it, like
  /// "Thickness meets the required 125.0 mm" or "Column C1-G1". A plain key
  /// cannot translate them, because the number and the word around it have to
  /// agree: they need a key and its values, the way the engine hands a verdict.
  const stillDirect = <String, int>{
    // The two drawing titles ("Column C1-G1", "450 mm, 8T16, ..."): these are
    // words on the figure itself, and the drawings do not change.
    'lib/report/column_drawing_pdf.dart': 2,
    // The cover's verdict count: the word comes from the engine's own verdict,
    // and it still needs a key with its values.
    'lib/report/set_pdf.dart': 1,
  };

  test('no writer sets a literal without the shell', () {
    final found = <String, int>{};
    final where = <String>[];
    for (final f in files) {
      // The shell is where translation lives: its own literals are the title
      // block's interpolated lines, and they call _s on every word they print.
      if (f.path.endsWith('report_shell.dart')) continue;
      final text = f.readAsStringSync();
      for (final m in RegExp(r"pw\.Text\(\s*'").allMatches(text)) {
        found[f.path] = (found[f.path] ?? 0) + 1;
        final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
        where.add('${f.path}:$line');
      }
    }
    for (final entry in found.entries) {
      final allowed = stillDirect[entry.key] ?? 0;
      expect(
        entry.value,
        lessThanOrEqualTo(allowed),
        reason:
            '${entry.key} sets ${entry.value} literal pw.Text, allowed '
            '$allowed. Use ReportShell.say(lang, text) so the sheet can '
            'translate it. Sites: '
            '${where.where((w) => w.startsWith(entry.key)).join(", ")}',
      );
    }
    for (final entry in stillDirect.entries) {
      expect(
        found[entry.key] ?? 0,
        entry.value,
        reason:
            '${entry.key} no longer has ${entry.value} literal pw.Text: lower '
            'its number in stillDirect, or delete the entry at zero.',
      );
    }
  });

  test('no writer carries its own row builder', () {
    final bad = <String>[];
    for (final f in files) {
      if (f.path.endsWith('report_shell.dart')) continue;
      final text = f.readAsStringSync();
      for (final m in RegExp(
        r'\b(?:pw\.Widget|Widget)\s+_?row\s*\(',
      ).allMatches(text)) {
        // A builder that does nothing but hand the row to the shell is the
        // shell's row with a shorter name at the call site, and is allowed.
        final end = m.start + 400;
        final body = text.substring(
          m.start,
          end < text.length ? end : text.length,
        );
        if (body.contains('ReportShell.row(') ||
            body.contains('ReportShell.cells(')) {
          continue;
        }
        final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
        bad.add('${f.path}:$line');
      }
    }
    expect(
      bad,
      isEmpty,
      reason:
          'a private row builder is set by hand and stays in English: use '
          'ReportShell.row or ReportShell.cells. Found at ${bad.join(", ")}',
    );
  });

  test('no report flows onto a second page', () {
    final bad = <String>[];
    for (final f in files) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r'\bMultiPage\b').allMatches(text)) {
        final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
        bad.add('${f.path}:$line');
      }
    }
    expect(
      bad,
      isEmpty,
      reason:
          'a MultiPage lets a sheet run onto a second page, and then sheet N '
          'is not page N in both languages. Found at ${bad.join(", ")}',
    );
  });
}
