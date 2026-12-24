// Every drawing the app carries is used by something.
//
// Eleven painters once sat in lib/painters.dart taking no field at all, drawing
// every footing the same picture, and nothing called any of them. A drawing that
// nothing draws is not neutral: the next screen that needs a footing reaches for
// the name it finds and prints a picture of nothing. This test reads the source
// and fails when a painter or a drawing class has no user outside its own file.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The classes that draw, by the way they are declared.
final _drawingClass = RegExp(
  r'^class (\w*(Painter|Drawing|Sketch|View))\s+extends\s+(?!State)',
  multiLine: true,
);

void main() {
  test('no drawing class is declared and never used', () {
    // lib and test together: a painter a report test draws is used, and a
    // painter used by a widget in its own file appears there more than once.
    final files = [
      ...Directory('lib').listSync(recursive: true),
      ...Directory('test').listSync(recursive: true),
    ].whereType<File>().where((f) => f.path.endsWith('.dart')).toList();
    final source = <String, String>{
      for (final f in files) f.path: f.readAsStringSync(),
    };

    final orphans = <String>[];
    for (final entry in source.entries) {
      for (final m in _drawingClass.allMatches(entry.value)) {
        final name = m.group(1)!;
        if (name.startsWith('_')) continue; // private to its file by design
        final pattern = RegExp('\\b$name\\b');
        var mentions = 0;
        for (final other in source.entries) {
          mentions += pattern.allMatches(other.value).length;
        }
        // One mention is the declaration alone: nothing constructs it, names it
        // in a type, or draws it.
        if (mentions <= 1) orphans.add('$name (${entry.key})');
      }
    }
    expect(
      orphans,
      isEmpty,
      reason:
          'these draw and nothing draws them: ${orphans.join(', ')}. '
          'Give each one a screen or delete it.',
    );
  });
}
