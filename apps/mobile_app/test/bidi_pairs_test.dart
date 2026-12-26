// Every isolate the app opens, it closes.
//
// A Latin symbol inside an Arabic line - a unit, a clause number, a mark, a
// key name - reorders under the bidi algorithm unless it is wrapped in an
// isolate: U+2066 (LRI), U+2067 (RLI) or U+2068 (FSI) before it and U+2069
// (PDI) after it. The app's convention is stated in l10n.dart: a number, a
// unit, a clause or a path is isolated, a word is translated.
//
// A missing PDI is not a small thing. The isolate runs to the end of the
// paragraph, so one forgotten closer reorders the rest of the note: the
// sentence after it starts at the wrong end. And the defect is invisible in
// the source, because the characters have no glyph.
//
// So: walk every source file, keep a depth, and refuse a closer with nothing
// open and a file that ends with something open. This is the cheapest possible
// reading of the rule and the one that catches the mistake that actually
// happens, which is a hand edit that added an opener and forgot the closer.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _lri = '\u2066';
const _rli = '\u2067';
const _fsi = '\u2068';
const _pdi = '\u2069';

const _openers = {_lri, _rli, _fsi};

/// The line number of every isolate fault in [source], each with the reason.
List<String> faults(String source) {
  final out = <String>[];
  var depth = 0;
  var line = 1;
  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (c == '\n') {
      line++;
      continue;
    }
    if (_openers.contains(c)) {
      depth++;
      // An empty isolate - opener immediately followed by a closer - wraps
      // nothing and is a sign the two were typed as a pair without the run.
      if (i + 1 < source.length && source[i + 1] == _pdi) {
        out.add('line $line: an empty isolate');
      }
      continue;
    }
    if (c == _pdi) {
      depth--;
      if (depth < 0) {
        out.add('line $line: a PDI with nothing open');
        depth = 0;
      }
    }
  }
  if (depth > 0) out.add('$depth isolate(s) left open at the end of the file');
  return out;
}

void main() {
  test('every isolate in the app is closed, in the file that opens it', () {
    final bad = <String>[];
    var scanned = 0;
    var isolated = 0;
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      scanned++;
      final source = entity.readAsStringSync();
      isolated += _openers
          .map((o) => o.allMatches(source).length)
          .fold(0, (a, b) => a + b);
      for (final f in faults(source)) {
        bad.add('${entity.path}: $f');
      }
    }
    // The guard has to have read something, or its green means nothing.
    expect(scanned, greaterThan(200), reason: 'only $scanned files scanned');
    expect(
      isolated,
      greaterThan(0),
      reason: 'no isolate found at all: the scan is not reading what it thinks',
    );
    expect(
      bad,
      isEmpty,
      reason:
          '${bad.length} isolate faults. An isolate that is never closed runs '
          'to the end of the paragraph and reorders every line after it:\n'
          '${bad.join("\n  ")}',
    );
  });

  test('the scanner fails for its own reason', () {
    // A guard that cannot fail is not a guard. Each of these is the defect the
    // test exists for, written by hand, and each has to come back a fault.
    expect(faults('a ${_lri}6-6${_pdi} b'), isEmpty);
    expect(faults('a ${_lri}6-6 b'), isNotEmpty);
    expect(faults('a 6-6${_pdi} b'), isNotEmpty);
    expect(faults('a ${_lri}${_pdi} b'), isNotEmpty);
    expect(faults('a ${_fsi}${_rli} x${_pdi}${_pdi} b'), isEmpty);
  });
}
