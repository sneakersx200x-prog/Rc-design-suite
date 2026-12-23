import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/family_verdict.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/app_state.dart';

// OPEN is a class of its own. A row that passes its checks but disclaims its
// model is not CLEAN, is not not-applicable, and is not an empty row. These
// three cases are the acceptance: an unverified family, a family with a real
// failure that still shows its OPEN rows, and a genuinely clean family.

const _unverified =
    'PASS on bearing pressure; footing code/model not otherwise verified';
const _failed = 'FAIL: bearing utilisation 1.184 over 1.0';
const _verified = 'PASS on bearing pressure, verified against cl 6-2-1';

void main() {
  test('an unverified family is OPEN with its count, never CLEAN', () {
    final v = FamilyVerdict.of(List.filled(12, _unverified));
    expect(v.word, 'OPEN');
    expect(v.open, 12);
    expect(v.clean, 0, reason: 'nothing failed and nothing was proved');
    expect(v.fail, 0);
    expect(v.counts, 'FAIL 0 · REVIEW 0 · OPEN 12 · CLEAN 0');
  });

  test(
    'a family with one real failure is FAIL and still shows the OPEN rows',
    () {
      final v = FamilyVerdict.of([_failed, ...List.filled(11, _unverified)]);
      expect(v.word, 'FAIL');
      expect(v.fail, 1);
      expect(v.open, 11);
      // The line has to carry the eleven, not just the one.
      expect(v.counts, 'FAIL 1 · REVIEW 0 · OPEN 11 · CLEAN 0');
      expect(v.line, startsWith('FAIL'));
      expect(v.line, contains('OPEN 11'));
    },
  );

  test('a genuinely clean family is CLEAN with its count', () {
    final v = FamilyVerdict.of(List.filled(5, _verified));
    expect(v.word, 'CLEAN');
    expect(v.clean, 5);
    expect(v.counts, 'FAIL 0 · REVIEW 0 · OPEN 0 · CLEAN 5');
  });

  test('empty rows are counted and never folded into CLEAN', () {
    final v = FamilyVerdict.of(['', _verified]);
    expect(v.empty, 1);
    expect(v.clean, 1);
    expect(v.counts, contains('EMPTY 1'));
  });

  test('REVIEW outranks OPEN, and OPEN outranks CLEAN', () {
    expect(
      FamilyVerdict.of([_verified, 'REVIEW: cover below the fire requirement'])
          .word,
      'REVIEW',
    );
    expect(FamilyVerdict.of([_verified, _unverified]).word, 'OPEN');
  });

  testWidgets('the three families render their own words and counts', (
    tester,
  ) async {
    Future<void> show(FamilyVerdict v, String label) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FamilyVerdictStrip(verdict: v, label: label),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // The strip prints the label and one chip per class, each written
    // "WORD: count". It does not print the verdict word on its own: the word
    // lives in the header chip above it, and repeating it here was the fifth
    // thing in a row that fits four. This test used to ask for the bare word,
    // which the strip had already stopped printing - a failure that said
    // nothing about the strip and only about the test being older than it.
    await show(FamilyVerdict.of(List.filled(12, _unverified)), '12 footings');
    expect(find.textContaining('OPEN: 12'), findsOneWidget);
    expect(find.textContaining('12 footings'), findsOneWidget);

    await show(
      FamilyVerdict.of([_failed, ...List.filled(11, _unverified)]),
      '12 footings',
    );
    expect(find.textContaining('FAIL: 1'), findsOneWidget);
    expect(
      find.textContaining('OPEN: 11'),
      findsOneWidget,
      reason: 'a failure must not hide the rows beside it',
    );

    await show(FamilyVerdict.of(List.filled(5, _verified)), '5 footings');
    expect(find.textContaining('CLEAN: 5'), findsOneWidget);
    expect(find.textContaining('5 footings'), findsOneWidget);
  });

  testWidgets('the footings screen shows its family as OPEN, not CLEAN', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    // The header word says OPEN: every footing passes its bearing check and none
    // has a verified model. The strip carries the total and no chip, because one
    // class holds every row and a chip would only repeat the total.
    expect(
      find.text('OPEN'),
      findsWidgets,
      reason: 'every footing passes bearing and none has a verified model',
    );
    expect(find.textContaining('footings'), findsWidgets);
    expect(find.textContaining('CLEAN:'), findsNothing);
  });

  test('the floor set cover counts each family in the four classes', () {
    final set = setForModel(
      BuildingModel(),
      projectName: 'Villa',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      isDemo: true,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    for (final m in set.members) {
      expect(
        m.verdicts.length,
        m.count,
        reason:
            '${m.title}: one status per sheet, or the family count is a guess',
      );
    }
    final slabs = set.members.firstWhere((m) => m.title == 'Slab panels');
    // The plate table is verified, but the minimum-steel rule is cited with two
    // points still open, so the family is REVIEW and not CLEAN.
    expect(FamilyVerdict.of(slabs.verdicts).word, 'REVIEW');
    final columns = set.members.firstWhere((m) => m.title == 'Column groups');
    // The cover is 25 mm against a 40 mm fire requirement, so every column
    // sheet is a REVIEW.
    expect(FamilyVerdict.of(columns.verdicts).word, 'REVIEW');
    expect(FamilyVerdict.of(columns.verdicts).review, columns.count);
  });
}
