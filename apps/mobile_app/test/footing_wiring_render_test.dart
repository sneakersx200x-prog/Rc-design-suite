// The footings screen as it is now: designed from the app's own columns, on the
// engine, with no workbook anywhere.
//
// The three renders this file used to compare against were captured when the
// screen designed on a 250 kPa allowable that nobody had entered - table (3-16),
// which the number register refuses. The default is gone, so those pictures
// showed a design that must no longer appear. What is asserted now is the
// behaviour: the refusal while an input is missing, and the design once it is
// entered.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_screen.dart';

void main() {
  setUp(FootingsProject.resetShared);

  Future<void> pump(WidgetTester t, String tab) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FootingScreen(),
      ),
    );
    await t.pumpAndSettle();
    if (tab != 'FOOTINGS') {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
    }
  }

  testWidgets('footings, refused until the allowable is entered', (t) async {
    await pump(t, 'FOOTINGS');
    expect(find.textContaining('No footing is designed yet'), findsOneWidget);
    expect(find.textContaining('allowable bearing pressure'), findsWidgets);
  });

  testWidgets('footings, designed once the allowable is entered', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'FOOTINGS');
    expect(find.textContaining('No footing is designed yet'), findsNothing);
    // The four columns of the starter project, each with a size and a pressure.
    expect(find.textContaining('m   ·   t '), findsWidgets);
  });

  testWidgets('footings, the detail of the selected one', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'DETAIL');
    expect(find.textContaining('No footing is designed yet'), findsNothing);
  });

  testWidgets('footings, the inputs the design came from', (t) async {
    FootingsProject.shared.setAllowableBearing(200);
    await pump(t, 'INPUTS');
    expect(find.text('Haunch mm'), findsOneWidget);
  });
}
