import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

// The red panel that lists what the project has not set is a diagnostic, and on
// the wind sheet it was ten boxed lines plus a heading and a closing sentence
// between the header and the first input.
//
// The count is the fact he needs at a glance; the names are what he opens when
// he is ready to type them. The rule it has to keep: everything hidden stays
// reachable in one tap, and it closes again.

void main() {
  testWidgets('the unset list is closed on open and one tap away', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const WindScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();

    // Closed: the count is on the screen, the names are not in the tree.
    expect(find.textContaining('What is not set'), findsOneWidget);
    expect(find.text('the design method'), findsNothing);
    expect(find.text('the exposure'), findsNothing);

    // The first input sits where it can be seen without scrolling past a list
    // of what is missing. The sheet's answer strip is above both of them now,
    // which is where the result belongs, so the input moved down by its height.
    final firstInput = tester.getRect(find.text('Design method').first).top;
    expect(firstInput, lessThan(400));

    await tester.tap(find.textContaining('What is not set'));
    await tester.pumpAndSettle();
    expect(find.text('the design method'), findsOneWidget);
    expect(find.text('the exposure'), findsOneWidget);

    await tester.tap(find.textContaining('What is not set'));
    await tester.pumpAndSettle();
    expect(find.text('the design method'), findsNothing);
  });
}
