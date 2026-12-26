// A project value read once and kept is the defect this round removed from five
// screens: change a number, come back, and the page is on the old one.
//
// The fix is one class, `ProjectRead`, and it only stays a fix if every screen
// uses it. This guard reads the source the way the l10n guard does: it walks
// lib/, finds a `late final` field holding the project's own building, and
// fails. The seventh screen written next week is the one this is for.
//
// It guards the model on purpose, and not every `late` read of the project. A
// text field opened on a project value is an editor's draft - the field is his
// from the moment it opens, and re-reading it would overwrite what he is typing
// - and there are sixteen of those in the layout screen alone. The model is
// different: nothing edits it in place, and a screen holding it is a screen
// printing a building that is no longer his.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no screen keeps the project\'s model in a late final field', () {
    final offenders = <String>[];
    for (final f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      for (final m in RegExp(
        r'\blate\s+final\s+[^;]{0,160}?=\s*[^;]{0,160}?'
        r'AppState\.instance\.model\b',
        dotAll: true,
      ).allMatches(src)) {
        final start = src.lastIndexOf('\n', m.start) + 1;
        final end = src.indexOf('\n', m.start);
        final text = src.substring(start, end < 0 ? src.length : end);
        // A sentence that names the pattern is not the pattern.
        if (text.trimLeft().startsWith('//')) continue;
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        offenders.add('${f.path}:$line');
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'These hold the project\'s model from construction and keep it. Read '
          'it through ProjectRead (lib/project_reads.dart) so a change reaches '
          'the screen:\n${offenders.join('\n')}',
    );
  });
}
