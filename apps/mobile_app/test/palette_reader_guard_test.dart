// One reader of the palette, and this is what keeps it that way.
//
// The white theme did not switch over the whole app because the palette was a
// process-wide global whose value depended on when it was read. That global is
// gone, and this test is the guard that stops it coming back: it reads the
// source of every file under lib/ and fails on the shapes that would put a
// second reader back in the tree.
//
// It is deliberately mechanical - no judgement, no allow-list of "probably
// fine" - because a guard that argues is a guard people learn to ignore. Each
// failure names the file and the line, so a regression says where it is.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The two files allowed to name a concrete palette: the file that defines the
/// two palettes, and the app root that chooses between them once, from the
/// theme MaterialApp resolved.
const _mayNameAPalette = {'lib/design/tokens.dart', 'lib/main.dart'};

Iterable<File> _libSources() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  test('no file reads the palette from a global', () {
    final offenders = <String>[];
    for (final f in _libSources()) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (l.trimLeft().startsWith('//')) continue;
        for (final gone in ['Sheet.p', 'Sheet.follow', 'Sheet.inTree']) {
          if (l.contains(gone)) {
            offenders.add('${f.path}:${i + 1}  $gone');
          }
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'the palette has one reader, SheetPalette.of(context), and it reads '
          'the SheetScope above the widget. These lines go round it:\n'
          '${offenders.join('\n')}',
    );
  });

  test('no file names a concrete palette outside the two that may', () {
    final offenders = <String>[];
    for (final f in _libSources()) {
      if (_mayNameAPalette.contains(f.path)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (l.trimLeft().startsWith('//')) continue;
        if (l.contains('SheetPalette.dark') || l.contains('SheetPalette.light')) {
          offenders.add('${f.path}:${i + 1}  ${l.trim()}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'a widget takes the palette in force from the tree, never a named '
          'one: naming dark or light is how a screen ends up in the wrong '
          'theme when the reader switches.\n${offenders.join('\n')}',
    );
  });

  test('the type scales are read from the context, never as statics', () {
    final offenders = <String>[];
    for (final f in _libSources()) {
      if (f.path == 'lib/design/tokens.dart') continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        if (l.trimLeft().startsWith('//')) continue;
        for (final scale in ['MTypeSheet', 'MTypeOnNavy']) {
          var at = l.indexOf('$scale.');
          while (at >= 0) {
            final after = l.substring(at + scale.length + 1);
            if (!after.startsWith('of(')) {
              offenders.add('${f.path}:${i + 1}  ${l.trim()}');
              break;
            }
            at = l.indexOf('$scale.', at + scale.length + 1);
          }
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'the type scales carry the palette they are drawn in, so they are '
          'read as MTypeSheet.of(context).x, never as a static.\n'
          '${offenders.join('\n')}',
    );
  });
}
