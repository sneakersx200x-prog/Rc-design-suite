import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/value_row.dart';

// One value, two ways to set it.
//
// The point of the widget is that the slider and the field are the same number:
// the slider reports while it moves, the field reports while he types, and
// neither keeps a copy the other cannot see. A slider that only reported on
// release would fail the first test; a field that did not move the slider would
// fail the second.

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    ),
  ),
);

void main() {
  test('Arabic-Indic digits are read as numbers', () {
    expect(parseNumber('٦٫٥'), 6.5);
    expect(parseNumber('١٢٥٠'), 1250);
    expect(parseNumber(' ٤ '), 4);
    expect(parseNumber('abc'), isNull);
    expect(parseNumber(''), isNull);
    expect(parseNumber('-'), isNull);
    // A thousands separator is not a decimal point and must not end the number.
    expect(parseNumber('١٬٥٠٠'), 1500);
  });

  test('a value prints without trailing zeros', () {
    expect(formatNumber(6), '6');
    expect(formatNumber(6.5), '6.5');
    expect(formatNumber(6.25), '6.25');
    expect(formatNumber(0.1 + 0.2), '0.3');
  });

  testWidgets('the slider reports while it moves, not only on release', (
    tester,
  ) async {
    final seen = <double>[];
    await tester.pumpWidget(
      _host(
        ValueRow(
          label: 'البحر',
          value: 5,
          min: 0,
          max: 10,
          unit: 'm',
          onChanged: seen.add,
        ),
      ),
    );
    expect(find.byType(Slider), findsOneWidget);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Slider)),
    );
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    final afterFirstMove = seen.length;
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    final afterSecondMove = seen.length;
    await gesture.up();
    await tester.pump();

    // A value was reported before the finger was lifted, and again on the next
    // move: that is the difference between a slider that follows the thumb and
    // one that waits for the release.
    expect(afterFirstMove, greaterThan(0));
    expect(afterSecondMove, greaterThan(afterFirstMove));
  });

  testWidgets('typing in the box moves the same number the slider holds', (
    tester,
  ) async {
    final seen = <double>[];
    await tester.pumpWidget(
      _host(
        ValueRow(
          label: 'البحر',
          value: 5,
          min: 0,
          max: 10,
          unit: 'm',
          onChanged: seen.add,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '7.5');
    await tester.pump();
    expect(seen.last, 7.5);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, closeTo(7.5, 1e-9));
  });

  testWidgets(
    'a typed number outside the range is kept, the thumb stops at the end',
    (tester) async {
      final seen = <double>[];
      await tester.pumpWidget(
        _host(
          ValueRow(
            label: 'عمق الكمرة',
            value: 600,
            min: 300,
            max: 1200,
            unit: 'mm',
            onChanged: seen.add,
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '1564');
      await tester.pump();
      expect(seen.last, 1564);
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.value, 1200);
      // The number he typed is still what the field shows.
      expect(find.text('1564'), findsOneWidget);
    },
  );

  testWidgets(
    'a field-backed row keeps what was typed, even when it is not a number',
    (tester) async {
      final controller = TextEditingController(text: '6.0');
      final seen = <double>[];
      await tester.pumpWidget(
        _host(
          ValueRow.field(
            label: 'البحر',
            controller: controller,
            min: 2,
            max: 15,
            unit: 'm',
            onChanged: seen.add,
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      // Nothing is reported for an empty field: the screen decides what an empty
      // input means, and it is not this widget's call to invent a number.
      expect(seen, isEmpty);
      expect(controller.text, '');
    },
  );
}
