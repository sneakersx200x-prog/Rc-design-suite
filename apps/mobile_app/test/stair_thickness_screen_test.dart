// The stair's thickness check, on the screen.
//
// The engine had a `thicknessPasses` that returned true for every stair, and
// the screen compared the numbers itself, so the engine's check had no reader
// at all. The row below reads the engine's verdict: the words PASS and FAIL
// come from it, and a failing one names the thickness the waist needs.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/stairs_project.dart';
import 'package:astruct/stairs_screen.dart';

void main() {
  testWidgets('the design tab prints the thickness check from the engine', (
    t,
  ) async {
    // The stair designs on the project's grades; this test is about the
    // thickness row, so it gives the project its two grades first.
    StairsProject.shared.base = StairsProject.shared.base.copyWith(
      fcu: 30,
      fy: 400,
    );
    addTearDown(StairsProject.resetShared);
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: StairsScreen()));
    await t.pumpAndSettle();
    // One page, no tabs: the design section sits on the stair's own page, in
    // the order the template puts it - inputs, design, checks, bars, drawing.
    // This test used to tap a DESIGN tab, which the one-page template removed.

    // The page is one long list and a lazy list only builds what it can see,
    // so each row is scrolled to before it is read. Reading only the first
    // screen is how this test came to miss the row it was written for.
    Future<void> scrollTo(String label) async {
      await t.scrollUntilVisible(
        find.text(label),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(find.text(label), findsWidgets, reason: label);
    }

    // The row prints the number it judged and the number it was judged
    // against, both from the engine: a verdict with no numbers beside it is a
    // pass a man has to take on trust.
    await scrollTo('Minimum thickness');
    await scrollTo('Waist adopted');
    await scrollTo('Thickness check');

    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((x) => x.data ?? '')
        .toList();
    expect(texts, contains('Thickness check'));
    // The verdict is the engine's own line: PASS, the waist, the required
    // value, and which of the two minima set it.
    final verdict = texts.firstWhere(
      (s) =>
          s.startsWith('PASS  t =') ||
          s.startsWith('FAIL  t =') ||
          s.startsWith('PARTIAL  t ='),
    );
    expect(verdict, contains('mm'));
    // The verdict word on the row is the engine's, and it agrees with the
    // engine's own sentence.
    final word = verdict.split(' ').first;
    expect(texts, contains(word));
    expect(t.takeException(), isNull);
  });
}
