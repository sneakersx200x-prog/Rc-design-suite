import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/combined_footing_screen.dart';

import 'app_frame.dart';

// The combined footing already opened on its results - five sections of them -
// but the governing ratio was one row of twelve inside the first section, and
// four ratios are spread across four sections. A reader who stops at BEARING
// believes the bearing ratio is the answer.
//
// The answer tab opens on the three numbers now: the worst of the four ratios
// and its name, the bearing ratio, and the size the ratios decided.

Future<void> _pump(
  WidgetTester tester, {
  double width = 360,
  double scale = 1.0,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(appFrame(const CombinedFootingScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'the strip is above the first section, and names the worst ratio',
    (tester) async {
      await _pump(tester);

      final governing = tester.getRect(find.text('Governing')).top;
      final bearing = tester.getRect(find.text('BEARING')).top;
      expect(governing, lessThan(bearing));

      // The worst of the four, and its name under it: on the starter footing the
      // bearing ratio is the governing one, and the strip says so instead of
      // leaving the reader to compare four sections.
      expect(find.text('0.998'), findsWidgets);
      expect(find.text('bearing'), findsOneWidget);
      expect(
        find.textContaining('All four ratios are within 1.00'),
        findsOneWidget,
      );
    },
  );

  testWidgets('every ratio is still in its own section', (tester) async {
    await _pump(tester);
    // The strip is a summary, not a replacement: the four rows that carry the
    // ratios are still where they were, further down the same tab.
    expect(find.text('q max / q allowable'), findsWidgets);
    for (final label in const [
      'q_u / q_cu, length',
      'q_u / q_cu, transverse',
      'q_up / q_cup',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('the strip fits a 360 dp phone at 1.5 text', (tester) async {
    await _pump(tester, scale: 1.5);
    expect(tester.takeException(), isNull);
    final size = tester.getRect(find.text('Size'));
    expect(size.right, lessThanOrEqualTo(360));
  });
}
