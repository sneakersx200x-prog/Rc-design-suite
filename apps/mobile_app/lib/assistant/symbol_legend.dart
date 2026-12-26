// What a symbol means, taken from the sentence the guide wrote it in.
//
// The guides write a symbol beside its name: «إجهاد القص q_u», «مقاومة القص
// q_cu». That pairing is the app's own answer to "what is this letter", and it
// needs no glossary of ours - a dictionary written here would be the assistant
// inventing engineering words, which is the one thing it must not do.
//
// Two rules keep it honest:
//
//   - the name has to be at least two Arabic words immediately before the
//     symbol, with no stop word among them. «لو q_u» is a sentence, not a name,
//     and one word before a symbol is usually a verb;
//   - a symbol the guides name two different ways is dropped, not picked
//     between. A symbol with a wrong meaning beside it is worse than a symbol
//     with none.
import 'assistant_kb.dart';

class SymbolName {
  const SymbolName(this.symbol, this.name);
  final String symbol, name;
}

/// The symbols in one step, each with the Arabic name the guide gives it.
List<SymbolName> legendOf(KbEntry entry) {
  final found = <String, Set<String>>{};
  for (final text in [entry.title, entry.check, ?entry.cell, ?entry.note]) {
    for (final m in _symbol.allMatches(text)) {
      final symbol = m.group(0)!;
      final before = text.substring(0, m.start);
      final name = _nameBefore(before);
      if (name == null) continue;
      (found[symbol] ??= <String>{}).add(name);
    }
  }
  final out = <SymbolName>[];
  for (final e in found.entries) {
    // One meaning per symbol, or none.
    if (e.value.length != 1) continue;
    out.add(SymbolName(e.key, e.value.first));
  }
  out.sort((a, b) => a.symbol.compareTo(b.symbol));
  return out;
}

/// A symbol as the guides print it: a letter with a subscript (`q_u`, `f_cu`),
/// or a Greek letter with one (`γ_c`). A bare Latin word is not a symbol: the
/// guides also write English words, and pairing a name with one of those would
/// put an Arabic meaning on "concrete".
final RegExp _symbol = RegExp(
  r'(?:[A-Za-z]{1,3}(?:_[A-Za-z0-9]+)+|\u03b1|\u03b2|\u03b3|\u03bb|\u03bc)(?:_[A-Za-z0-9]+)?',
);

/// The Arabic name a symbol is written after, or null when what precedes it is
/// not a name.
String? _nameBefore(String before) {
  // Only the same line, and only the words that end right where the symbol
  // starts: a name is adjacent, not somewhere earlier in the paragraph.
  final tail = before.split(RegExp(r'[\n:؛.,()\[\]]')).last.trimRight();
  final words = tail.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length < 2) return null;
  // The last two words, which is what a name of this kind is («إجهاد القص»).
  final last = words.sublist(words.length - 2);
  for (final w in last) {
    if (!_arabic.hasMatch(w)) return null;
    if (_stop.contains(w)) return null;
  }
  return last.join(' ');
}

final RegExp _arabic = RegExp(r'[\u0621-\u064a]');

/// Words that are grammar, not a name. Kept to the ones that actually turn up
/// in front of a symbol in these guides.
const Set<String> _stop = {
  'لو',
  'من',
  'في',
  'على',
  'عن',
  'إلى',
  'الى',
  'مع',
  'أو',
  'او',
  'و',
  'أن',
  'إن',
  'ما',
  'لا',
  'هو',
  'هي',
  'ده',
  'دي',
  'ثم',
  'قد',
  'كل',
  'بين',
  'عند',
  'حيث',
  'لكن',
  'حتى',
  'قيمة',
  'نسبة',
  'حساب',
};
