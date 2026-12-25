import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/doc_l10n.dart';

// The report title is the line the client reads first.
//
// It is a sentence like every other on the sheet, and it used to be built by
// concatenation with the project name and printed as it was: an Arabic report
// opened with "Footings — Acme Tower" in English. These tests hold both ends:
// the writer translates the member name, and the page draws the translated
// sentence instead of the raw field.

final _title = RegExp(r"""(title|subtitle):\s*'((?:[^'\\]|\\.)*)'""");
final _word = RegExp(r'[A-Za-z]{2,}');

void main() {
  test(
    'every title that carries the project name has Arabic for its own words',
    () {
      // The title is translated at one end or the other: a writer may pass its
      // member name through docTr, or the page translates the whole sentence
      // when it draws it (the third test below holds that end). What neither
      // end can fix is a title whose words are not in the dictionary at all -
      // docTrSentence returns its input when it has no entry, so a missing key
      // is an English title on an Arabic sheet with nothing to report it.
      final bad = <String>[];
      for (final f in Directory(
        'lib/report',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final src = f.readAsStringSync();
        for (final m in _title.allMatches(src)) {
          final body = m.group(2)!;
          if (!body.contains(r'$projectName')) continue;
          // What is left once the values are taken out: a member name, or
          // nothing at all when the title is only a mark and the project name.
          final words = body
              .replaceAll(RegExp(r'\$\{[^}]*\}'), ' ')
              .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), ' ')
              .replaceAll('—', ' ')
              .trim();
          if (!_word.hasMatch(words)) continue;
          if (docArabicOf(words) == null) {
            bad.add('${f.path}: "$words"');
          }
        }
      }
      expect(
        bad,
        isEmpty,
        reason:
            'a title printed in English on an Arabic sheet:\n'
            '${bad.join('\n')}',
      );
    },
  );

  test('the member names those titles ask for are in the dictionary', () {
    for (final w in [
      'Footings',
      'Column',
      'Beam',
      'Combined footing',
      'Pile cap',
      'Foundation and piles',
      'Bill of quantities',
      'Inputs and loads',
      'Sections and bars',
      'Stair',
    ]) {
      expect(
        docArabicOf(w),
        isNotNull,
        reason:
            '"$w" is a title the sheet prints and the dictionary has no '
            'Arabic for it',
      );
    }
  });

  test('the page draws the translated title, not the raw field', () {
    final src = File('lib/report/report_page.dart').readAsStringSync();
    expect(src, isNot(contains('Text(doc.title')));
    expect(src, isNot(contains('Text(doc.subtitle')));
    expect(src, contains('docTrSentence(lang, doc.title)'));
    expect(src, contains('docTrSentence(lang, doc.subtitle)'));
  });
}
