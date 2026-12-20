// Selection behaviour on the columns screen. The drawing and the detail card
// both read the selected row's own result, so a tap has to move them together,
// and the screen opens on the governing column rather than an arbitrary one.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rc_design_suite_app/column_engine.dart';
import 'package:rc_design_suite_app/column_screen.dart';
import 'package:rc_design_suite_app/painters.dart';

String _paintedCode(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ColumnRebarPainter));
  return (paint.painter as ColumnRebarPainter).group.code;
}

void main() {
  testWidgets('opens on the governing column and follows a tap',
      (tester) async {
    final design = workbookDesign();
    var worst = design.groups.first;
    var worstU = 0.0;
    for (final g in design.groups) {
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worstU) {
        worstU = u;
        worst = g;
      }
    }

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();

    expect(_paintedCode(tester), worst.code);

    final other = design.groups.firstWhere((g) => g.code != worst.code);
    await tester.tap(find.text(other.code).first);
    await tester.pumpAndSettle();

    expect(_paintedCode(tester), other.code);
  });

  testWidgets('the detail card names the selected column', (tester) async {
    final design = workbookDesign();
    final target = design.groups[3];

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: ColumnScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(target.code).first);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('تفصيل ${target.code}'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('تفصيل ${target.code}'), findsOneWidget);
  });
}
