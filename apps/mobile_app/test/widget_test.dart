import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/launch_intro.dart';
import 'package:monsha/main.dart';

/// The opening film lies over the splash and ends on a tap anywhere. A test has
/// no decoder, so the film never ends by itself and its poster stays over the
/// button: this is the tap a person gives it. Without it the tap on "Get
/// started" lands on the poster and the screen never opens.
Future<void> _pastTheFilm(WidgetTester tester) async {
  // The film's overlay leaves the tree a frame after it fails to start, so the
  // first frame still carries it over the button: settle first, then tap it
  // away if it is still there.
  await tester.pumpAndSettle();
  final intro = find.byType(LaunchIntro);
  if (intro.evaluate().isEmpty) return;
  if (!tester.state<LaunchIntroState>(intro).overlayShown) return;
  await tester.tapAt(const Offset(20, 20));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home screen opens and marks the built modules ready', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    await _pastTheFilm(tester);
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
    expect(find.textContaining('NOT AVAILABLE'), findsWidgets);
    await tester.dragUntilVisible(
      find.textContaining('NOT VERIFIED'),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    expect(find.textContaining('NOT VERIFIED'), findsOneWidget);
  });

  testWidgets('slab screen opens from its entry', (WidgetTester tester) async {
    await tester.pumpWidget(const RcDesignSuiteApp());
    await _pastTheFilm(tester);
    await tester.tap(find.textContaining('Get started'));
    await tester.pumpAndSettle();
    // One slabs screen now: the module tile and the card both open it, and it
    // opens on the panel list.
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
