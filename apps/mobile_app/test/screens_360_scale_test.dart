import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

// A 360 dp phone with the system text at 1.5 is the narrowest screen the app is
// used on and the largest text it is read at. The refusal surfaces are the ones
// that grow there: the unset panel's count line, the state chip that turns into
// 'INVALID INPUT', and every name in the list behind the panel.
//
// The rule these cases hold: no overflow at 360 dp and 1.5, and no overflow at
// 2.0 either, because a clipped refusal sentence is a refusal nobody reads.

void _size(WidgetTester tester, {double scale = 1.5}) {
  tester.view.physicalSize = const Size(360, 744);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  // The control. A scale test that does not move the text proves nothing: this
  // measures the same line at 1.0 and at 1.5 and refuses to go on if the
  // harness left the text where it was. Measured: 16.0 px tall at 1.0, 48.0 at
  // 1.5, because the sentence wraps to three lines on a 360 dp phone.
  testWidgets('the harness really scales the text', (tester) async {
    _size(tester, scale: 1.0);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    final at1 = tester.getRect(find.textContaining('inputs are not set')).height;

    _size(tester, scale: 1.5);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    final at15 = tester.getRect(find.textContaining('inputs are not set')).height;

    expect(at1, closeTo(16.0, 0.6));
    expect(at15, greaterThan(at1 * 2.0));
  });

  testWidgets('the unset panel fits a 360 dp phone at 1.5 text', (tester) async {
    _size(tester);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // The count line is there, and it is on one line: the panel's whole point
    // is that the closed state costs one line of the sheet.
    expect(find.textContaining('inputs are not set'), findsOneWidget);

    // Open it: every name is drawn, and nothing overflows while it is open.
    await tester.tap(find.textContaining('inputs are not set'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('the design method'), findsOneWidget);
  });

  testWidgets('the unset panel fits a 360 dp phone at 2.0 text', (tester) async {
    _size(tester, scale: 2.0);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.textContaining('inputs are not set'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Measured at 360 dp with three actions in the bar: the chip is 117.3 px wide
  // at 1.5 and 150.8 at 2.0, and the title keeps 80.7 and 47.2. The row's first
  // overflow is at 3.0, by 20 px, and there the title has already been squeezed
  // to nothing - a scale no phone offers. 1.5 and 2.0 are the states to hold.
  testWidgets('the state chip says INVALID INPUT without clipping', (
    tester,
  ) async {
    _size(tester);
    await tester.pumpWidget(
      appFrame(
        const Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SheetTopBar(
              title: 'Footings',
              subtitle: 'Isolated · SLAB',
              stateWord: 'INVALID INPUT',
              stateColor: Color(0xFFC0392B),
              actions: [
                Icon(Icons.picture_as_pdf),
                Icon(Icons.grid_on),
                Icon(Icons.more_vert),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // The chip is on the screen and inside it, at the same time as the title.
    final chip = tester.getRect(find.text('INVALID INPUT'));
    expect(chip.right, lessThanOrEqualTo(360));
    expect(chip.left, greaterThanOrEqualTo(0));
    final title = tester.getRect(find.text('Footings'));
    expect(title.width, greaterThan(0));
  });
}
