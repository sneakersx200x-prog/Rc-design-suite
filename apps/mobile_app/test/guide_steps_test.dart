import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/beam_guide.dart';
import 'package:astruct/column_guide.dart';
import 'package:astruct/footing_guide.dart';
import 'package:astruct/guide_steps.dart';

import 'app_frame.dart';

// The guides are data, and the screen is one screen for all three elements. A
// step that loses its clause, or a guide that loses a step, is a reader who
// cannot check the number against the code, so the counts and the clause chips
// are pinned here.
void main() {
  test('every beam step becomes a card with its clauses', () {
    final steps = beamGuideStepData();
    expect(steps.length, beamGuideSteps.length);
    expect(steps.length, 19);
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      expect(s.n, isNotEmpty);
      expect(s.title, isNotEmpty);
      expect(s.check, isNotEmpty);
      // One clause chip per clause the data carries, in order. A step may carry
      // none: step ١ of the beams guide is the section choice itself, which the
      // guide states without citing a clause.
      expect(
        s.clauses.length,
        beamGuideSteps[i].clauses.length,
        reason: 'step ${s.n} lost or gained a clause',
      );
    }
    final citations = steps.fold<int>(0, (a, s) => a + s.clauses.length);
    expect(citations, greaterThanOrEqualTo(25));
  });

  test('every column step becomes a card with its clauses', () {
    final steps = columnGuideStepData();
    expect(steps.length, columnGuideSteps.length);
    // 16 since the yield-stress ceiling (fy <= 420, clause 4-12-a, p.4-12)
    // became its own card: the code has no check for it, so it is a step the
    // guide must show rather than fold into the minimum-steel card.
    expect(steps.length, 16);
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      expect(s.n, isNotEmpty);
      expect(s.title, isNotEmpty);
      expect(s.check, isNotEmpty);
      expect(
        s.clauses.length,
        columnGuideSteps[i].clauses.length,
        reason: 'step ${s.n} lost or gained a clause',
      );
    }
  });

  test('every footing step becomes a card with its clauses', () {
    final steps = footingGuideStepData();
    expect(steps.length, footingGuideSteps.length);
    expect(steps.length, 13);
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      expect(s.n, isNotEmpty);
      expect(s.title, isNotEmpty);
      expect(s.check, isNotEmpty);
      expect(
        s.clauses.length,
        footingGuideSteps[i].clauses.length,
        reason: 'step ${s.n} lost or gained a clause',
      );
    }
  });

  test('every pile cap step becomes a card with its clauses', () {
    final steps = capGuideStepData();
    expect(steps.length, capGuideSteps.length);
    expect(steps.length, 7);
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      expect(s.n, isNotEmpty);
      expect(s.title, isNotEmpty);
      expect(s.check, isNotEmpty);
      expect(
        s.clauses.length,
        capGuideSteps[i].clauses.length,
        reason: 'step ${s.n} lost or gained a clause',
      );
    }
  });

  // The five gaps and the four moved citations are the reason the footings
  // guide exists: they are what the app still does not do, and what the page
  // says rather than the sheet. A gap that disappears without a commit fixing
  // it, or a moved citation that loses its page, is the reader being told the
  // wrong thing about the code.
  test('the footings guide keeps its five gaps and four moves', () {
    expect(footingGuideGaps.length, 5);
    expect(footingGuideMoves.length, 4);
    for (final g in footingGuideGaps) {
      expect(g.title, isNotEmpty);
      expect(g.app, isNotEmpty);
      expect(g.why, isNotEmpty);
    }
    for (final m in footingGuideMoves) {
      expect(m.ref, isNotEmpty);
      expect(m.was, isNotEmpty);
      expect(m.now, isNotEmpty);
    }
  });

  testWidgets('the beam guide draws its steps on a phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        GuideStepsScreen(
          title: 'Beam guide',
          subtitle: 'ECP 203/2025',
          steps: beamGuideStepData(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GuideStepCard), findsWidgets);
    expect(find.text('${beamGuideStepData().length} STEPS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the column guide draws its steps on a phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        GuideStepsScreen(
          title: 'Column guide',
          subtitle: 'ECP 203/2025',
          steps: columnGuideStepData(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GuideStepCard), findsWidgets);
    expect(find.text('${columnGuideStepData().length} STEPS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the footings guide draws its steps on a phone', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        GuideStepsScreen(
          title: 'Footing guide',
          subtitle: 'ECP 203/2025',
          steps: footingGuideStepData(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GuideStepCard), findsWidgets);
    expect(find.text('${footingGuideStepData().length} STEPS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
