import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/stairs_screen.dart';

import 'app_frame.dart';

// The stair sheet has to say, before any number, that this edition has no
// design clause for a stair. It said it in a paragraph: at 1.5 text on a 360 dp
// phone that was six lines, and it put 'THE ANSWER' at 286 px with the first
// number under it.
//
// The claim is the one line now and the reasoning is one tap behind it. The
// rule these cases hold: the claim is still read before the numbers, the full
// sentence is still there, and it is still one tap away.

Future<void> _pump(
  WidgetTester tester, {
  double width = 360,
  double scale = 1.5,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(appFrame(const StairsScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the claim is one line, and the answer is close behind it', (
    tester,
  ) async {
    await _pump(tester);

    final claim = find.textContaining('Not a code check');
    expect(claim, findsOneWidget);
    final claimHeight = tester.getRect(claim).height;
    expect(
      claimHeight,
      lessThan(80),
      reason: 'the claim is a line, not a paragraph',
    );

    // The reasoning is not on the screen until he asks for it.
    expect(
      find.textContaining('THE 2025 PRINT HAS NO DESIGN CLAUSE'),
      findsNothing,
    );

    // 240 is not a style number and it does not move for copy. At 360 dp and
    // 1.5 text a 844 dp phone's first screen holds the claim and the answer
    // without a scroll, and the answer has to be on it: the rule is that the
    // warning cannot push the number off the screen, which is the whole reason
    // the caveat became one row instead of a paragraph (it was at 286 px then).
    // Measured at 226 px when the claim ran to two lines. If a later claim runs
    // longer, the copy gets shorter - the bound does not grow, because a bound
    // that grows to fit the copy stops being a constraint and becomes a record
    // of whatever shipped.
    final answer = tester.getRect(find.text('THE ANSWER')).top;
    expect(answer, lessThan(240));

    // The claim is above the answer: it is still read before the numbers.
    expect(tester.getRect(claim).top, lessThan(answer));
  });

  testWidgets('one tap brings the whole sentence back', (tester) async {
    await _pump(tester);
    await tester.tap(find.textContaining('Not a code check'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('THE 2025 PRINT HAS NO DESIGN CLAUSE'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.textContaining('Not a code check'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('THE 2025 PRINT HAS NO DESIGN CLAUSE'),
      findsNothing,
    );
  });

  testWidgets('the sheet fits a 360 dp phone at 1.5 and 2.0 text', (
    tester,
  ) async {
    await _pump(tester, scale: 1.5);
    expect(tester.takeException(), isNull);
    await _pump(tester, scale: 2.0);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Not a code check'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
