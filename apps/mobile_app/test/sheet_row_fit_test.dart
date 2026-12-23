import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A row on a sheet holds a caption and a value. It does not hold a sentence.
//
// SheetFixed lays its label, its value and its note out in one Row: the label
// gets what is left, the value and the note take the rest. That works while the
// caption is two or three words. With a sentence for a caption the label wraps,
// the note is pushed into the value, and the three are drawn on top of each
// other - which is what happened on the load chain's "Where the load stops":
// "Every element that takes a load hands it on", "no cut" and "each edge has a
// next one" all on one line, unreadable.
//
// So a SheetFixed label is three words or fewer. Anything longer is a sentence,
// and a sentence belongs under the row (SheetValue's source), where it has the
// whole width. This test reads the sources and fails on the next one before it
// reaches a screen.

/// Every SheetFixed call in the app, with the label it was given.
Iterable<({String file, String label})> fixedRows() sync* {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));
  final call = RegExp(r'SheetFixed\((.*?)\n\s*\)', dotAll: true);
  final label = RegExp(r"label:\s*'([^']*)'");
  for (final f in files) {
    final text = f.readAsStringSync();
    for (final m in call.allMatches(text)) {
      final l = label.firstMatch(m.group(1) ?? '');
      if (l != null) yield (file: f.path, label: l.group(1)!);
    }
  }
}

void main() {
  test('no sheet row carries a sentence where its caption goes', () {
    final offenders = [
      for (final r in fixedRows())
        if (r.label.trim().split(RegExp(r'\s+')).length > 3) r,
    ];
    expect(
      offenders,
      isEmpty,
      reason:
          'a caption of more than three words wraps into the value and the '
          'note beside it. Move it to the row\'s source, or shorten it:\n'
          '${offenders.map((r) => '${r.file}: "${r.label}"').join('\n')}',
    );
  });

  test('the scan sees the rows it is guarding', () {
    // A scan that silently matches nothing would pass this file for the wrong
    // reason: the app has sheet rows with fixed values on every screen.
    expect(fixedRows(), isNotEmpty);
  });
}
