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
    expect(find.textContaining('Slabs'), findsWidgets);
    expect(find.textContaining('EVALUATOR'), findsNWidgets(1));
    expect(find.textContaining('OWN ENGINE'), findsNWidgets(4));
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
    // One slabs screen now: the module tile and the card both open it, and it
    // opens on the panel list.
    await tester.tap(find.textContaining('Slabs').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('PANELS'), findsWidgets);
    // The panel table is the screen's last tab.
    await tester.tap(find.text('RESULTS'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.textContaining('Panel table'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    expect(find.textContaining('Panel table'), findsOneWidget);
  });
}
