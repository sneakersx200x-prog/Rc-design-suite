import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/assistant/assistant_kb.dart';
import 'package:astruct/assistant/assistant_search.dart';
import 'package:astruct/assistant/symbol_legend.dart';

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

  // The legend is the only place the assistant explains a symbol, and it is
  // allowed to say nothing. These cases are the rule he set: a name that sits
  // immediately before the symbol, no stop word between them, no second opinion
  // when the guides disagree, and silence when there is no name.
  group('a symbol is named only when the guide names it', () {
    KbEntry entry({
      String title = '',
      String check = '',
      String? cell,
      String? note,
    }) => KbEntry(
      module: 'slabs',
      moduleAr: 'البلاطات',
      id: 'T-1',
      n: '1',
      title: title,
      check: check,
      cell: cell,
      note: note,
      clauses: const [],
      status: 'inApp',
    );

    test('an Arabic name right before the symbol is taken', () {
      final legend = legendOf(
        entry(cell: 'إجهاد القص q_u', note: 'مقاومة القص q_cu'),
      );
      expect([
        for (final l in legend) '${l.symbol}=${l.name}',
      ], containsAll(['q_u=إجهاد القص', 'q_cu=مقاومة القص']));
    });

    test('a stop word between the name and the symbol leaves it unnamed', () {
      final legend = legendOf(entry(note: 'لو q_u عدّى الحد'));
      expect(legend, isEmpty);
    });

    test('one word before the symbol is not a name', () {
      final legend = legendOf(entry(note: 'احسب q_u من المعادلة'));
      expect(legend, isEmpty);
    });

    test(
      'a symbol the guides name two ways is dropped, not picked between',
      () {
        final legend = legendOf(
          entry(cell: 'إجهاد القص q_u', note: 'قوة القص q_u'),
        );
        expect(legend.where((l) => l.symbol == 'q_u'), isEmpty);
      },
    );

    test('an English word is not a symbol', () {
      final legend = legendOf(entry(note: 'البلاطة المصمتة concrete slab'));
      expect(legend, isEmpty);
    });
  });

  test(
    'a screen title names its element, and an unrelated title names none',
    () {
      expect(moduleForScreenTitle('الكمرات'), 'beams');
      expect(moduleForScreenTitle('Beams'), 'beams');
      expect(moduleForScreenTitle('قواعد الخوازيق'), 'pile caps');
      // Nothing of the sort: a screen that is not an element must not bend the
      // ranking toward one.
      expect(moduleForScreenTitle('الإعدادات'), isNull);
      expect(moduleForScreenTitle(''), isNull);
      expect(moduleForScreenTitle(null), isNull);
    },
  );

  test('the screen the question was asked from decides a tie', () {
    // «الغطاء» is a word of every element's guide, so on its own it lands on
    // the beams step. From the slabs sheet it has to land on the slabs step:
    // the reader is asking about the slab he is looking at.
    final plain = searchGuides('الغطاء');
    expect(plain.hits.first.entry.module, 'beams');
    for (final hint in ['slabs', 'walls']) {
      final biased = searchGuides('الغطاء', moduleHint: hint);
      expect(biased.hits.first.entry.module, hint);
    }
    // And it does not invent a hit: an element with no such word keeps the
    // answer the question earned.
    final columns = searchGuides('الغطاء', moduleHint: 'columns');
    expect(columns.hits.first.entry.module, 'beams');
  });
}
