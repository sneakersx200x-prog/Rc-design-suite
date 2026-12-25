// Finding the step a question is about, offline.
//
// The engineer types "ليه البلاطة فشلت في القص" and the assistant has to land on
// the slab's shear step, not on the nearest word that looks similar. Three
// decisions carry that:
//
//   - the question and the guides are normalised the same way (hamza forms,
//     ya/alef maqsura, ta marbuta, tashkeel, Arabic-Indic digits), so a word he
//     types without hamzas finds the guide's word with them;
//   - the score is weighted by field: a word in a step's title says more about
//     what the step is than the same word in a note;
//   - nothing is returned when nothing scores. The assistant says "مش متأكد"
//     and points at the module's guide. A weak hit dressed as an answer is how
//     a clause number gets invented, and that is the failure he named first.
//
// The search runs on its own isolate: the guides are a few hundred entries and
// the index is a few thousand words, which is enough to drop frames if it runs
// on the one drawing the screen.

import 'dart:isolate' show Isolate;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'assistant_kb.dart';

/// One step, with the score that put it there.
class KbHit {
  const KbHit(this.entry, this.score, this.words);
  final KbEntry entry;
  final double score;

  /// The query words this step matched, so the screen can say why it is here.
  final List<String> words;
}

/// What the assistant answers with.
///
/// [hits] empty is a real answer: "I am not sure", with the modules named so
/// the reader can open the guide themselves.
class KbAnswer {
  const KbAnswer({
    required this.question,
    required this.hits,
    this.clauseQuery,
  });

  final String question;
  final List<KbHit> hits;

  /// Set when the question was a clause reference rather than a sentence
  /// ("٤-٢-٢-٧"), so the screen can say it read it that way.
  final String? clauseQuery;

  bool get found => hits.isNotEmpty;
}

/// Ask the guides. Runs off the main isolate where the platform has isolates.
Future<KbAnswer> askGuides(String question, {String? moduleHint}) async {
  final q = question.trim();
  if (q.isEmpty) return KbAnswer(question: q, hits: const []);
  if (kIsWeb) return searchGuides(q, moduleHint: moduleHint);
  return Isolate.run(() => searchGuides(q, moduleHint: moduleHint));
}

/// The search itself: pure, synchronous, and the only thing a test needs.
KbAnswer searchGuides(String question, {int limit = 8, String? moduleHint}) {
  final words = tokens(question);
  final clause = clauseReference(question);
  if (words.isEmpty && clause == null) {
    return KbAnswer(question: question, hits: const []);
  }

  final scored = <KbHit>[];
  for (final entry in kAssistantKb) {
    final fields = _fieldsOf(entry);
    var score = 0.0;
    final matched = <String>[];
    for (final w in words) {
      var best = 0.0;
      for (final f in fields) {
        final at = f.words.indexOf(w);
        if (at < 0) continue;
        // A whole word beats a prefix: "قص" is in "القص" but so is it in
        // "مقصوص", and the step that says shear should win.
        final weight = f.words[at] == w ? f.weight : f.weight * 0.55;
        if (weight > best) best = weight;
      }
      if (best > 0) {
        score += best;
        matched.add(w);
      }
    }
    if (clause != null) {
      for (final c in entry.clauses) {
        if (normalize(c.ref).contains(clause)) {
          // A clause reference is the most specific thing a question can
          // carry: the reader is naming the step, not describing it.
          score += 6.0;
          matched.add(clause);
          break;
        }
      }
    }
    // The screen the question was asked from, not the question alone: the
    // reader is standing on the beams sheet and asking "why did it fail", and
    // "it" is the beam. A step of that element wins the tie, and a step of
    // another element is not thrown out: a question can be about a neighbour.
    if (score > 0 && moduleHint != null && entry.module == moduleHint) {
      score *= _screenBias;
    }
    if (score > 0) scored.add(KbHit(entry, score, matched));
  }

  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.entry.id.compareTo(b.entry.id);
  });

  // The cut. Below this a hit is a coincidence of one common word, and a
  // coincidence answered confidently is worse than "مش متأكد".
  final top = scored.isEmpty ? 0.0 : scored.first.score;
  final kept = scored
      .where((h) => h.score >= top * 0.45 && h.score >= _floor)
      .take(limit)
      .toList(growable: false);
  return KbAnswer(question: question, hits: kept, clauseQuery: clause);
}

