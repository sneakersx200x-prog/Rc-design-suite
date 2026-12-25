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
    'a report title that carries the project name translates its own words',
    () {
      final bad = <String>[];
      for (final f in Directory(
        'lib/report',
      ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final src = f.readAsStringSync();
        for (final m in _title.allMatches(src)) {
          final body = m.group(2)!;
          if (!body.contains(r'$projectName')) continue;
          // A title that is nothing but a mark and the project name has no word
          // to translate: '$member — $projectName'.
          final words = _word
              .allMatches(body.replaceAll(r'$projectName', ''))
              .map((w) => w.group(0)!)
              .where((w) => w != 'member' && w != 'title')
              .toList();
          if (words.isEmpty) continue;
          if (body.contains('docTr(')) continue;
          bad.add('${f.path}: ${m.group(0)}');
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
