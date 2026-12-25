import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/building_screen.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/plan_screen.dart';

/// The block on the 3D tab is one page. Whatever the model holds, the line that
/// says whether anything fails stays on the screen.
///
/// It did not: the block took its height from its content, so at eight floors
/// it stood 724 points tall on a 691-point page and the line sat at 835, off the
/// bottom. The floor field is typed into here, the way a man types into it.
const double _w = 360;
const double _h = 800;

/// The Floors field: the nearest field to the right of the 'Floors' label on
/// the same line.
Finder _floorsField(WidgetTester tester) {
  final label = tester.getRect(find.text('Floors'));
  Element? best;
  var bestX = double.infinity;
  for (final e in find.byType(TextField).evaluate()) {
    final box = e.renderObject! as RenderBox;
    final at = box.localToGlobal(Offset.zero);
    if ((at.dy + box.size.height / 2 - label.center.dy).abs() > 8) continue;
    if (at.dx < label.left) continue;
    if (at.dx < bestX) {
      bestX = at.dx;
      best = e;
    }
  }
  if (best != null) return find.byWidget(best.widget);
  throw StateError('floors field not found');
}

Future<void> check(WidgetTester t, int floors) async {
  t.view.physicalSize = const Size(_w * 3, _h * 3);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      home: const PlanScreen(),
    ),
  );
  await t.pumpAndSettle();
  // The plan screen is long enough that the Floors row is not built until it
  // is scrolled to, and a list does not build what is off its screen. The field
  // is typed into here, the way a man scrolls to it first.
  await t.scrollUntilVisible(
    find.text('Floors'),
    240,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 40,
  );
  await t.pumpAndSettle();
  await t.enterText(_floorsField(t), '$floors');
  await t.pumpAndSettle();
  await t.tap(find.text('3D'));
  await t.pumpAndSettle();

  // The caption under the picture is one of two sentences: what is selected (or
  // how to select something), or how many columns fail. Which one this model
  // says is not what the test is about; where it sits is. The neutral sentence
  // used to read 'no column fails in this model' and was printed in the green
  // of a check that passed; it says what it means now.
  final caption = find.textContaining('nothing selected').evaluate().isNotEmpty
      ? find.textContaining('nothing selected')
      : find.textContaining('fail and carry their number');
  final line = t.getRect(caption);
  expect(
    line.bottom,
    lessThanOrEqualTo(_h + 0.5),
    reason: '$floors floors: the line under the picture is below the screen',
  );
  final block = t.getRect(find.byType(BuildingModelView));
  expect(
    block.bottom,
    lessThanOrEqualTo(_h + 0.5),
    reason: '$floors floors: the block is taller than the screen',
  );
}

void main() {
  testWidgets('eight floors: the line under the picture is on the screen', (
    t,
  ) async {
    await check(t, 8);
  });

  testWidgets('twenty floors: the same', (t) async {
    await check(t, 20);
  });
}
