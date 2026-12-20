import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/main.dart';

void main() {
  testWidgets('home screen opens and marks the built modules ready',
      (WidgetTester tester) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    // The splash comes first; the home is one tap behind it.
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Slabs'), findsOneWidget);
    expect(find.textContaining('READY'), findsNWidgets(5));
    expect(find.textContaining('NOT AVAILABLE'), findsNWidgets(3));
    await tester.dragUntilVisible(
      find.textContaining('NOT VERIFIED'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    expect(find.textContaining('NOT VERIFIED'), findsOneWidget);
  });

  testWidgets('slab screen opens from its entry', (WidgetTester tester) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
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
