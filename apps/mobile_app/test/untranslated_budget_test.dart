import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The budget guard: every display literal that never reaches the dictionary,
// counted per file, held to a number that may only go down.
//
// The rule the count means lives in tool/untranslated_scan.py, next to the
// tool, so the number means the same thing next month: a display literal is a
// string set on a widget - Text(), SectionLabel(), or a label/title/note/
// source/state/unit parameter - that is not already inside tr(), trf(), docTr()
// or docTrSentence(). A lone word counts only when it is written like one, so
// mm, kN/m2, fcu and deg - the same in both languages - do not inflate it.
//
// Two columns, because they fail differently: English on an Arabic screen, and
// Arabic chosen by the code, which an English screen prints and the glossary
// cannot reach.
//
// The baseline in tool/untranslated_budget.json is committed data. A file that
// is not in it starts at zero, so a new screen cannot arrive with a hundred
// English lines and a fresh baseline, and a rise fails naming the file and both
// counts rather than a total.
//
// This sees literals only. A string an engine or a `static const` builds never
// appears here at all - test/arabic_screens_test.dart is the guard for that
// class - and neither guard sees the other's.
void main() {
  test('no file prints more untranslated text than its budget allows', () {
    final python = Process.runSync('python3', [
      'tool/untranslated_scan.py',
      '--check',
      'tool/untranslated_budget.json',
    ]);
    expect(
      python.exitCode,
      0,
      reason: '${python.stdout}${python.stderr}',
    );
  }, skip: Process.runSync('python3', ['--version']).exitCode == 0
      ? false
      : 'python3 is not on this machine');
}
