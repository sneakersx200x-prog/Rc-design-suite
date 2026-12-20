// Selection behaviour on the footings screen: the plan and the detail card are
// both derived from the selected footing's result, and the screen opens on the
// footing that uses most of the allowable soil pressure.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rc_design_suite_app/footing_engine.dart';
import 'package:rc_design_suite_app/footing_screen.dart';
import 'package:rc_design_suite_app/painters.dart';

String _paintedCode(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is FootingResultPainter));
  return (paint.painter as FootingResultPainter).footing.code;
}

void main() {
  testWidgets('opens on the governing footing and follows a tap',
      (tester) async {
    final design = workbookFootings();
    final worst = design.results.reduce(
        (a, b) => a.utilisation >= b.utilisation ? a : b);

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();

    expect(_paintedCode(tester), worst.code);

    final other = design.results.firstWhere((f) => f.code != worst.code);
    await tester.tap(find.text(other.code).first);
    await tester.pumpAndSettle();

    expect(_paintedCode(tester), other.code);
  });

  testWidgets('the detail card names the selected footing', (tester) async {
    final design = workbookFootings();
    final target = design.results[2];

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(target.code).first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('تفصيل ${target.code}'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('تفصيل ${target.code}'), findsOneWidget);
  });
}
