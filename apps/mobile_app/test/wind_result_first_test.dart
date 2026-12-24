import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

// The sheet used to open on twelve inputs and put its numbers under all of
// them: with every input set, the first computed row sat below the fold. It
// opens on its result now, and the form is grouped so a section reads as a
// section.
//
// The rules these cases hold: the numbers are on the first screen, a pick fills
// a tile the moment it is made, and the space between two sections is visibly
// larger than the space between two fields.

Future<void> _pump(WidgetTester tester, {double width = 360}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(appFrame(const WindScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'the page opens on its numbers, above the list of what is missing',
    (tester) async {
      await _pump(tester);

      // Three tiles, at the top, before anything else on the sheet.
      final v = tester.getRect(find.text('V')).top;
      final panel = tester.getRect(find.textContaining('What is not set')).top;
      final form = tester.getRect(find.text('Design method')).top;
      expect(v, lessThan(panel));
      expect(v, lessThan(form));
      expect(
        v,
        lessThan(200),
        reason: 'the strip is the first thing on the sheet',
      );

      // With nothing set the tiles are empty, and the strip says what to do next
      // rather than only how much is missing.
      expect(find.text('—'), findsNWidgets(3));
      expect(find.textContaining('Next: the design method'), findsOneWidget);
    },
  );

  testWidgets('a pick fills a tile, and the next one is named', (tester) async {
    await _pump(tester);
    expect(find.text('33'), findsNothing);

    await tester.tap(find.text('Site, for the basic wind speed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cairo'));
    await tester.pumpAndSettle();

    // The table's value is on the strip as soon as the row is picked: 33 m/s
    // for Cairo, and the name of the row it came from under it.
    expect(find.text('33'), findsOneWidget);
    expect(find.text('Cairo'), findsNWidgets(2));
    // The design method is still unset, so the strip names that as the next
    // one, and the count under it moves with every pick.
    expect(find.textContaining('Next: the design method'), findsOneWidget);
  });

  testWidgets(
    'a section is further from the next than a field is from its own',
    (tester) async {
      await _pump(tester);
      final site = tester.getRect(find.text('THE SITE')).top;
      final design = tester.getRect(find.text('Design method')).top;
      final siteToSite = tester
          .getRect(find.text('Site, for the basic wind speed'))
          .top;
      final building = tester.getRect(find.text('THE BUILDING')).top;

      final headerToField = design - site;
      final blockHeight = siteToSite - design;
      final sectionGap = building - tester.getRect(find.text('Exposure')).top;

      // Measured at 360 dp: 28 px from a header to its first field, 90.5 px for
      // the first field's block, and 142 px from the last field of one section to
      // the next section's header. The gap between sections is the larger one.
      expect(headerToField, lessThan(40));
      expect(blockHeight, lessThan(100));
      expect(sectionGap, greaterThan(100));
    },
  );
}
