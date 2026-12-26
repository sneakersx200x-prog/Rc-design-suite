// The support types are on the screen in words, and a changed beam can be put
// back. A tap on a support used to change the model with nothing said: the
// numbers moved and the reader read the change as an arithmetic error.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/influence/influence_screen.dart';

import 'app_frame.dart';

String text(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? '')
    .where((s) => s.isNotEmpty)
    .join(' | ');

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('every support says what it is, and the beam can be put back', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2400 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));

    await t.tap(find.text('three spans').first);
    await t.pump(const Duration(seconds: 1));

    expect(text(t), contains('A · pinned'));
    expect(text(t), contains('B · on rollers'));
    expect(text(t), contains('C · on rollers'));
    expect(text(t), contains('D · on rollers'));
    expect(find.byKey(const ValueKey('restore-symmetric-beam')), findsNothing);
    expect(text(t), contains('RC: max 1.006'));

    await t.tap(find.byKey(const ValueKey('support-type-2')));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('fixed').last);
    await t.pump(const Duration(seconds: 1));

    expect(text(t), contains('C · fixed'));
    expect(text(t), isNot(contains('RC: max 1.006')));
    expect(
      find.byKey(const ValueKey('restore-symmetric-beam')),
      findsOneWidget,
    );

    await t.tap(find.byKey(const ValueKey('restore-symmetric-beam')));
    await t.pump(const Duration(seconds: 1));

    expect(text(t), contains('C · on rollers'));
    expect(text(t), contains('RC: max 1.006'));
    expect(find.byKey(const ValueKey('restore-symmetric-beam')), findsNothing);
    await t.pump(const Duration(seconds: 2));
  });
}
