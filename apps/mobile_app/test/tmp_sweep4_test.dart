@Tags(['golden'])
library;

// Read-only sweep of the light theme on both 3D screens at 360 dp: the Model
// screen's 3D tab and "The building in 3D". Nothing here changes the app.
// Copied into apps/mobile_app/test/ for a run, deleted after.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/plan_screen.dart';

import 'app_frame.dart';

const double _w = 360;
const double _h = 800;

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = Size(_w * 3, _h * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  // The app's own frame, so the sheet palette follows the light theme the way
  // it does in the app; a bare MaterialApp leaves the sheet on its own setting.
  await tester.pumpWidget(appFrame(home, brightness: Brightness.light));
  await tester.pumpAndSettle();
}

void _report(String name, WidgetTester tester, Object? exception) {
  Map<String, Object?>? rectOf(String needle, {bool exact = false}) {
    for (final e in find.byType(Text).evaluate()) {
      final t = e.widget as Text;
      final data = t.data ?? t.textSpan?.toPlainText();
      if (data == null) continue;
      if (exact ? data != needle : !data.contains(needle)) continue;
      final box = e.renderObject! as RenderBox;
      final at = box.localToGlobal(Offset.zero);
      return {
        'l': double.parse(at.dx.toStringAsFixed(1)),
        'r': double.parse((at.dx + box.size.width).toStringAsFixed(1)),
        'b': double.parse((at.dy + box.size.height).toStringAsFixed(1)),
      };
    }
    return null;
  }

  if (find
      .byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is Building3DPainter,
      )
      .evaluate()
      .isEmpty) {
    // ignore: avoid_print
    print('SWEEP $name: NO CANVAS, exception: $exception');
    return;
  }
  final canvas = tester.getRect(
    find
        .byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is Building3DPainter,
        )
        .first,
  );
  final green = rectOf('no column fails');
  final chips = <String>[];
  for (final label in [
    'All floors',
    '1',
    '2',
    '3',
    '4',
    '5',
    'Top',
    'Under',
    'Reset',
  ]) {
    final r = rectOf(label, exact: true);
    if (r == null) continue;
    final cut = (r['r'] as double) > _w + 0.5 || (r['l'] as double) < -0.5;
    chips.add(cut ? '$label:CUT' : '$label:ok');
  }
  // ignore: avoid_print
  print(
    'SWEEP ${jsonEncode({'name': name, 'exception': exception?.toString().split('\n').first, 'canvas': '${canvas.width.toStringAsFixed(0)}x${canvas.height.toStringAsFixed(0)} '
        '@${canvas.left.toStringAsFixed(0)},${canvas.top.toStringAsFixed(0)}', 'green': green == null ? 'MISSING' : 'b=${green['b']}', 'chips': chips.join(' ')})}',
  );
}

Future<void> _sweep(WidgetTester tester, String prefix, Finder screen) async {
  Future<void> capture(String name) async {
    await expectLater(
      screen,
      matchesGoldenFile('goldens/tmp_s4_$prefix$name.png'),
    );
    _report('$prefix$name', tester, tester.takeException());
  }

  await capture('all');
  for (final f in ['1', '2', '3', '4', '5']) {
    await tester.tap(find.text(f));
    await tester.pumpAndSettle();
    await capture('floor$f');
  }
  await tester.tap(find.text('All floors'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Ground on'));
  await tester.pumpAndSettle();
  await capture('ground_off');
  await tester.tap(find.text('Under'));
  await tester.pumpAndSettle();
  await capture('under');
}

void main() {
  testWidgets('light: building in 3D', (tester) async {
    await _pump(tester, const BuildingScreen());
    await _sweep(tester, 'bld_', find.byType(BuildingScreen));
  });

  testWidgets('light: the Model screen 3D tab', (tester) async {
    await _pump(tester, const PlanScreen());
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    await _sweep(tester, 'model_', find.byType(PlanScreen));
  });
}
