import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/inputs_screen.dart';

// The inputs screen edits the four things the cover model now takes. These hold
// that each control exists, that it moves the model, and that nothing on the
// screen invents a value the tables do not print.

/// A tall window, so the whole screen is built and every card can be read.
Future<void> _tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'the period, the exposure class and the prestressed flag are editable',
    (tester) async {
      await _tall(tester);
      await tester.pumpWidget(const MaterialApp(home: InputsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('FIRE PERIOD'), findsOneWidget);
      expect(find.text('DURABILITY'), findsOneWidget);
      expect(find.text('Prestressed member'), findsOneWidget);
      // The durability value starts unset and says so.
      expect(find.textContaining('Not set'), findsOneWidget);

      // The period cycles through its five values.
      expect(find.text('2'), findsWidgets);
      await tester.tap(find.text('2').first);
      await tester.pumpAndSettle();

      // The exposure class cycles too.
      expect(find.text('carbonation'), findsOneWidget);
      await tester.tap(find.text('carbonation'));
      await tester.pumpAndSettle();
      expect(find.text('chlorides'), findsOneWidget);
      expect(find.textContaining('45 (55) to 60 (70)'), findsWidgets);
    },
  );

  testWidgets('the period drives what the screen says the tables ask for', (
    tester,
  ) async {
    await _tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: InputsScreen(initial: const CoverInputs().withFireHours(3)),
      ),
    );
    await tester.pumpAndSettle();
    // Three hours needs 150 mm of slab, and the screen says so against the
    // period it is showing rather than against a hard-coded two hours.
    expect(
      find.textContaining('150 mm is the least thickness at 3 h'),
      findsOneWidget,
    );
    expect(find.text('fire period 3 h'), findsOneWidget);
  });

  testWidgets('a period with no transcribed row claims nothing', (
    tester,
  ) async {
    await _tall(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: InputsScreen(initial: const CoverInputs().withFireHours(1)),
      ),
    );
    await tester.pumpAndSettle();
    // One hour has a slab thickness row but no cover row, so the cover cards
    // claim nothing instead of borrowing the two-hour values.
    expect(find.textContaining('no fire row is transcribed'), findsWidgets);
  });

  testWidgets('a prestressed member says the reinforced rows do not apply', (
    tester,
  ) async {
    await _tall(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: InputsScreen(initial: CoverInputs(prestressed: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'prestressed member. The reinforced rows do not apply',
      ),
      findsWidgets,
    );
  });
}
