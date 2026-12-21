import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/new_project_screen.dart';

// A fresh install with no workbook has to reach a project, and the project has
// to be his geometry as a starting point he can change, not an empty form and
// not a claim about his building.

void main() {
  testWidgets('the new project form opens on his own geometry, labelled as a start',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: NewProjectScreen()));
    await tester.pumpAndSettle();

    expect(find.text('New project'), findsOneWidget);
    // Every field is there and prefilled.
    expect(find.text('Bays along X, metres'), findsOneWidget);
    expect(find.text('Bays along Y, metres'), findsOneWidget);
    expect(find.text('Floors'), findsOneWidget);
    expect(find.text('Storey height, metres'), findsOneWidget);
    expect(find.text('Design load, kN/m²'), findsOneWidget);
    expect(find.text('5, 5, 5'), findsOneWidget);
    expect(find.text('6, 6'), findsOneWidget);
    // And it says what those numbers are.
    expect(find.textContaining('starting point, not a claim'), findsOneWidget);
    expect(find.textContaining('no workbook is read'), findsOneWidget);
  });

  testWidgets('an empty name is refused rather than saved', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: NewProjectScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.text('Create the project'));
    await tester.pumpAndSettle();
    expect(find.textContaining('needs a name'), findsOneWidget);
  });
}
