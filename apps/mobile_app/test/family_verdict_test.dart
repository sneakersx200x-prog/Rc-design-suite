import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/family_verdict.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

import 'full_project_fixture.dart';

// OPEN is a class of its own. A row that passes its checks but disclaims its
// model is not CLEAN, is not not-applicable, and is not an empty row. These
// three cases are the acceptance: an unverified family, a family with a real
// failure that still shows its OPEN rows, and a genuinely clean family.

const _unverified =
    'PASS on bearing pressure; footing code/model not otherwise verified';
const _failed = 'FAIL: bearing utilisation 1.184 over 1.0';
const _verified = 'PASS on bearing pressure, verified against cl 6-2-1';

void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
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

    await show(FamilyVerdict.of(List.filled(12, _unverified)), '12 footings');
    // The verdict word lives in the header chip now, not in the row: repeated
    // here it was the fifth thing in a row that fits four. The row carries the
    // label and the counts, so that is what this checks.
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
  });

  testWidgets('the footings screen shows its family as PARTIAL, not WORKING', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The family verdict is read off designed footings, and a footing is
    // designed from the project's own numbers: the two grades, the cover the
    // exposure asks for, and the haunch. The app holds no fallback for any of
    // them - a footing on values nobody entered is not a designed footing at
    // all - so the project is given his: 30 and 400 (Inputs C27/C28), the
    // cover module's own fields, and the 400 mm haunch.
    final project = Project(
      name: 'footing family',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 400},
        'footings': <String, dynamic>{
          'haunchSingle': 400,
          'haunchCombined': 300,
        },
      },
    );
    AppState.instance.project = project;
    addTearDown(() => AppState.instance.project = null);
    enterCover();
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5)
      ..setMaterials(fcu: 30, fy: 400);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    // The cover entry schedules the project's own save, and a timer still
    // pending when the test ends fails it. Let it fire before reading the sheet.
    await tester.pump(const Duration(seconds: 1));
    // Every footing passes its bearing check and none has a verified model, so
    // the family is OPEN. The badge prints the app's one word for that, PARTIAL:
    // an element that disclaims its own model is not a working element. The
    // counts line still says OPEN, because that is the class's own name.
    expect(
      find.text('PARTIAL'),
      findsWidgets,
      reason: 'every footing passes bearing and none has a verified model',
    );
    // The counts strip is not on this screen; what matters is the word.
    expect(find.textContaining('footings'), findsWidgets);
    expect(find.textContaining('CLEAN:'), findsNothing);
    // enterCover() writes through the project store, which saves on a debounce:
    // the timer has to be allowed to fire before the test ends, or the test
    // fails on the timer rather than on what it asked about.
    await tester.pump(const Duration(milliseconds: 500));
  });

  test('the floor set cover counts each family in the four classes', () {
    final set = setForModel(
      lang: DocLang.english,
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
