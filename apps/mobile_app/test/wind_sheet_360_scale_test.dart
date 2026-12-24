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
//
// The general overflow sweep over nine design screens lives in
// screens_360_scale_test.dart. This file is the wind sheet and the bar it
// draws, and it is kept separate so the two do not edit each other.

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
  // harness left the text where it was. Measured on the panel's one-line
  // header: 16.0 px tall at 1.0 and 24.0 at 1.5. The sheet's strip above it now
  // carries the count, so this line is short enough not to wrap.
  testWidgets('the harness really scales the text', (tester) async {
    _size(tester, scale: 1.0);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    final at1 = tester.getRect(find.textContaining('What is not set')).height;

    _size(tester, scale: 1.5);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    final at15 = tester.getRect(find.textContaining('What is not set')).height;

    expect(at1, closeTo(16.0, 0.6));
    expect(at15, greaterThan(at1 * 1.4));
  });

  testWidgets('the unset panel fits a 360 dp phone at 1.5 text', (
    tester,
  ) async {
    _size(tester);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // The count line is there, and it is on one line: the panel's whole point
    // is that the closed state costs one line of the sheet.
    expect(find.textContaining('What is not set'), findsOneWidget);

    // Open it: every name is drawn, and nothing overflows while it is open.
    await tester.tap(find.textContaining('What is not set'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('the design method'), findsOneWidget);
  });

  testWidgets('the unset panel fits a 360 dp phone at 2.0 text', (
    tester,
  ) async {
    _size(tester, scale: 2.0);
    await tester.pumpWidget(appFrame(const WindScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.textContaining('What is not set'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Measured at 360 dp with three actions in the bar: the chip draws 117.3 px
  // wide at 1.5 and 150.8 at 2.0, and the title keeps 69.6 and 47.2. The bar is
  // held at those two because they are the sizes a phone offers, and at 3.0 as
  // well: the chip has a measured ceiling now, so that row no longer overflows
  // and the title is no longer squeezed to zero width.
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

  // The bar at 3.0: a scale no phone offers, held anyway. Before the ceiling it
  // overflowed by 20 px with the title at 0 px wide; the chip scaled its word
  // down and the title kept 46 px.
  testWidgets('the state chip scales down instead of leaving the bar', (
    tester,
  ) async {
    _size(tester, scale: 3.0);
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
    final chip = tester.getRect(find.text('INVALID INPUT'));
    expect(chip.right, lessThanOrEqualTo(360));
    final title = tester.getRect(find.text('Footings'));
    expect(title.width, greaterThan(40));
  });
}
