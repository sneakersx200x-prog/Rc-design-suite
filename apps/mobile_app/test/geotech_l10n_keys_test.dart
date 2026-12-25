import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Every string the geotech screen asks l10n for must have an Arabic entry.
//
// tr() returns the key when it has no translation, so a missing entry is not a
// crash - it is English printed in the middle of the Arabic sheet, which is the
// defect this pass exists to remove. It found four: the no-borehole refusal,
// the "layers the capacity is computed on" sentence, the engineering-origin
// line, and the no-layer card title.
//
// The scan is a small reader rather than a regex: a key is written as several
// adjacent literals when it is long, and a regex that joins them has to be
// escaped past the point of being readable.

bool _ident(String c) {
  final u = c.codeUnitAt(0);
  return (u >= 65 && u <= 90) ||
      (u >= 97 && u <= 122) ||
      u == 95 ||
      (u >= 48 && u <= 57);
}

/// The keys `tr(...)` and `trf(...)` are called with in [source].
Set<String> keysAskedBy(String source) {
  final keys = <String>{};
  for (var i = 0; i < source.length; i++) {
    final isTrf = source.startsWith('trf(', i);
    if (!isTrf && !source.startsWith('tr(', i)) continue;
    if (i > 0 && _ident(source[i - 1])) continue; // _ltr( is not tr(
    var j = i + (isTrf ? 4 : 3);
    final buf = StringBuffer();
    var found = false;
    while (j < source.length) {
      while (j < source.length && ' \n\t\r'.contains(source[j])) {
        j++;
      }
      if (j >= source.length) break;
      final q = source[j];
      if (q != "'" && q != '"') break;
      j++;
      while (j < source.length && source[j] != q) {
        if (source[j] == r'\' && j + 1 < source.length) {
          buf.write(source[j + 1]);
          j += 2;
        } else {
          buf.write(source[j]);
          j++;
        }
      }
      j++;
      found = true;
    }
    if (found && buf.isNotEmpty) keys.add(buf.toString());
  }
  return keys;
}

/// The keys the Arabic map carries: a line that opens with a quoted key and a
/// colon at the map's own indentation.
Set<String> keysInArabicMap(String l10n) {
  const marker = 'const Map<String, String> _ar = {';
  final start = l10n.indexOf(marker);
  expect(start, greaterThan(-1), reason: 'the Arabic map is not where it was');
  final body = l10n.substring(start + marker.length);
  final keys = <String>{};
  for (final line in body.split('\n')) {
    final trimmed = line.trimLeft();
    if (trimmed.length < 3) continue;
    final q = trimmed[0];
    if (q != "'" && q != '"') continue;
    var k = 1;
    final buf = StringBuffer();
    while (k < trimmed.length && trimmed[k] != q) {
      if (trimmed[k] == r'\' && k + 1 < trimmed.length) {
        buf.write(trimmed[k + 1]);
        k += 2;
      } else {
        buf.write(trimmed[k]);
        k++;
      }
    }
    if (k + 1 < trimmed.length && trimmed[k + 1] == ':')
      keys.add(buf.toString());
  }
  return keys;
}

void main() {
  test('every string the geotech screen asks for is in the Arabic map', () {
    final asked = keysAskedBy(
      File('lib/geotech_screen.dart').readAsStringSync(),
    );
    final have = keysInArabicMap(File('lib/l10n.dart').readAsStringSync());
    expect(asked, isNotEmpty, reason: 'the scan found no tr() calls at all');
    expect(have.length, greaterThan(100), reason: 'the Arabic map looks empty');
    final missing = asked.where((k) => !have.contains(k)).toList()..sort();
    expect(
      missing,
      isEmpty,
      reason:
          'tr() with no Arabic entry prints English in the Arabic sheet:\n'
          '${missing.join('\n')}',
    );
  });

  test('the scan picks up a plain key, a placeholder key, and a split key', () {
    final asked = keysAskedBy(
      File('lib/geotech_screen.dart').readAsStringSync(),
    );
    expect(asked, contains('No layer at the founding level'));
    expect(
      asked.any((k) => k.contains('{0}')),
      isTrue,
      reason: 'the trf() keys with placeholders were not picked up',
    );
    expect(
      asked.any((k) => k.startsWith('The layers the capacity')),
      isTrue,
      reason: 'a key split over three literals was not joined',
    );
  });
}
