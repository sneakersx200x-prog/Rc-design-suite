import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'full_project_fixture.dart';

// A screen's header word and the counts on its page must be the same verdict.
//
// Every screen that counts a family prints the word from FamilyVerdict, which is
// derived from the rows' own status sentences, so the header cannot say PASS
// while the page says REVIEW. This test holds that wiring in place: in a file
// that imports family_verdict.dart, every stateWord must be read off a
// FamilyVerdict, never typed in as a literal.

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  test('a screen that counts a family takes its header word from the family', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains('family_verdict.dart'))
        .toList();
    expect(files, isNotEmpty, reason: 'the family verdict is used by a screen');

    for (final f in files) {
      final source = f.readAsStringSync();
      final lines = source.split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('stateWord:')) continue;
        // The argument may run onto the next line; join two lines to read it.
        final arg = '${lines[i]} ${i + 1 < lines.length ? lines[i + 1] : ''}';
        // The word comes from the app's one vocabulary: either the family
        // verdict's own class name or ElementStatus, which reads that verdict.
        expect(
          arg.contains('FamilyVerdict') || arg.contains('ElementStatus'),
          isTrue,
          reason:
              '${f.path}:${i + 1} types the header word instead of taking it '
              'from FamilyVerdict or ElementStatus',
        );
      }
    }
  });
}
