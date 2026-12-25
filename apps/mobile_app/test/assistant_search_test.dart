import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/assistant/assistant_kb.dart';
import 'package:astruct/assistant/assistant_search.dart';

// The assistant's two promises, tested where they can actually fail:
//
//   - it answers from the guides, so every entry it can reach is a guide step
//     with a real clause behind it;
//   - it does not answer when it does not know, so a question the guides do not
//     cover comes back empty rather than with the nearest-looking step.
void main() {
  test('every module the assistant names has steps', () {
    final counts = <String, int>{};
    for (final e in kAssistantKb) {
      counts[e.module] = (counts[e.module] ?? 0) + 1;
    }
    for (final module in kAssistantModules.keys) {
      expect(
        counts[module] ?? 0,
        greaterThan(0),
        reason: '$module is offered to the reader with no step behind it',
      );
    }
    expect(kAssistantKb.length, greaterThan(100));
  });

  test('no step is answered without the guide line it came from', () {
    for (final e in kAssistantKb) {
      expect(e.title.trim(), isNotEmpty, reason: '${e.module} step ${e.id}');
      expect(e.check.trim(), isNotEmpty, reason: '${e.module} step ${e.id}');
      // A clause, or the guide's own word that it has none. Never a made-up
      // one: the reference list is the guide's, not the search's.
      for (final c in e.clauses) {
        expect(c.ref.trim(), isNotEmpty);
        expect(c.page.trim(), isNotEmpty);
      }
    }
  });

  test('normalisation folds the ways Arabic is typed', () {
    expect(normalize('أحمد'), normalize('احمد'));
    expect(normalize('إبراهيم'), normalize('ابراهيم'));
    expect(normalize('مصطفى'), normalize('مصطفي'));
    expect(normalize('بلاطة'), normalize('بلاطه'));
    expect(normalize('٤-٢-٢-٧'), '4-2-2-7');
    // Tashkeel is not part of the word.
    expect(normalize('الغِطَاء'), normalize('الغطاء'));
  });

  test('a step is found by the words of its own title', () {
    // A few steps from different elements, so the check is not one module's
    // luck. The question is the step's own longest word - the way an engineer
    // would name it.
    final picks = <KbEntry>[
      for (final module in kAssistantModules.keys)
        kAssistantKb.firstWhere((e) => e.module == module),
    ];
    for (final e in picks) {
      final words = tokens(e.title)
        ..sort((a, b) => b.length.compareTo(a.length));
      if (words.isEmpty) continue;
      final answer = searchGuides(words.first);
      expect(
        answer.hits.any((h) => h.entry.id == e.id),
        isTrue,
        reason:
            'searching "${words.first}" did not reach ${e.module} ${e.id} '
            '(${e.title})',
      );
    }
  });

  test('a clause reference finds the step that cites it', () {
    final withClause = kAssistantKb.firstWhere(
      (e) => e.clauses.isNotEmpty,
      orElse: () => kAssistantKb.first,
    );
    final ref = withClause.clauses.first.ref;
    final answer = searchGuides(ref);
    expect(answer.clauseQuery, isNotNull);
    expect(answer.hits, isNotEmpty);
    expect(
      answer.hits.any(
        (h) => h.entry.clauses.any(
          (c) => normalize(c.ref).contains(normalize(ref)),
        ),
      ),
      isTrue,
      reason: 'the clause $ref is in the guides and the search lost it',
    );
  });

  test('a question the guides do not cover comes back empty', () {
    final answer = searchGuides('زززز قققق وووو');
    expect(answer.hits, isEmpty);
    expect(answer.found, isFalse);
  });

  test('an empty question is not a search', () {
    expect(searchGuides('').found, isFalse);
    expect(searchGuides('   ').found, isFalse);
  });
}
