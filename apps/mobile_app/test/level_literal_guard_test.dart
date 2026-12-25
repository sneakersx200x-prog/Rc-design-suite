// The guard for the levels: no painter prints a level it was not given.
//
// A level on a sheet comes from the project's survey through levels.dart. A
// string typed into a painter - '3.100 m', '-1.500 m (founding depth)', 'typical
// floor' - is a number with no source, and a sheet that prints one is a sheet
// claiming a survey nobody took. The one literal allowed is the sentence a
// sheet prints when the project holds no level.
//
// Repo-wide on purpose: every file under lib/ that draws, PDF or DXF, goes
// through this, so a new painter cannot be added with a level typed into it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no painter types a level into a sheet', () {
    // `levelNote: '<anything>'` and `levelLine: '<anything>'` where the
    // argument is a literal and not a name, a call or an interpolation.
    final literal = RegExp(
      r'''(levelNote|levelLine)\s*:\s*'([^']*)' ''',
      multiLine: true,
    );
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      // Comments describe levels; they do not print them.
      final src = f
          .readAsStringSync()
          .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
          .split('\n')
          .map((l) => l.trimLeft().startsWith('//') ? '' : l)
          .join('\n');
      for (final m in literal.allMatches(src)) {
        final text = m.group(2)!.trim();
        if (text == 'level not entered') continue;
        final lineNo = src.substring(0, m.start).split('\n').length;
        offenders.add('${f.path}:$lineNo "$text"');
      }
    }
    // The wider rule: a printed level is not only what is passed as
    // levelNote. A painter can print one through any variable - a note, a row,
    // a label - so any string literal under lib/ that reads as a level does
    // too: the word LEVEL followed by a number, or a signed metre value with
    // two or three decimals ('+12.000 m', '-1.500 m'). Sizes are unsigned
    // whole millimetres ('25 mm'), and a storey height is interpolated from
    // the model, never typed.
    final levelShaped = RegExp(
      r'''(['"])([^'"\n]*(?:LEVEL:?\s*[-+]?\d|(?:^|[\s(])[-+]\d+\.\d{2,3}\s*m\b|(?:^|[\s(])\d+\.\d{3}\s*m\b)[^'"\n]*)\1''',
    );
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('levels.dart'))) {
      final src = f.readAsStringSync();
      for (final m in levelShaped.allMatches(src)) {
        final text = m.group(2)!.trim();
        if (text == 'level not entered') continue;
        if (text.contains('\$')) continue; // built from the survey
        final lineNo = src.substring(0, m.start).split('\n').length;
        offenders.add('${f.path}:$lineNo "$text"');
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'these sheets print a level typed into the code instead of the '
          "project's survey: ${offenders.join(', ')}",
    );
  });
}
