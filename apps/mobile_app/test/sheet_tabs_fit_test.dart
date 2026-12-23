// The tab bar has to keep its words on a small phone at large text.
//
// Equal shares plus an ellipsis turned "COLUMN M-N" into "COLUMN..." at 360 dp
// and 1.5 text. A tab he cannot read is a tab he cannot use, so the bar
// measures its labels first and scrolls instead of cutting them.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/sheet_scaffold.dart';

import 'app_frame.dart';

const _labels = ['COLUMN M–N', 'BIAXIAL', 'BEAMS', 'WALLS'];

Widget _bar({required double width, required double textScale}) => MediaQuery(
  data: MediaQueryData(
    size: Size(width, 640),
    textScaler: TextScaler.linear(textScale),
  ),
  child: appFrame(
    Scaffold(
      body: SizedBox(
        width: width,
        child: SheetTabs(tabs: _labels, index: 0, onTap: (_) {}),
      ),
    ),
  ),
);

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('every label is drawn in full at 360 dp, text $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_bar(width: 360, textScale: scale));
      await tester.pumpAndSettle();

      for (final label in _labels) {
        expect(find.text(label), findsOneWidget, reason: '$label at $scale');
      }
      // Cut text is the failure this guards: no label may be ellipsised.
      for (final label in _labels) {
        final text = tester.widget<Text>(find.text(label));
        expect(
          text.overflow,
          isNot(TextOverflow.ellipsis),
          reason: '$label at $scale',
        );
      }
      // And the bar can reach the last tab by scrolling when it does not fit.
      final scroller = find.byType(SingleChildScrollView);
      if (scroller.evaluate().isNotEmpty) {
        await tester.dragUntilVisible(
          find.text(_labels.last),
          scroller.first,
          const Offset(-40, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text(_labels.last).hitTestable(), findsWidgets);
      }
    });
  }

  testWidgets('on a wide screen the tabs still share the bar equally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_bar(width: 900, textScale: 1.0));
    await tester.pumpAndSettle();

    // Nothing to scroll: the bar fits, so it is the plain equal-share row.
    expect(find.byType(SingleChildScrollView), findsNothing);
    for (final label in _labels) {
      expect(find.text(label), findsOneWidget);
    }
  });
}
