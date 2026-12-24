// The stair's thickness check, on the screen.
//
// The engine had a `thicknessPasses` that returned true for every stair, and
// the screen compared the numbers itself, so the engine's check had no reader
// at all. The row below reads the engine's verdict: the words PASS and FAIL
// come from it, and a failing one names the thickness the waist needs.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/stair_engine.dart';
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
    await t.tap(find.text('DESIGN'));
    await t.pumpAndSettle();

    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((x) => x.data ?? '')
        .toList();
    expect(texts, contains('Thickness check'));
    expect(texts, contains('Waist adopted'));
    // The verdict is the engine's own line: PASS, the waist, the required
    // value, and which of the two minima set it.
    final verdict = texts.firstWhere(
      (s) => s.startsWith('PASS  t =') || s.startsWith('FAIL  t ='),
    );
    expect(verdict, contains('mm'));
    expect(t.takeException(), isNull);
  });
}
