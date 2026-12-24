// A new project, before anything is entered.
//
// The column sheet read the first group of a design that had no groups and
// threw a RangeError, so opening Columns on a project with no spans or no
// storeys closed the app. This is the one moment a reader has done nothing
// wrong yet, and the sheet has one honest thing to say: there is no column to
// design until the plan has a span.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_screen.dart';

void main() {
  testWidgets('an empty project says so instead of throwing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('No column is designed yet'), findsOneWidget);
  });
}