/// One word in a title is worth this much. Tuned on the guide data, not on a
/// feeling: a question with two ordinary words still reaches its step.
const double _floor = 1.4;

/// What the step of the screen the reader is standing on is worth against the
/// same words in another element's guide. Enough to decide a tie, not enough to
/// answer a question that the other element answers better.
const double _screenBias = 1.6;

class _Field {
  const _Field(this.words, this.weight);
  final List<String> words;
  final double weight;
}

List<_Field> _fieldsOf(KbEntry e) => [
  _Field(tokens(e.title), 3.0),
  _Field(tokens(e.check), 2.0),
  if (e.note != null) _Field(tokens(e.note!), 1.5),
  if (e.cell != null) _Field(tokens(e.cell!), 1.2),
  _Field(tokens(e.moduleAr), 1.0),
  _Field(tokens(e.module), 1.0),
];

/// The words of a text, normalised. Punctuation, stop words and single letters
/// are dropped: they match everything and say nothing.
List<String> tokens(String text) =>
    normalize(text)
        .split(RegExp(r'[^0-9a-z\u0600-\u06ff]+'))
        .where((w) => w.length > 1 && !kStopWords.contains(w))
        .toList(growable: false);

/// The comparison form of a text: what two words must share to be the same
/// word. Arabic is written with and without hamza, with ta marbuta or ha, and
/// with Arabic-Indic or Latin digits; a search that keeps those apart makes the
/// reader type the guide's spelling, which they do not know.
String normalize(String s) {
  final b = StringBuffer();
  for (final rune in s.toLowerCase().runes) {
    var c = String.fromCharCode(rune);
    switch (c) {
      case '\u064B' || '\u064C' || '\u064D' || '\u064E' || '\u064F':
      case '\u0650' || '\u0651' || '\u0652' || '\u0653' || '\u0654':
      case '\u0655' || '\u0670' || '\u0640':
        continue; // tashkeel and tatweel
      case 'أ' || 'إ' || 'آ' || 'ٱ':
        c = 'ا';
      case 'ى':
        c = 'ي';
      case 'ة':
        c = 'ه';
      case 'ؤ':
        c = 'و';
      case 'ئ':
        c = 'ي';
    }
    final d = _arabicDigits.indexOf(c);
    if (d >= 0) {
      b.write(d);
      continue;
    }
    b.write(c);
  }
  return b.toString();
}

const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

/// A clause number in the question, in the reader's digits or the code's,
/// normalised to the form the guides print. Null when the question holds none.
///
/// The numbers themselves are not written here: a number in this file is a
/// citation, and this function reads one rather than making one.
String? clauseReference(String question) {
  final n = normalize(question);
  final m = RegExp(r'\d+(?:-\d+){2,}').firstMatch(n);
  return m?.group(0);
}

/// Words that carry no meaning for this search. Kept short on purpose: a long
/// stop list starts removing the words a question is actually about.
const Set<String> kStopWords = {
  // Arabic function words and the ones every question opens with.
  'في', 'من', 'علي', 'على', 'عن', 'الي', 'اللي', 'هو', 'هي', 'ده', 'دي',
  'دا', 'ايه', 'إيه', 'ليه', 'لماذا', 'ازاي', 'إزاي', 'يعني', 'مش', 'ما',
  'لا', 'و', 'او', 'أو', 'ثم', 'كل', 'بعد', 'قبل', 'عند', 'لو', 'ان',
  'أن', 'إن', 'كان', 'كانت', 'يكون', 'بتاع', 'بتاعت', 'فيه', 'فيها',
  'هنا', 'كده', 'كدا', 'برضه', 'بس', 'لكن', 'حتي', 'حتى', 'مع', 'بدون',
  'المفروض', 'افتح', 'اعمل', 'اقرا', 'اقرأ', 'قولي', 'قوللي', 'اشرح',
  // English.
  'the', 'a', 'an', 'is', 'are', 'was', 'of', 'to', 'in', 'on', 'for',
  'and', 'or', 'why', 'what', 'how', 'does', 'do', 'did', 'it', 'this',
  'that', 'with', 'my', 'me', 'should', 'can', 'not', 'no', 'yes',
};
