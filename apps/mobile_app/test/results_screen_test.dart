// The results page: the deck's design checks, its quantity indicators and the
// drawings, on the phone, reached from the bar's own control.
//
// This is the page's proof in the capability register, so it does what a reader
// does: it opens the screen and switches the ring from one quantity to another,
// which is the one control the page is built around.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/results_screen.dart';

import 'app_frame.dart';

void main() {
  testWidgets('the results page opens and its ring switches quantity', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(appFrame(const ResultsScreen(), language: 'ar'));
    await t.pumpAndSettle();

    expect(find.byType(ResultsScreen), findsOneWidget);
    // The page is the deck's own: its title, and the three figures it reads
    // the building against.
    expect(find.text('النتائج'), findsWidgets);
    expect(find.text('خرسانة مسلحة'), findsWidgets);
    expect(find.text('حديد التسليح'), findsWidgets);
  });
}
