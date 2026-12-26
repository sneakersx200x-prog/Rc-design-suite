import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The proofread pass (324c1add) took the harakat out of the Arabic interface so
// that no word is spelled two ways. A test that still asserts the marked form
// then fails on a screen that is right - which is how five expectations went
// red without anyone naming them: تقريباً, قدرة التحمّل, كافٍ, برّه, سُدس.
//
// So this is a rule, not a list: a marked Arabic word a test expects, and the
// interface does not print in that spelling, is stale by construction. Only
// the arguments of `expect` count - a test's own name is prose, not a value.

/// Marked words a test asserts on purpose that the interface does not print.
const Map<String, String> kNotInTheInterface = {};

final _harakat = RegExp('[\u064B-\u0652\u0670]');
final _markWord = RegExp('[^\u0600-\u06FF\u064B-\u0652\u0670]');

/// Every line of lib that is not a comment, joined.
///
/// Arabic in lib lives in strings and in comments, and a comment is not
/// something the app prints, so a word found only in a comment is not a word
/// the screen says.
String _printed() {
  final out = StringBuffer();
  for (final f
      in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
    for (final line in f.readAsStringSync().split('\n')) {
      final t = line.trimLeft();
      if (t.startsWith('//') || t.startsWith('/*') || t.startsWith('*')) {
        continue;
      }
      out.writeln(line);
    }
  }
  return out.toString();
}

/// The string literals inside every `expect(` of one Dart source.
/// The helpers that take an Arabic string as data rather than as something the
/// interface must print: a plural checker is handed the wrong form on purpose,
/// a spacing checker is handed a line with a doubled space, and a normaliser is
/// handed a marked word to prove it strips the marks. A literal passed to one of
/// these is not an interface string, and demanding the interface print it would
/// be asking the app to print the misspelling the helper exists to reject.
const Set<String> _dataHelpers = {'wrongPlural', 'doubleSpace', 'normalize'};

/// True when the literal starting at [quote] is an argument to one of
/// [_dataHelpers], found by walking back from the quote to the nearest call.
bool _isHelperArgument(String source, int quote) {
  var i = quote - 1;
  while (i >= 0 && (source[i] == ' ' || source[i] == '(')) {
    i--;
  }
  for (final h in _dataHelpers) {
    if (i + 1 >= h.length && source.substring(i + 1 - h.length, i + 1) == h) {
      return true;
    }
  }
  return false;
}

Iterable<String> _expectedLiterals(String source) sync* {
  const word = 'expect(';
  for (var i = 0; i < source.length; i++) {
    if (!source.startsWith(word, i)) continue;
    if (i > 0 && RegExp(r'[A-Za-z0-9_]').hasMatch(source[i - 1])) continue;
    var depth = 0;
    for (var j = i + word.length - 1; j < source.length; j++) {
      final c = source[j];
      if (c == "'" || c == '"') {
        final start = j + 1;
        if (_isHelperArgument(source, j)) {
          // skip this literal: it is data for a harakat helper, not a string
          var k2 = start;
          while (k2 < source.length && source[k2] != c && source[k2] != '\n') {
            if (source[k2] == r'\') k2++;
            k2++;
          }
          j = k2;
          continue;
        }
        var k = start;
        while (k < source.length && source[k] != c && source[k] != '\n') {
          if (source[k] == r'\') k++;
          k++;
        }
        yield source.substring(start, k);
        j = k;
        continue;
      }
      if (c == '(') depth++;
      if (c == ')') {
        depth--;
        if (depth == 0) break;
      }
    }
    i += word.length;
  }
}

void main() {
  test('no test expects an Arabic form the interface does not print', () {
    final text = _printed();
    final stale = <String>[];
    for (final f
        in Directory('test')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      for (final s in _expectedLiterals(f.readAsStringSync())) {
        if (!_harakat.hasMatch(s)) continue;
        // Whole string first: that is the exact spelling the screen prints.
        if (!s.contains(r'$') && !s.contains(RegExp(r'[0-9]'))) {
          if (kNotInTheInterface.containsKey(s)) continue;
          if (!text.contains(s)) stale.add('${f.path}: $s');
          continue;
        }
        // A line the screen composes around a number or a name: the marked
        // words are the ones that have to be printed.
        for (final w in s.split(_markWord)) {
          if (w.isEmpty || !_harakat.hasMatch(w)) continue;
          if (kNotInTheInterface.containsKey(w)) continue;
          if (!text.contains(w)) stale.add('${f.path}: $w');
        }
      }
    }
    expect(
      stale.toSet(),
      isEmpty,
      reason:
          'these words carry a harakat the interface does not print, so the '
          'expectation is the stale side: ${stale.toSet().join(' | ')}',
    );
  });
}
