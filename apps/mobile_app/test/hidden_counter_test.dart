import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';

import 'app_frame.dart';

// The roof coming off and the plane cutting are a look, not a change: the model
// keeps every part, and the picture under the canvas says how many parts the
// switches are holding back. Without that line a drawing that is short because
// a switch is on reads as a building that lost its parts.
//
// These tests read the painter's own boxes, so the count on screen is checked
// against the drawing and not against a promise.

const double _w = 360;
const double _h = 800;

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = Size(_w * 3, _h * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    appFrame(const BuildingScreen(), brightness: Brightness.light),
  );
  await tester.pumpAndSettle();
}

Building3DPainter _painter(WidgetTester tester) =>
    tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .where((w) => w.painter is Building3DPainter)
            .first
            .painter!
        as Building3DPainter;

/// Every box in the drawing, so two drawings can be compared and nothing that
/// moved can pass.
List<String> _drawing(WidgetTester tester) => [
  for (final b in _painter(tester).boxes)
    '${b.kind}|${b.x0.toStringAsFixed(3)},${b.x1.toStringAsFixed(3)},'
        '${b.y0.toStringAsFixed(3)},${b.y1.toStringAsFixed(3)},'
        '${b.z0.toStringAsFixed(3)},${b.z1.toStringAsFixed(3)}',
]..sort();

/// The line under the canvas, when the screen prints one.
String? _hidden(WidgetTester tester) {
  for (final e in find.byType(Text).evaluate()) {
    final d = (e.widget as Text).data;
    if (d != null && d.startsWith('not drawn:')) return d;
  }
  return null;
}

int _countIn(String line) =>
    int.parse(RegExp(r'not drawn: (\d+)/').firstMatch(line)!.group(1)!);

Slider _level(WidgetTester tester) =>
    tester.widgetList<Slider>(find.byType(Slider)).last;

/// A cut is a promise about every box on the screen: nothing stands above the
/// plane. This walks the drawing the screen is showing and reports the first
/// box that breaks it, so a plane that leaks at one level cannot pass because
/// the picture happens to look right.
void _nothingAbove(WidgetTester tester, double level) {
  final above = _painter(tester).boxes
      .where((b) => b.z1 > level + 0.001)
      .toList();
  if (above.isEmpty) return;
  final b = above.first;
  fail(
    'the plane is at ${level.toStringAsFixed(2)} m and ${above.length} of '
    '${_painter(tester).boxes.length} boxes stand above it; first is '
    '${b.kind} at z ${b.z0.toStringAsFixed(3)}..${b.z1.toStringAsFixed(3)} m, '
    'x ${b.x0.toStringAsFixed(2)}..${b.x1.toStringAsFixed(2)}',
  );
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('with nothing hidden the screen prints no line', (tester) async {
    await _pump(tester);
    expect(_hidden(tester), isNull);
  });

  testWidgets('the roof off says one part is not drawn', (tester) async {
    await _pump(tester);
    final before = _drawing(tester);
    final parts = _painter(tester).boxes.length;

    await tester.tap(find.text('Roof on'));
    await tester.pumpAndSettle();

    final line = _hidden(tester);
    expect(line, isNotNull);
    expect(line, contains('roof off'));
    expect(_countIn(line!), parts - _painter(tester).boxes.length);
    expect(_painter(tester).boxes.length, parts - 1);

    // The roof back on: the drawing is the one the screen opened on, to the
    // millimetre. Nothing was removed from the model, only from the look.
    await tester.tap(find.text('Roof off'));
    await tester.pumpAndSettle();
    expect(_hidden(tester), isNull);
    expect(_drawing(tester), before);
  });

  testWidgets('the level cut counts what is above it', (tester) async {
    await _pump(tester);
    final full = _painter(tester).boxes.toList();
    final parts = full.length;

    _level(tester).onChanged!(3.0);
    await tester.pumpAndSettle();

    final line = _hidden(tester);
    expect(line, isNotNull);
    expect(line, contains('cut at 3.0 m'));
    // Everything whose bottom sits at or above the plane is gone; the ones the
    // plane crosses are still drawn, shortened.
    final expected = full.where((b) => b.z0 >= 3.0 - 1e-9).length;
    expect(_countIn(line!), expected);
    expect(_painter(tester).boxes.length, parts - expected);

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(_hidden(tester), isNull);
    expect(
      _drawing(tester),
      [
        for (final b in full)
          '${b.kind}|${b.x0.toStringAsFixed(3)},${b.x1.toStringAsFixed(3)},'
              '${b.y0.toStringAsFixed(3)},${b.y1.toStringAsFixed(3)},'
              '${b.z0.toStringAsFixed(3)},${b.z1.toStringAsFixed(3)}',
      ]..sort(),
    );
  });

  testWidgets('nothing stands above the plane, at any level', (tester) async {
    await _pump(tester);
    final max = _level(tester).max;
    // On a slab, and between two slabs: the second is the one that catches a
    // comparison written against storey levels instead of against the plane.
    for (final level in [7.0, max * 0.5, 5.5, 1.2]) {
      _level(tester).onChanged!(level);
      await tester.pumpAndSettle();
      _nothingAbove(tester, level);
    }
  });

  testWidgets('the plan cut and the floor chip say what they hold back', (
    tester,
  ) async {
    await _pump(tester);
    final parts = _painter(tester).boxes.length;

    _level(tester).onChanged!(_level(tester).max);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    final line = _hidden(tester);
    expect(line, isNotNull);
    expect(line, contains('floor 2'));
    expect(_countIn(line!), greaterThan(0));
    expect(_painter(tester).boxes.length, lessThan(parts));
  });
}
