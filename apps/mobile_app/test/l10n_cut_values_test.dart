// No Arabic value stops on a word that needs what comes after it.
//
// A dictionary value is written once and printed everywhere. When one is cut -
// a key that lost its tail, a sentence edited from the front - the screen reads
// "اضغط" and the reader is told to press something nobody names. The failure is
// invisible to every other guard: the key exists, the value is Arabic, the
// screen renders, and the sentence is still wrong.
//
// This reads the shipped dictionary, not the source text: `translations` is the
// one map `tr()` looks a key up in, so a value that passes here is a value a
// reader can be shown.
//
// The list of words is the ones that cannot end a sentence: a preposition, a
// conjunction, a relative pronoun or a particle, each of which is waiting for
// the word that follows it.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/l10n.dart';

/// Words that open something and cannot close it.
const _dangling = <String>[
  'على',
  'علي',
  'في',
  'فى',
  'من',
  'إلى',
  'الى',
  'عن',
  'مع',
  'بين',
  'عند',
  'حتى',
  'اللي',
  'الذي',
  'التي',
  'إن',
  'أن',
  'او',
  'أو',
  'و',
  'ثم',
  'لكن',
  'لأن',
  'عشان',
  'زي',
  'كل',
];

/// Trailing marks that do not change whether the last word is a word.
final _trailing = RegExp(r'[\s\.\,\:\;\!\?\)\]\»\”\…\-–—]+$');

String _lastWord(String value) {
  final cleaned = value.replaceAll(_trailing, '');
  if (cleaned.isEmpty) return '';
  final parts = cleaned.split(RegExp(r'\s+'));
  return parts.isEmpty ? '' : parts.last;
}

void main() {
  test('no Arabic value stops on a word that needs a word after it', () {
    final cut = <String>[];
    for (final entry in translations.entries) {
      final value = entry.value;
      if (!RegExp(r'[\u0600-\u06FF]').hasMatch(value)) continue;
      // A label is allowed to be a fragment: the English key it translates is
      // one too ("at", "of", "up to"), and "عند" is the whole of "at". The rule
      // is about sentences - a key that reads as one, or is long enough that it
      // can only be one.
      final key = entry.key.trim();
      final sentence = key.endsWith('.') || key.length >= 40;
      if (!sentence) continue;
      final last = _lastWord(value);
      if (last.isEmpty) continue;
      if (_dangling.contains(last)) {
        cut.add(
          '…${value.length > 60 ? value.substring(value.length - 60) : value}  <== ${entry.key}',
        );
      }
    }
    // ignore: avoid_print
    print('values ending on a function word: ${cut.length}');
    for (final c in cut) {
      // ignore: avoid_print
      print(c);
    }
    expect(cut, isEmpty);
  });
}
