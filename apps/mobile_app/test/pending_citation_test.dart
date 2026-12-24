import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Two guards, both about a citation that reads as authority.
//
// The first: a search for a clause number must be tried on a clause that is
// correct and looks similar. The fire clauses of chapter two are written
// 2-4-4-3-2-1; a bare search for '4-4-3' finds them and forbids a page that
// exists. The guard has to pass over them.
//
// The second: a citation whose sub-clause is unconfirmed has to say so in the
// file that carries it, or it reads as read off the page. The equation number
// and the page are confirmed; which sub-clause owns Eq 4-82 is not.

void main() {
  test('the dead-clause guard does not fire on a chapter-two clause', () {
    final pattern = RegExp(r'(?<![0-9-])4-4-\d[0-9-]*');
    // Chapter two's fire clauses contain 4-4-3 and are not chapter four's.
    expect(pattern.hasMatch('cl 2-4-4-3-2-1, Table 2-25'), isFalse);
    expect(pattern.hasMatch('cl 2-4-4-3-2-2, 2 h'), isFalse);
    expect(pattern.hasMatch('2-4-4-3-2-5 p.2-40'), isFalse);
    // And a real dead citation still fires, in each shape it was written.
    expect(pattern.hasMatch('cl. 4-4-1-3 (p. 4-64)'), isTrue);
    expect(pattern.hasMatch('cl. 4-4-1-(d) sends'), isTrue);
    expect(pattern.hasMatch('Table (4-10) of cl. 4-4-1-3'), isTrue);
  });

  test('Eq 4-82 is cited where the print has it', () {
    // The survey of the print: [4-82] is cl. 4-3-1-3-2, p. 4-66, and the
    // allowable limits are cl. 4-3-1-3-4, p. 4-63. The two numbers sit beside
    // each other and differ in one digit, so a file that swaps them reads as
    // authority and carries none. The sub-clause was written 4-3-1-5-2 here
    // until the register was read: that number is not in the print, and the
    // replacement is recorded in /workspace/citation-verification.md.
    for (final name in ['slab_thickness_path.dart', 'slab_deflection.dart']) {
      final text = File('lib/$name').readAsStringSync();
      expect(text, contains('4-3-1-3-2'), reason: '$name cites Eq 4-82');
      expect(
        text.contains('4-3-1-5-2'),
        isFalse,
        reason: '$name cites a sub-clause the print does not carry',
      );
      expect(
        text.contains('PENDING'),
        isFalse,
        reason: '$name still carries a pending note the survey has settled',
      );
    }
    expect(
      File('lib/slab_deflection.dart').readAsStringSync(),
      contains('4-3-1-3-4'),
      reason: 'the allowable limits are cl. 4-3-1-3-4, p. 4-63',
    );
  });
}
