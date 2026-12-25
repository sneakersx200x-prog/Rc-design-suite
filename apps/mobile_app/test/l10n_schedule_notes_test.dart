import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules_screen.dart';

import 'schedule_materials_fixture.dart';

import 'package:astruct/l10n.dart';
import 'package:astruct/app_state.dart';

// The schedule page is bilingual, and its notes are passed to tr() as values
// rather than as literals, so l10n_keys_test cannot see them: that test scans
// source for tr('...') calls, and a note held in a list is invisible to it.
//
// This walks the page's own element list - the same builders the page uses -
// and asserts that every sentence it can print is a key in the Arabic
// dictionary. Without it the Arabic page carries English paragraphs, which is
// exactly what happened to the slab and footing notes.

void main() {
  // The page under test is the Arabic page, so the test has to be reading it:
  // the fixture builds a project with no language, and `isArabic` reads the
  // project, so without this the walk compares English sentences against the
  // Arabic dictionary and the result says nothing about what a reader sees.
  setUp(() {
    projectWithMaterials();
    AppState.instance.project!.setValue('app', 'language', 'ar');
  });

  test('every sentence the schedule page can print has an Arabic key', () {
    String norm(String s) => s
        .replaceAll('\u2068', '')
        .replaceAll('\u2069', '')
        .replaceAll(RegExp(r'\{[0-9]+\}'), '#')
        .replaceAll(RegExp(r'[\u0660-\u0669\d]+(?:\.\d+)?'), '#');
    final keys = translations.keys.map(norm).toSet();
    final missing = <String>{};
    void check(String s, String where) {
      if (s.trim().length < 40) return;
      if (s.contains(r'$')) return;
      if (s.contains('\u2068')) return;
      // A sentence with no Latin letter left is already in Arabic: it was
      // translated at its print site, and there is no key for it to match.
      // Without this the walk reports an Arabic sentence as missing the moment
      // someone translates it, which is the opposite of what it is for.
      if (!RegExp(r'[A-Za-z]').hasMatch(s)) return;
      if (!keys.contains(norm(s))) missing.add(s);
    }

    final elements = scheduleElementsForTest();
    expect(elements, isNotEmpty);
    for (final e in elements) {
      check(e.basis, '${e.code} basis');
      for (final n in e.notes) {
        check(n, '${e.code} note');
      }
      for (final r in e.rows) {
        check(r.cannotCount, '${r.mark} why-not');
      }
    }
    // ignore: avoid_print
    print('checked ${elements.length} elements, ${missing.length} missing');
    expect(missing, isEmpty);
  });
}
