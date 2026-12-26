// The trolley's position is set by the reader, not only swept: the slider, the
// number box beside it and a finger on the chart write one value, and the
// response at that position is printed beside the drawing.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/influence/influence_screen.dart';

import 'app_frame.dart';

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('the trolley can be placed, and the value follows the place', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 4000 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('three spans').first);
    await t.pump(const Duration(seconds: 1));

    expect(
      find.text('Trolley position'),
      findsOneWidget,
      reason: 'the position control is on the card',
    );
    expect(find.byKey(const ValueKey('trolley-chart')), findsOneWidget);

    String valueText() => t
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data ?? '')
        .firstWhere((s) => s.startsWith('Value at this position:'));

    final before = valueText();

    // A finger on the chart moves the trolley and the printed value changes.
    final chart = find.byKey(const ValueKey('trolley-chart'));
    await t.dragFrom(t.getCenter(chart), const Offset(120, 0));
    await t.pump(const Duration(seconds: 1));
    expect(
      valueText(),
      isNot(before),
      reason: 'the value follows the position',
    );

    await t.pump(const Duration(seconds: 2));
  });
}
