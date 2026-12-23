@Tags(['golden'])
library;

// Read-only sweep of the 3D tab at 360 dp on two buildings: his own (the
// project the screen opens on) and an eight-floor shape. Nothing here changes
// the app. Copied into apps/mobile_app/test/ for a run, deleted after.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/plan_screen.dart';

const double _w = 360;
const double _h = 800;

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = Size(_w * 3, _h * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      home: const PlanScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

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

Future<void> _report(String name, WidgetTester tester, Object? exception) async {
  final block = tester.getRect(find.byType(BuildingModelView));
  final canvas = tester.getRect(
    find
        .byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is Building3DPainter,
        )
        .first,
  );
  final page = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .map((s) => s.position)
      .firstWhere((p) => p.axis == Axis.vertical);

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
        't': double.parse(at.dy.toStringAsFixed(1)),
        'r': double.parse((at.dx + box.size.width).toStringAsFixed(1)),
        'b': double.parse((at.dy + box.size.height).toStringAsFixed(1)),
      };
    }
    return null;
  }

  final footerAtRest = rectOf('NOT VERIFIED');
  final green = rectOf('no column fails');
  final floorChips = <String>[];
  for (final label in ['All floors', '1', '2', '3', '4', '5', '6', '7', '8']) {
    final r = rectOf(label, exact: true);
    if (r == null) continue;
    final cut = (r['r'] as double) > _w + 0.5 || (r['l'] as double) < -0.5;
    floorChips.add(cut ? '$label:CUT' : '$label:ok');
  }

  // The footer sits below the fold on a tall block, so it is measured after the
  // page has been taken to its end - which is also the check that the page can
  // get there.
  page.jumpTo(page.maxScrollExtent);
  await tester.pump();
  final footerAtEnd = rectOf('NOT VERIFIED');
  page.jumpTo(0);
  await tester.pump();

  // ignore: avoid_print
  print(
    'SWEEP ${jsonEncode({
      'name': name,
      'exception': exception?.toString().split('\n').first,
      'block': '${block.width.toStringAsFixed(0)}x${block.height.toStringAsFixed(0)} @t${block.top.toStringAsFixed(0)}',
      'model': '${canvas.width.toStringAsFixed(0)}x${canvas.height.toStringAsFixed(0)} @t${canvas.top.toStringAsFixed(0)}',
      'inside': canvas.left >= block.left - 0.5 &&
          canvas.right <= block.right + 0.5 &&
          canvas.top >= block.top - 0.5 &&
          canvas.bottom <= block.bottom + 0.5,
      'page': 'max=${page.maxScrollExtent.toStringAsFixed(0)} viewport=${page.viewportDimension.toStringAsFixed(0)} at=${page.pixels.toStringAsFixed(0)}',
      'footerAtRest': footerAtRest == null
          ? 'MISSING'
          : 'b=${footerAtRest['b']} onScreen=${(footerAtRest['b'] as double) <= _h + 0.5}',
      'footerAtEnd': footerAtEnd == null
          ? 'MISSING'
          : 'b=${footerAtEnd['b']} r=${footerAtEnd['r']} fullyOnScreen=${(footerAtEnd['b'] as double) <= _h + 0.5 && (footerAtEnd['r'] as double) <= _w + 0.5}',
      'green': green == null
          ? 'MISSING'
          : 'b=${green['b']} onScreen=${(green['b'] as double) <= _h + 0.5}',
      'floorChips': floorChips.join(' '),
    })}',
  );
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(PlanScreen),
    matchesGoldenFile('goldens/tmp_s2_$name.png'),
  );
}

Future<void> _sweep(WidgetTester tester, String prefix) async {
  await tester.tap(find.text('3D'));
  await tester.pumpAndSettle();

  Future<void> capture(String name) async {
    await _shot(tester, '${prefix}_$name');
    await _report('${prefix}_$name', tester, tester.takeException());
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
  testWidgets('his building', (tester) async {
    await _pump(tester);
    await _sweep(tester, 'his');
  });

  testWidgets('eight floors', (tester) async {
    await _pump(tester);
    await tester.enterText(_floorsField(tester), '8');
    await tester.pumpAndSettle();
    // ignore: avoid_print
    print('SWEEP eight-floor field="${tester.widget<TextField>(_floorsField(tester)).controller?.text}"');
    await _sweep(tester, 'eight');
  });
}
