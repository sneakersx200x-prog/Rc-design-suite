import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_screen.dart';

import 'loads_fixture.dart';

// The loop settles, or it says why it cannot.
//
// "Solve the frame on the sections, size the columns on the moments that come
// back" is a fixed point, and on a 50 mm grid the fixed point does not always
// exist: at 350 mm the frame hands the column a moment that asks for 400, and at
// 400 mm the moment is small enough that it asks for 350. The loop used to run
// out of passes there and refuse the whole design. It now names the columns,
// holds each at the larger of its two sizes, and proves the held size carries
// its own demand with one more pass on it.

// The building that alternates is twelve storeys at 23 kN/m2: the frame hands
// C5 and C8 a moment that asks for 450 at 400 mm and for 400 at 450 mm. At his
// own 12.853 kN/m2 and five storeys nothing crosses a grid step, which is why
// this case is named by its own numbers rather than by "heavy".
BuildingModel alternatingBuilding() =>
    BuildingModel(loads: loadsFor(23), floors: 12);

void main() {
  test('the demo building settles in three passes with no cycle', () {
    final c = convergeColumns(BuildingModel());
    expect(c.converged, isTrue);
    expect(c.passCount, 3);
    expect(c.cycles, isEmpty);
    expect(c.heldMm, isEmpty);
  });

  test('a building that alternates settles at the larger of its pair', () {
    // This used to be driven by the loads alone: the q=25 building alternated
    // C2-G2 and C11-G2 between 350 and 400. After the frame was given the
    // beam's design load it settles in three passes with no cycle, so the
    // alternation has to be forced. The branch still guards the failure that
    // matters - a loop that cannot reach a fixed point and would otherwise
    // publish whichever size it happened to stop on - and it is not dead: a
    // sweep of 320 combinations of unequal spans, loads 8 to 40 kN/m2, one and
    // four floor groups and four- and seven-storey buildings finds six that
    // still cycle. The fixture below is the plainest of them, one column
    // alternating one step.
    //
    // The six, for whoever needs to re-anchor this again:
    //   3x5 spans, 35 kN/m2, 4-floor groups, 7 floors  C5-G2 (350/400)
    //   3x5 spans, 40 kN/m2, 4-floor groups, 7 floors  C8-G2 (400/450)
    //   3x3 spans, 16 kN/m2, 4-floor groups, 7 floors  C2-G2, C8-G2 (250/300)
    //   4x4 spans, 30 kN/m2, 1-floor groups, 4 floors  C4-G3..G5, C6-G3..G5
    //   7x7 spans,  8 kN/m2, 4-floor groups, 7 floors  C4-G2, C5-G2, C6-G2
    //   4x6 spans,  8 kN/m2, 4-floor groups, 7 floors  C2-G2 (250/300)
    final c = convergeColumns(
      BuildingModel(
        xSpans: [3, 5],
        ySpans: [5, 5],
        loads: loadsFor(35),
        floors: 7,
      ),
      config: const ColumnsConfig(floorsPerGroup: 4),
    );
    expect(
      c.converged,
      isTrue,
      reason: 'the loop must not refuse a design it can hold',
    );
    expect(c.passCount, lessThanOrEqualTo(6));
    expect(c.cycles.keys.toSet(), {'C5-G2'});
    final e = c.cycles['C5-G2']!;
    expect(e.$1, 350, reason: 'C5-G2 alternates between 350 and 400');
    expect(e.$2, 400);
    expect(c.heldMm['C5-G2'], 400, reason: 'the larger of the pair is held');
    expect(c.sectionsMm['C5-G2'], 400);
  });

  test('a light building settles too, and holds nothing short', () {
    final c = convergeColumns(BuildingModel(loads: loadsFor(8)));
    expect(c.converged, isTrue);
    // This building used to alternate on C5-G2 and C8-G2 between 300 and 350
    // and hold the larger. After his depth rule deepened the beams (e9ccdc5)
    // the demand those columns get back no longer crosses a grid step, so the
    // loop settles with no cycle and holds nothing. The property the test is
    // for is unchanged and is checked here: whatever it settles on carries its
    // own demand, and nothing is held.
    expect(c.cycles, isEmpty);
    expect(c.heldMm, isEmpty);
    for (final g in c.design.groups) {
      expect(g.publishedCarriesDemand, isTrue, reason: g.code);
    }
  });

  test('the held size carries its own demand, so nothing is held short', () {
    // The 9 x 9 m building at 30 kN/m2 is here for the capacity property only:
    // it asks for a section past the largest the engine will build, so it is
    // refused as not converged rather than published as a settled design, and
    // the check below is that nothing it did publish is short. The refusal
    // itself is held by column_convergence_refusal_test.
    for (final m in [
      BuildingModel(loads: loadsFor(25)),
      BuildingModel(loads: loadsFor(8)),
      // The alternating one is here on purpose: a held section is the one most
      // likely to be held short, so the check is on the building that holds.
      alternatingBuilding(),
    ]) {
      final c = convergeColumns(m);
      if (c.atCeiling.isEmpty && c.refused.isEmpty) {
        expect(c.converged, isTrue);
      } else {
        expect(c.converged, isFalse);
      }
      for (final g in c.design.groups) {
        expect(
          g.bendingUtil,
          lessThan(1.0),
          reason: '${g.code} at ${g.bMm.round()} mm is over its capacity',
        );
        expect(
          g.axialUtil,
          lessThan(1.0),
          reason: '${g.code} axial at ${g.bMm.round()} mm is over its capacity',
        );
      }
    }
  });

  test('the last pass is the one the design was built on', () {
    final c = convergeColumns(BuildingModel(loads: loadsFor(25)));
    final last = c.passes.last;
    for (final code in c.sectionsMm.keys) {
      expect(
        last.usedMm[code],
        c.sectionsMm[code],
        reason: '$code: the design is one pass stale',
      );
    }
    for (final code in c.cycles.keys) {
      expect(c.isFresh(code), isTrue, reason: '$code is held but not fresh');
      expect(c.isHeldByCycle(code), isTrue);
    }
  });

  cardTests();
  reviewReasonTests();
}

// The card has to say it, not just the engine.
void cardTests() {
  testWidgets('the card names the groups that alternate and both sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ColumnScreen(
          model: BuildingModel(
            xSpans: [3, 5],
            ySpans: [5, 5],
            loads: loadsFor(35),
            floors: 7,
          ),
          floorsPerGroup: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('The design alternates between two sizes on'),
      findsWidgets,
      reason: 'the card does not say which groups alternate',
    );
    expect(
      find.textContaining('C5-G2 (350 / 400 mm)'),
      findsWidgets,
      reason: 'the card does not name the pair for C5-G2',
    );
    expect(find.textContaining('held at the larger of its pair'), findsWidgets);
  });
}

// The word above the strip is explained, so it is not read as doubt.
void reviewReasonTests() {
  testWidgets('the strip REVIEW is explained as the cover, not the section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('FAIL: 0'), findsWidgets);
    expect(
      find.textContaining(
        'Every group is REVIEW for one reason, and it is the cover',
      ),
      findsWidgets,
      reason: 'the card leaves REVIEW unexplained',
    );
    expect(
      // The numbers carry bidi isolates, so match around them.
      find.textContaining('mm provided against the'),
      findsWidgets,
      reason: 'the reason must carry the two numbers',
    );
  });
}
