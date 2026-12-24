import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/launch_intro.dart';
import 'package:astruct/main.dart';

// The opening film lies over the splash, so a test that wants the app behind it
// dismisses it first, exactly as a man does: one tap, or the failure path when
// there is no video platform at all, which is the case in a test.
Future<void> _openApp(WidgetTester tester) async {
  // A phone's window, not the 800x600 default: the home page is a scrolling
  // sheet of tiles, and a window too short builds none of the ones below the
  // fold.
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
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
    // The tiles are found by their ids, not by their titles: the title is his
    // to reword, the id is what the code and the walks hold.
    expect(
      find.byKey(const ValueKey<String>('home-module-slabs')),
      findsWidgets,
    );
    // The module grid is below the cards, so the tiles are read after a scroll.
    await tester.dragUntilVisible(
      find.byKey(const ValueKey<String>('home-module-pile-cap')),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    // Every built tile is the app's own engine now: the Beams tile opens the
    // model's own lines, and the workbook is a comparison inside a line.
    expect(find.textContaining('EVALUATOR'), findsNothing);
    // The tiles carry no engine badge any more: the reference's tiles are a
    // drawing and a name. What the badge used to prove is proved here by the
    // absence of the two states a built module cannot be in.
    expect(find.textContaining('NOT AVAILABLE'), findsNothing);
    // Every module in the list is built now: the steel tile that said NOT
    // AVAILABLE is gone rather than shipped without a code behind it, and the
    // Analysis and Reports tiles carry their own engines.
    // The count beside each heading is the section's own list length, so it
    // cannot drift from the tiles drawn under it: the tools section counts its
    // own two, the modules section its own twenty-six. A constant is what used
    // to say 18 while the page showed 26.
    await tester.dragUntilVisible(
      find.text('MODULES'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    final sections = tester.widgetList<Text>(find.byType(Text)).toList();
    final labels = sections.map((t) => t.data ?? '').toList();
    expect(labels, contains('TOOLS'));
    expect(labels, contains('MODULES'));
    expect(labels, contains('26'), reason: 'the modules count is the list');
    expect(labels, contains('2'), reason: 'the tools count is the list');
  });

  testWidgets('slab screen opens from its entry', (WidgetTester tester) async {
    await _openApp(tester);
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
    // One slabs screen now: the module tile and the card both open it, and it
    // opens on the panel list. The entry is below the fold once the tools
    // section is on the home screen, and the home screen scrolls - so the test
    // scrolls to it rather than assuming an 800x600 window shows everything.
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('home-module-slabs')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('home-module-slabs')));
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
