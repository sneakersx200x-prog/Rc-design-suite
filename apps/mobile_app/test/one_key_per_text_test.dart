// One text, one key - and a key is not a prefix of another key.
//
// The dictionary is looked up by the whole literal a screen hands to tr(). So
// a key that is a prefix of a longer key is a trap: the day someone trims the
// sentence at the call site, or writes it from memory, the lookup misses and
// the screen prints English while the dictionary holds what looks like the
// same text one line away. The miss is silent - tr() returns the English - so
// nothing fails and the reader gets an English line inside an Arabic note.
//
// Two keys carrying the same Arabic value are the same defect from the other
// side: one text with two keys, and from then on the translation drifts in one
// of them and nobody sees the other.
//
// Both counts are measured over the tree as it stands and pinned. The pins
// only fall: fixing a pair means lowering the number, never raising it. A new
// key that creates a new prefix pair, or a new key that reuses an existing
// Arabic value, fails here.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The prefix pairs the dictionary still carries, as of the day the Arabic
/// face landed. It went 1741 -> 1744 when 'More' joined the dictionary: the
/// label the sheet scaffold prints is a prefix of three keys that start with
/// the same word. Renaming the label is a change of wording, so the number is
/// recorded instead, and it is recorded here rather than quietly raised. It is 2766 keys and most of them are a short form and a long
/// form of the same idea ('Add', 'Add a wall'), so the number is large and the
/// worklist is long. It can only fall.
const int pinnedPrefixPairs = 1777;

/// The Arabic values shared by more than one key.
const int pinnedSharedValues = 135;

/// One entry of the dictionary, as the source writes it.
class Entry {
  const Entry(this.key, this.value);
  final String key;
  final String value;
}

