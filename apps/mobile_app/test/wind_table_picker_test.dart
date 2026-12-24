import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

// Two picks are tables rather than chips: the site is 22 rows of table (7-1),
// each with the speed the table gives it, and the ground topography is seven
// rows of table (7-2) whose labels are the code's own sentences.
//
// Drawn as chips they were 269 px of form at 390 dp and 329 at 360 for the
// site, and 179 px for the topography at both widths - which pushed the first
// numeric input off the screen, the input that had to be typed before anything
// below it could be computed.
//
// So the form carries the answer and the table opens on a tap. The rule these
// cases hold: nothing is lost by hiding it (every row and its number are one
// tap away, and the long table is searchable by name or number), and the form
// gets short enough that 'Building height' is on the screen without scrolling.

const _sites = [
  'Marsa Matrouh',
  'El Dabaa',
  'El Zafarana',
  'El Salloum',
  'Ras Sedr',
  'Ain Sokhna',
  'Aswan',
  'Assiut',
  'Hurghada',
  'Abu Sweir',
  'Alexandria',
  'The coastal areas',
  'Cairo',
  'Dakhla',
  'Siwa',
  'Luxor',
  'Minya',
  'Fayoum',
  'Tanta',
  'El Tahrir district',
  'Damanhour',
  'Mansoura',
];

Future<void> _pump(WidgetTester tester, {double width = 390}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(appFrame(const WindScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the site is a field on the form, not 22 chips', (tester) async {
    await _pump(tester, width: 360);

    // Nothing of the table is on the form: one field, saying it is not set.
    for (final s in _sites) {
      expect(find.text(s), findsNothing, reason: '$s is on the form');
    }
    expect(find.text('not chosen'), findsWidgets);
    expect(find.text('Site, for the basic wind speed'), findsOneWidget);

    // The point of the change: the first numeric input is on the screen
    // without scrolling. Measured 704 px of 744 at 360 dp.
    final height = tester.getRect(find.text('Building height'));
    expect(height.top, lessThan(744));
  });

  testWidgets('one tap opens the table: 22 rows, each with its speed', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Site, for the basic wind speed'));
    await tester.pumpAndSettle();

    // The sheet says how many rows it holds, so a row that failed to build is
    // a number that disagrees with the table.
    expect(find.textContaining('22 rows'), findsOneWidget);

    // The speeds are the reason the list is worth opening: 42 m/s is the worst
    // band and three sites carry it.
    expect(find.text('Marsa Matrouh'), findsOneWidget);
    expect(find.text('42 m/s'), findsNWidgets(3));

    // The last row is reachable by scrolling, which is the whole list.
    await tester.scrollUntilVisible(
      find.text('Mansoura'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Mansoura'), findsOneWidget);
    expect(find.text('30 m/s'), findsWidgets);
  });

  testWidgets('the search finds a site by the name he knows', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Site, for the basic wind speed'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('table-search')), 'cairo');
    await tester.pumpAndSettle();

    expect(find.text('Cairo'), findsOneWidget);
    expect(find.text('33 m/s'), findsOneWidget);
    expect(find.text('Alexandria'), findsNothing);
    expect(find.textContaining('1 rows'), findsOneWidget);

    // A speed is a search too, because the table is organised by it.
    await tester.enterText(find.byKey(const ValueKey('table-search')), '42');
    await tester.pumpAndSettle();
    expect(find.textContaining('3 rows'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('table-search')),
      'nowhere',
    );
    await tester.pumpAndSettle();
    expect(find.text('Nothing in the table matches that.'), findsOneWidget);
  });

  testWidgets('choosing a site closes the table and sets the field', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.textContaining('10 inputs still to set'), findsOneWidget);

    await tester.tap(find.text('Site, for the basic wind speed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cairo'));
    await tester.pumpAndSettle();

    // The table is gone and the form carries the answer, with its speed. The
    // name is on the form twice on purpose: once as the field's value and once
    // under the V tile on the strip at the top of the page.
    expect(find.text('The site, from table (7-1)'), findsNothing);
    expect(find.text('Cairo'), findsNWidgets(2));
    expect(find.text('33 m/s'), findsOneWidget);

    // The site stopped being one of the things the sheet cannot compute.
    expect(find.textContaining('9 inputs still to set'), findsOneWidget);
  });

  testWidgets('the field and the table fit 360 dp at 1.5 text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, width: 360);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Site, for the basic wind speed'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const ValueKey('table-search')), 'a');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the ground topography is a field too, and keeps its C_t', (
    tester,
  ) async {
    await _pump(tester, width: 360);

    // Not on the form: seven sentences would be seven rows of chips.
    expect(
      find.text('Flat, slope not over 5 percent for a radius of at least 1 km'),
      findsNothing,
    );

    await tester.tap(find.text('Ground topography'));
    await tester.pumpAndSettle();

    expect(find.textContaining('7 rows'), findsOneWidget);
    // Seven rows are read at a glance, so this sheet has no search field.
    expect(find.byKey(const ValueKey('table-search')), findsNothing);
    expect(find.text('C_t 1.00'), findsNWidgets(2));
    expect(find.text('C_t 1.80'), findsNWidgets(2));

    await tester.tap(find.text('Mountain peaks and the tops of cliffs'));
    await tester.pumpAndSettle();

    // The field carries the row he chose and the coefficient it gave. The row
    // is named twice: on the field and under the C_t tile on the strip.
    expect(
      find.text('Mountain peaks and the tops of cliffs'),
      findsNWidgets(2),
    );
    expect(find.text('C_t 1.80'), findsOneWidget);
    expect(find.textContaining('9 inputs still to set'), findsOneWidget);
  });

  testWidgets('a long row on the field does not run off a 360 dp screen', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, width: 360);

    await tester.tap(find.text('Ground topography'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mountain peaks and the tops of cliffs'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final row = tester.getRect(
      find.text('Mountain peaks and the tops of cliffs').first,
    );
    expect(row.right, lessThanOrEqualTo(360));
  });
}
