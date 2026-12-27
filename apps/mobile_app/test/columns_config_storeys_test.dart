// Every config the app builds for a column design carries the model's storeys.
//
// ColumnsConfig defaults nFloors to 5. Five call sites built one by hand with
// the grades and the cover and nothing else, so a two-storey building designed
// through the footings or the schedules was cut into two groups over storeys the
// analysis never solved - and every column of it refused, with no reason said.
//
// The guard is a source scan: a ColumnsConfig built in lib/ must state nFloors.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no hand-built ColumnsConfig leaves the storey count at its default',
      () {
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      var i = 0;
      while ((i = src.indexOf('ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, ', i)) >= 0) {
        // The engine's own declaration and its copy helper are not call sites.
        final before = src.substring(0, i);
        final isDecl =
            before.endsWith('const ') ||
            before.endsWith('return ') && f.path.endsWith('column_engine.dart');
        if (isDecl) {
          i += 1;
          continue;
        }
        // The config's own body: up to the matching close paren.
        var depth = 0;
        var j = i + 'ColumnsConfig'.length;
        for (; j < src.length; j++) {
          if (src[j] == '(') depth++;
          if (src[j] == ')') {
            depth--;
            if (depth == 0) break;
          }
        }
        final body = src.substring(i, j);
        if (!body.contains('nFloors')) {
          final line = '\n'.allMatches(src.substring(0, i)).length + 1;
          offenders.add('${f.path}:$line');
        }
        i = j;
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'these build a ColumnsConfig without nFloors, so it carries the '
          'engine\'s five storeys: ${offenders.join(", ")}',
    );
  });
}