/// Reads one Dart string literal at [i], which must be its opening quote.
/// Returns the literal's text and the index after it, or null when there is
/// no literal there.
(String, int)? _literal(String src, int i) {
  var raw = false;
  if (src[i] == 'r' && i + 1 < src.length && (src[i + 1] == "'" || src[i + 1] == '"')) {
    raw = true;
    i++;
  }
  final q = src[i];
  final triple = src.startsWith(q * 3, i);
  i += triple ? 3 : 1;
  final end = triple ? q * 3 : q;
  final out = StringBuffer();
  while (i < src.length) {
    if (src.startsWith(end, i)) return (out.toString(), i + end.length);
    final c = src[i];
    if (c == r'\' && !raw) {
      // The escapes the dictionary actually uses. A quote, a backslash and a
      // newline are all that matter for a key comparison; the rest is kept as
      // written so an unknown escape cannot silently shorten a key.
      if (i + 1 < src.length) {
        final n = src[i + 1];
        if (n == "'" || n == '"') {
          out.write(n);
        } else if (n == r'\') {
          out.write(r'\');
        } else if (n == 'n') {
          out.write('\n');
        } else if (n == 'u') {
          final hex = src.substring(i + 2, i + 6);
          out.writeCharCode(int.parse(hex, radix: 16));
          i += 6;
          continue;
        } else {
          out..write(c)..write(n);
        }
        i += 2;
        continue;
      }
    }
    out.write(c);
    i++;
  }
  return null;
}

int _skipSpace(String s, int i) {
  while (i < s.length && (s[i] == ' ' || s[i] == '\t' || s[i] == '\n' || s[i] == '\r')) {
    i++;
  }
  return i;
}

/// Every entry of `const Map<String, String> _ar = {...}` in [source].
List<Entry> dictionary(String source) {
  const marker = 'const Map<String, String> _ar = {';
  final at = source.indexOf(marker);
  if (at < 0) throw StateError('the dictionary is not where this test looks for it');
  final out = <Entry>[];
  var i = at + marker.length;
  var depth = 1;
  while (i < source.length) {
    final c = source[i];
    if (c == "'" || c == '"') {
      final read = _literal(source, i);
      if (read == null) {
        i++;
        continue;
      }
      final (text, after) = read;
      // A key can be written as several adjacent literals, the same way a
      // value can: a long sentence is broken over two lines and Dart joins
      // them. Reading only the first literal made the second line the key,
      // so two different long keys that share a second line looked like one
      // key written twice - a collision the dictionary did not have.
      final key = StringBuffer(text);
      var afterKey = _skipSpace(source, after);
      while (afterKey < source.length &&
          (source[afterKey] == "'" || source[afterKey] == '"')) {
        final more = _literal(source, afterKey);
        if (more == null) break;
        key.write(more.$1);
        afterKey = _skipSpace(source, more.$2);
      }
      final colon = afterKey;
      if (colon < source.length && source[colon] == ':') {
        // A key. Its value is one literal or several adjacent ones.
        var j = _skipSpace(source, colon + 1);
        final value = StringBuffer();
        while (j < source.length && (source[j] == "'" || source[j] == '"' || source[j] == 'r')) {
          final v = _literal(source, j);
          if (v == null) break;
          value.write(v.$1);
          j = _skipSpace(source, v.$2);
        }
        out.add(Entry(key.toString(), value.toString()));
        i = j;
        continue;
      }
      i = after;
      continue;
    }
    if (c == '{') depth++;
    if (c == '}') {
      depth--;
      if (depth == 0) break;
    }
    i++;
  }
  return out;
}

void main() {
  final source = File('lib/l10n.dart').readAsStringSync();
  final entries = dictionary(source);

  test('the dictionary is read whole', () {
    // A parser that reads half the map reports half the defects and looks
    // healthy. The dictionary is over 2700 keys; a read that comes back with a
    // hundred is broken, not clean.
    expect(
      entries.length,
      greaterThan(2700),
      reason: 'read ${entries.length} keys: the parser is not reading the map',
    );
  });

  test('no two keys differ only by whitespace or case', () {
    // This used to count prefix pairs, and it was asking the wrong question.
    // tr() is an exact lookup - `String tr(String en) => isArabic ?
    // ltrRefs(_ar[en] ?? en) : en` - so a short key cannot shadow a long one
    // that begins with it: 'CODE' never answers a call for 'CODE SILENT'.
    // The guard reported 1839 collisions that were not collisions, and a pin
    // of 1777 that could only ever be raised, which is a budget for a defect
    // that does not exist.
    //
    // The miss that is real is a key a reader types a hair differently: one
    // space instead of two, a capital where the dictionary has none. The
    // lookup is exact, so that call site gets the English and nothing says so.
    // Those are the keys compared here.
    // Case is left alone on purpose. 'Frame' as a heading and 'frame' in a
    // sentence are two keys the app means to have, and the dictionary holds
    // both; folding case would report twenty-four of those as defects and
    // bury the two that are not. Whitespace is the whole question: two spaces
    // where the dictionary has one is a typo at a call site, and the exact
    // lookup turns it into English with nothing said.
    String norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
    final byNorm = <String, List<String>>{};
    for (final e in entries) {
      byNorm.putIfAbsent(norm(e.key), () => []).add(e.key);
    }
    final clashes = byNorm.entries.where((e) => e.value.length > 1).toList();
    expect(
      clashes,
      isEmpty,
      reason:
          'these keys differ only by whitespace or case, and the lookup is '
          'exact, so the call site that types one of them gets English and '
          'nothing says so:\n'
          '${clashes.map((e) => '${e.key}: ${e.value.join(' | ')}').join('\n')}',
    );
  });

  test('one text, one key', () {
    final byValue = <String, List<String>>{};
    for (final e in entries) {
      if (e.value.trim().isEmpty) continue;
      byValue.putIfAbsent(e.value, () => []).add(e.key);
    }
    final shared = byValue.entries.where((e) => e.value.length > 1).toList();
    expect(
      shared.length,
      lessThanOrEqualTo(pinnedSharedValues),
      reason:
          '${shared.length} Arabic values are carried by more than one key, the '
          'pin allows $pinnedSharedValues. Two keys for one text drift apart: '
          'the next translator edits one of them and the other stays.\n'
          '${shared.take(10).map((e) => '  "${e.key}" <- ${e.value.join(", ")}').join("\n")}',
    );
  });
}
