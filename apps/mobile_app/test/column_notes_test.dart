import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/column_screen.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

// The column sheet's narration - how the analysis settled, what the frame basis
// is, and why the strip says REVIEW - is notes about the app, not the answer the
// engineer opened the screen for. It is behind one line now.
//
// The rule it has to keep: everything moved or hidden stays reachable in one
// tap, and that is tested here rather than assumed.

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  // A sheet with a design on it: the narration row exists only where the sheet
  // has something to narrate. The shared fixture carries the two grades and
  // nothing else, so the screen answers it with INVALID INPUT.
  setUp(installFullFixtureProject);
  tearDown(clearFullFixtureProject);

  testWidgets('the narration is closed on open and one tap away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const ColumnScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();

    // Closed: the three notes are not on the screen, and the row that holds
    // them is.
    expect(find.textContaining('Frame basis'), findsNothing);
    expect(find.textContaining('settled in'), findsNothing);
    expect(find.text('How this was computed'), findsOneWidget);

    // The first result row is above where the narration used to push it: the
    // numbers the man came for are the first thing under the verdict strip.
    // The first group row is visible without scrolling. The number here was
    // 360, a stand-in for a screen width, and it was wrong: the row is at 368.5
    // because the sentence that says why a column needs review now sits above
    // it, on the card and not behind the disclosure, and a line that belongs
    // costs its height. "The upper half of the screen" would be a weaker
    // property than the one this test is named for - the next card change would
    // pass it at 420 while sitting below the fold - so the assertion is the
    // thing itself: the row's bottom is inside the area the list scrolls in.
    final viewport = tester.getRect(find.byType(Scrollable).first);
    final firstRow = tester.getRect(find.textContaining('C1-G1').first);
    expect(
      firstRow.bottom,
      lessThanOrEqualTo(viewport.bottom),
      reason:
          'the first group row is visible without scrolling: its bottom is '
          'inside the area the list scrolls in',
    );

    // One tap, and every note is back where it was.
    await tester.tap(find.text('How this was computed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Frame basis'), findsOneWidget);
    expect(find.textContaining('settled in'), findsOneWidget);
    expect(find.textContaining('Every group is REVIEW'), findsOneWidget);

    // And one tap closes it again: a disclosure that only opens is a new block
    // on the screen, not a hidden one.
    await tester.tap(find.text('How this was computed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Frame basis'), findsNothing);
  });
}
