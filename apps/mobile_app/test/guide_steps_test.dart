import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/beam_guide.dart';
import 'package:astruct/column_guide.dart';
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
    expect(steps.length, 15);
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
    expect(find.text('19 STEPS'), findsOneWidget);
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
    expect(find.text('15 STEPS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
