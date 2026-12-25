// The guard for the beam rows: every call to scheduleForModel in the app hands
// it the grades the beams are designed on.
//
// Without them the line design falls back to the project's materials, and a
// project whose grades live in the slab settings got no beam row at all - seven
// beams drawn with their steel on the sheets and the bill printing 0.0 kg of
// beam steel. Tests may still call it with no grades, because the empty path is
// a behaviour worth holding; the app may not.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every scheduleForModel call under lib/ passes the grades', () {
    final offenders = <String>[];
    final call = RegExp(r'scheduleForModel\(');
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        // The declaration is not a call.
        .where((f) => !f.path.endsWith('schedule_engine.dart'))) {
      final src = f.readAsStringSync();
      for (final m in call.allMatches(src)) {
        // The call's own arguments: from the open bracket to its match.
        var depth = 0;
        var end = m.end - 1;
        for (var i = m.end - 1; i < src.length; i++) {
          final c = src[i];
          if (c == '(') depth++;
          if (c == ')') {
            depth--;
            if (depth == 0) {
              end = i;
              break;
            }
          }
        }
        final args = src.substring(m.end, end);
        if (!args.contains('fcu:') || !args.contains('fy:')) {
          final lineNo = src.substring(0, m.start).split('\n').length;
          offenders.add('${f.path}:$lineNo');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these call scheduleForModel without fcu/fy, so the schedule designs '
          'no beam row: ${offenders.join(', ')}',
    );
  });
}
