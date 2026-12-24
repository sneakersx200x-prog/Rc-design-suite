import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/column_screen.dart';

import 'app_frame.dart';

// The column sheet's narration - how the analysis settled, what the frame basis
// is, and why the strip says REVIEW - is notes about the app, not the answer the
// engineer opened the screen for. It is behind one line now.
//
// The rule it has to keep: everything moved or hidden stays reachable in one
// tap, and that is tested here rather than assumed.

void main() {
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
    // The first group row sits in the upper half of the screen. The number was
    // 360, which stood in for "the upper half" on this 844-high view; the review
    // reason line now sits above the disclosure - deliberately, because a
    // sentence that says a column needs review is the reason the status exists
    // and not detail to hide - and its height puts the row at 368.5. The
    // assertion is the half of the screen it names, not the number that used to
    // approximate it, and the row is still above the fold.
    final half =
        tester.view.physicalSize.height / tester.view.devicePixelRatio / 2;
    final firstRow = tester.getRect(find.textContaining('C1-G1').first).top;
    expect(
      firstRow,
      lessThan(half),
      reason: 'the first group row sits in the upper half of the screen',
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
