// One palette, and it stays one.
//
// The app had two colour definitions in `lib/design/`: `Palette` in
// `design/system/tokens.dart` with its own blues, and `SheetPalette` in
// `design/tokens.dart`. Twenty-one files painted themselves from the first and
// sixty-four from the second, so two screens could describe the same state in
// two different colours - the same defect `levels.dart` had with two sources
// for one number.
//
// The fix is one expression (`Palette.of` returns the sheet palette through its
// own `asPalette`), and this test is the guard that keeps a third definition
// from arriving later. It does not demand zero colours: the palette legitimately
// holds dozens of values. It demands that the set cannot grow without someone
// writing the value down here, in `test/palette_values.txt`, in the same commit.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no colour value enters lib/design/ without being listed', () {
    final listed = File('test/palette_values.txt')
        .readAsLinesSync()
        .map((l) => l.trim().toUpperCase())
        .where((l) => l.isNotEmpty)
        .toSet();

    final found = <String>{};
    final files = Directory('lib/design')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    final pattern = RegExp(r'Color\(0x([0-9A-Fa-f]{8})\)');
    for (final f in files) {
      for (final m in pattern.allMatches(f.readAsStringSync())) {
        found.add(m.group(1)!.toUpperCase());
      }
    }

    final unlisted = found.difference(listed).toList()..sort();
    expect(
      unlisted,
      isEmpty,
      reason:
          'These colour values are new. If the value is meant to be in the '
          'palette, add it to test/palette_values.txt in this commit. If it is '
          'a second definition of a colour the palette already has, use the '
          'palette instead: ${unlisted.join(", ")}',
    );
  });
}
