import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A column converged on the engine's own 25 mm cover is a column for another
// building. The app builds `ColumnsConfig` in a dozen places, and three of them
// - the 3D picture, the charts screen and the column schedule - were building
// it from the grades alone, so the section they drew and the section the column
// screen designed could be two different columns. The report set did the same.
//
// The list below is every place allowed to build one without a cover, and each
// line says why. It may only shrink: a new one fails here on the commit that
// adds it.

const Map<String, String> _allowed = {
  'lib/column_engine.dart':
      'the class itself and its two default parameters, which are the engine\'s '
      'own fallback for a caller that has no project',
  'lib/column_convergence.dart':
      'the convergence function\'s default parameter, same fallback',
  'lib/column_screen.dart':
      'the brace checklist, which reads the 6-4-2 conditions and designs no '
      'column',
};

void main() {
  test('every ColumnsConfig the app builds carries the project cover', () {
    final bad = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final rel = entity.path.replaceAll(r'\', '/');
      if (_allowed.containsKey(rel)) continue;
      final lines = entity.readAsStringSync().split('\n');
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, ')) continue;
        // The call, not the line: a config is written over several lines and
        // the cover can be on any of them.
        final window = lines.skip(i).take(16).join('\n');
        if (!window.contains('coverMm:')) bad.add('$rel:${i + 1}');
      }
    }
    expect(
      bad,
      isEmpty,
      reason:
          'these build a column config without the project cover: '
          '${bad.join(', ')}',
    );
  });

  test('the exception list still names files that are there', () {
    for (final rel in _allowed.keys) {
      expect(File(rel).existsSync(), isTrue, reason: '$rel is gone');
    }
  });
}
