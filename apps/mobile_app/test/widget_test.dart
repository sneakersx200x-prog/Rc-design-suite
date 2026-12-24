import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/launch_intro.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/main.dart';

// The opening film lies over the splash, so a test that wants the app behind it
// dismisses it first, exactly as a man does: one tap, or the failure path when
// there is no video platform at all, which is the case in a test.
Future<void> _openApp(WidgetTester tester) async {
  await tester.pumpWidget(const RcDesignSuiteApp());
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  if (find.byType(LaunchIntro).evaluate().isNotEmpty) {
    final state = tester.state<LaunchIntroState>(find.byType(LaunchIntro));
    if (state.overlayShown) {
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
  }
}

void main() {
  testWidgets('home screen opens and marks the built modules ready', (
    WidgetTester tester,
  ) async {
    await _openApp(tester);
    // The splash comes first; the home is one tap behind it.
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Slabs'), findsWidgets);
    // The module grid is below the cards, so the tiles are read after a scroll.
    await tester.dragUntilVisible(
      find.textContaining('Pile cap'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    // Every built tile is the app's own engine now: the Beams tile opens the
    // model's own lines, and the workbook is a comparison inside a line.
    expect(find.textContaining('EVALUATOR'), findsNothing);
    expect(find.textContaining('OWN ENGINE'), findsWidgets);
    // Every module in the list is built now: the steel tile that said NOT
    // AVAILABLE is gone rather than shipped without a code behind it, and the
    // Analysis and Reports tiles carry their own engines.
    expect(find.textContaining('NOT AVAILABLE'), findsNothing);
    // The denominator is the plan, not the tiles on screen: counted from the
    // list it grew with every module added, so "11 / 11" read as finished while
    // Mix, Chart, Warnings and the analysis module were still missing. The test
    // reads the plan's own constant so it cannot drift from it, and it asserts
    // the numerator is short of the denominator, which is the whole point.
    final denominator = find.textContaining('BUILT / ${kPlannedModules}');
    await tester.dragUntilVisible(
      denominator,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    expect(denominator, findsOneWidget);
    final built = tester
        .widgetList<Text>(find.textContaining('BUILT /'))
        .map((w) => w.data ?? '')
        .firstWhere((d) => d.contains('BUILT /'));
    final numerator = int.parse(
      RegExp(r'\d+').firstMatch(built.split('BUILT /')[0])!.group(0)!,
    );
    expect(numerator, lessThan(kPlannedModules));
  });

  testWidgets('slab screen opens from its entry', (WidgetTester tester) async {
    await _openApp(tester);
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
    // One slabs screen now: the module tile and the card both open it, and it
    // opens on the panel list. The entry is below the fold once the tools
    // section is on the home screen, and the home screen scrolls - so the test
    // scrolls to it rather than assuming an 800x600 window shows everything.
    await tester.ensureVisible(find.text('Panel by panel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panel by panel'));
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
