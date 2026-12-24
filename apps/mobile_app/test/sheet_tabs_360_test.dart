import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/sheet_scaffold.dart';

import 'app_frame.dart';

// The tab bar is on every sheet, and it is the first thing read on all of them.
// At 360 dp with the system text at 1.5 the five-tab bar cut 'DRAWINGS' at the
// edge and put 'INPUTS' past it: the last tab existed and could not be seen.
//
// A partial tab at the edge is not an affordance on a phone, it is a defect
// that looks like a design. Every tab is on the screen at every text size, and
// that is what this holds.

Future<List<int>> _pumpTabs(
  WidgetTester tester,
  List<String> tabs, {
  double width = 360,
  double scale = 1.5,
}) async {
  final tapped = <int>[];
  tester.view.physicalSize = Size(width, 200);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    appFrame(
      Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SheetTabs(tabs: tabs, index: 0, onTap: tapped.add),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tapped;
}

void main() {
  const five = ['SPACE', 'DESIGN', 'STEEL', 'DRAWINGS', 'INPUTS'];

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('all five tabs are on a 360 dp screen at $scale text', (
      tester,
    ) async {
      await _pumpTabs(tester, five, scale: scale);
      expect(tester.takeException(), isNull);

      for (final label in five) {
        final f = find.text(label);
        expect(f, findsOneWidget, reason: '$label is not drawn');
        final r = tester.getRect(f);
        expect(
          r.left,
          greaterThanOrEqualTo(0),
          reason: '$label starts off-screen',
        );
        expect(
          r.right,
          lessThanOrEqualTo(360),
          reason:
              '$label runs off the right edge: ${r.right.toStringAsFixed(1)}',
        );
        expect(
          r.width,
          greaterThan(0),
          reason: '$label is squeezed to nothing',
        );
      }
    });
  }

  testWidgets('the last tab is reachable, not only visible', (tester) async {
    final tapped = await _pumpTabs(tester, five);
    await tester.tap(find.text('INPUTS'));
    await tester.pumpAndSettle();
    expect(tapped, [4]);
  });

  testWidgets('four tabs at 2.0 text still fit', (tester) async {
    await _pumpTabs(tester, const [
      'COLUMN M–N',
      'BIAXIAL',
      'BEAMS',
      'WALLS',
    ], scale: 2.0);
    expect(tester.takeException(), isNull);
    final last = tester.getRect(find.text('WALLS'));
    expect(last.right, lessThanOrEqualTo(360));
  });
}
