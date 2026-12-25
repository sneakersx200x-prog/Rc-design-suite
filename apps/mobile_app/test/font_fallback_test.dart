// Every place lib/ names a font family must carry the Arabic fallback.
//
// The bug this guards against was real and quiet: SheetValue's note line set
// fontFamily: 'Manrope' without fontFamilyFallback, so the moment Arabic text
// reached that line it rendered as empty boxes - and the labels beside it, which
// did carry the fallback, looked fine. Nothing failed; the screen just lied.
//
// The check is textual because the styles are built in copyWith chains that no
// widget test can enumerate. A fontFamily with no fontFamilyFallback in its own
// parenthesis group is a failure, named by file and line.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every fontFamily in lib carries the Arabic fallback', () {
    final offenders = <String>[];
    final files =
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final src = file.readAsStringSync();
      for (final m in RegExp('fontFamily:').allMatches(src)) {
        final i = m.start;
        var depth = 0;
        var j = i;
        while (j >= 0) {
          final c = src[j];
          if (c == ')') {
            depth++;
          } else if (c == '(') {
            if (depth == 0) break;
            depth--;
          }
          j--;
        }
        if (j < 0) continue;
        depth = 0;
        var k = j;
        while (k < src.length) {
          final c = src[k];
          if (c == '(') {
            depth++;
          } else if (c == ')') {
            depth--;
            if (depth == 0) break;
          }
          k++;
        }
        final group = src.substring(j, k + 1);
        if (!group.contains('fontFamilyFallback')) {
          final line = '\n'.allMatches(src.substring(0, i)).length + 1;
          offenders.add('${file.path}:$line');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'fontFamily with no fontFamilyFallback (Arabic renders as '
          'boxes): ${offenders.join(', ')}',
    );
  });
}
