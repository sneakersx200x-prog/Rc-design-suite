import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';

import 'app_frame.dart';

// Two things a picture of a building has to do before it is of any use: a man
// can put his finger on a part and be told what it is, and he can choose which
// storeys he is looking at - one, two, or the whole building.
//
// Both are read from the painter the screen is actually showing, not from a
// promise in the code.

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

Finder get _canvas => find
    .byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is Building3DPainter,
    )
    .first;

String? _caption(WidgetTester tester) {
  for (final e in find.byType(Text).evaluate()) {
    final d = (e.widget as Text).data;
    if (d == null) continue;
    if (d.contains('nothing selected') || d.contains('fail and carry')) {
      return d;
    }
    // The picked part's sentence: kind, number, size, levels.
    if (d.contains('\u00d7') && d.contains('\u2013') && d.contains(' m')) {
      return d;
    }
  }
  return null;
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('nothing is selected until a part is tapped', (tester) async {
    await _pump(tester);
    expect(_painter(tester).selected, isNull);
    expect(_caption(tester), contains('nothing selected'));
  });

  testWidgets('tapping the picture names the part under the finger', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tapAt(tester.getCenter(_canvas));
    await tester.pumpAndSettle();

    final picked = _painter(tester).selected;
    expect(picked, isNotNull);
    final caption = _caption(tester);
    expect(caption, isNotNull);
    expect(caption, contains(picked!.kind));
    // The size is the box's own, to the centimetre.
    expect(caption, contains((picked.x1 - picked.x0).toStringAsFixed(2)));
  });

  testWidgets('tapping away from the building selects nothing', (tester) async {
    await _pump(tester);
    final rect = tester.getRect(_canvas);
    await tester.tapAt(rect.topLeft + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(_painter(tester).selected, isNull);
    expect(_caption(tester), contains('nothing selected'));
  });

  testWidgets('two floors chosen are the two floors drawn', (tester) async {
    await _pump(tester);
    final model = AppState.instance.model;
    final all = buildBuildingBoxes(model).length;

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    final drawn = _painter(tester).boxes.length;
    final expected = buildBuildingBoxes(model, floors: {0, 1}).length;
    expect(drawn, expected);
    expect(drawn, lessThan(all));
    expect(_caption(tester), isNotNull);

    // The counter under the picture names both storeys, and "All floors" puts
    // every one of them back.
    expect(find.textContaining('floor 1, 2'), findsOneWidget);
    await tester.tap(find.text('All floors'));
    await tester.pumpAndSettle();
    expect(_painter(tester).boxes.length, all);
  });

  testWidgets(
    'the floor chips are a set: a third tap on the same floor clears it',
    (tester) async {
      await _pump(tester);
      final model = AppState.instance.model;
      final all = buildBuildingBoxes(model).length;

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      expect(
        _painter(tester).boxes.length,
        buildBuildingBoxes(model, floors: {2}).length,
      );

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();
      expect(_painter(tester).boxes.length, all);
    },
  );
}
