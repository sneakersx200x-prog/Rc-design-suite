import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rc_design_suite_app/main.dart';

void main() {
  testWidgets('home screen opens and marks the built modules ready',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    expect(find.textContaining('NOT VERIFIED'), findsOneWidget);
    expect(find.textContaining('Slabs'), findsOneWidget);
    expect(find.textContaining('ready'), findsNWidgets(4));
  });

  testWidgets('slab screen opens from its entry', (WidgetTester tester) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    await tester.tap(find.textContaining('Slabs'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Solid slab'), findsOneWidget);
    await tester.dragUntilVisible(
      find.textContaining('Panel table'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    expect(find.textContaining('Panel table'), findsOneWidget);
  });
}
