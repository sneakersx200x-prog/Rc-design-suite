@Tags(['golden'])
library;

// Read-only sweep of the "The building in 3D" screen (BuildingScreen) at
// 360 dp: the model it opens with, an eight-floor shape, and a probe model that
// carries footings designed by the app's own engine. Nothing here changes the
// app. Copied into apps/mobile_app/test/ for a run, deleted after.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/model_footings.dart';

const double _w = 360;
const double _h = 800;

Future<void> _pump(WidgetTester tester, {BuildingModel? model}) async {
  tester.view.physicalSize = Size(_w * 3, _h * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      home: BuildingScreen(model: model),
    ),
  );
  await tester.pumpAndSettle();
}

BuildingModel _eightFloors() => BuildingModel(
  xSpans: const [5, 5, 5],
  ySpans: const [6, 6],
  floors: 8,
  storeyHeightM: 3.1,
  designLoadKnm2: 12.853,
);

/// The model with the footings the app's own engine designs for it, one per
/// column, at the column's own position. Nothing is invented: the size and the
/// depth come from the engine, the position from the model's column.
BuildingModel _withFootings(BuildingModel m) {
  final design = modelColumnDesign(m);
  final nodes = <FootingNode>[];
  for (final node in m.columns) {
    final rows = design.groups.where((g) => g.code.startsWith(node.id)).toList();
    if (rows.isEmpty) continue;
    final ground = rows.first;
    final one = FootingsDesign(const FootingsConfig(), [
      FootingInput(
        code: '${node.id}-G1',
        type: node.isCorner
            ? FootingType.corner
            : node.isEdge
            ? FootingType.edge
            : FootingType.interior,
        puKN: ground.puKN,
        columnBMm: ground.bMm,
        columnHMm: ground.hMm,
        mxKNm: ground.mxKNm,
        myKNm: ground.myKNm,
        dowelCount: ground.barCount,
      ),
    ]).results.first;
    nodes.add(
      FootingNode(
        id: node.id,
        xM: node.xM,
        yM: node.yM,
        widthM: one.sizeBM,
        lengthM: one.sizeLM,
        depthM: one.thicknessMm / 1000,
      ),
    );
  }
  // ignore: avoid_print
  print('SWEEP footings: ${nodes.length} nodes, '
      'first ${nodes.isEmpty ? "-" : "${nodes.first.widthM.toStringAsFixed(2)}x"
          "${nodes.first.lengthM.toStringAsFixed(2)}x"
          "${nodes.first.depthM.toStringAsFixed(2)}"}');
  return BuildingModel(
    xSpans: m.xSpans,
    ySpans: m.ySpans,
    floors: m.floors,
    storeyHeightM: m.storeyHeightM,
    designLoadKnm2: m.designLoadKnm2,
    walls: m.walls,
    footings: nodes,
  );
}

void _report(String name, WidgetTester tester, Object? exception) {
  // ignore: avoid_print
  print('SWEEP $name exception: $exception');
  if (find.byType(BuildingModelView).evaluate().isEmpty) {
    // ignore: avoid_print
    print('SWEEP $name: NO VIEW, first exception: $exception');
    return;
  }
  final block = tester.getRect(find.byType(BuildingModelView));
  final canvas = tester.getRect(
    find
        .byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is Building3DPainter,
        )
        .first,
  );

  String page = 'no vertical scroll';
  for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
    final p = s.position;
    if (p.axis == Axis.vertical) {
      page = 'max=${p.maxScrollExtent.toStringAsFixed(0)} '
          'viewport=${p.viewportDimension.toStringAsFixed(0)}';
    }
  }
  // The floor chips sit in a row that scrolls sideways by design.
  var chipRow = 'none';
  for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
    final p = s.position;
    if (p.axis == Axis.horizontal) {
      chipRow = 'max=${p.maxScrollExtent.toStringAsFixed(0)} '
          'viewport=${p.viewportDimension.toStringAsFixed(0)}';
    }
  }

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

  final floorChips = <String>[];
  for (final label in ['All floors', '1', '2', '3', '4', '5', '6', '7', '8']) {
    final r = rectOf(label, exact: true);
    if (r == null) continue;
    final cut = (r['r'] as double) > _w + 0.5 || (r['l'] as double) < -0.5;
    floorChips.add(cut
        ? '$label:${(r['l'] as double).toStringAsFixed(0)}-${(r['r'] as double).toStringAsFixed(0)} CUT'
        : '$label:ok');
  }

  final green = rectOf('no column fails');
  final chips = <String>[];
  for (final label in [
    'All floors', 'Top', 'Front', 'Side', 'Under', 'Reset', 'Ground on',
    'Ground off',
  ]) {
    final r = rectOf(label, exact: true);
    if (r == null) continue;
    final cut = (r['r'] as double) > _w + 0.5 || (r['l'] as double) < -0.5;
    chips.add(cut ? '$label:CUT' : '$label:ok');
  }

  // ignore: avoid_print
  print(
    'SWEEP ${jsonEncode({
      'name': name,
      'exception': exception?.toString().split('\n').first,
      'block': '${block.width.toStringAsFixed(0)}x${block.height.toStringAsFixed(0)} @t${block.top.toStringAsFixed(0)}',
      'canvas': '${canvas.width.toStringAsFixed(0)}x${canvas.height.toStringAsFixed(0)} @${canvas.left.toStringAsFixed(0)},${canvas.top.toStringAsFixed(0)}',
      'inside': canvas.left >= block.left - 0.5 &&
          canvas.right <= block.right + 0.5 &&
          canvas.top >= block.top - 0.5 &&
          canvas.bottom <= block.bottom + 0.5,
      'page': page,
      'chipRow': chipRow,
      'green': green == null ? 'MISSING' : 'b=${green['b']}',
      'chips': chips.join(' '),
      'floorChips': floorChips.join(' '),
    })}',
  );
}

Future<void> _shot(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(BuildingScreen),
    matchesGoldenFile('goldens/tmp_s3_$name.png'),
  );
}

Future<void> _sweep(WidgetTester tester, String prefix) async {
  await tester.pumpAndSettle();

  Future<void> capture(String name) async {
    await _shot(tester, '${prefix}_$name');
    _report('${prefix}_$name', tester, tester.takeException());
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
  testWidgets('opens: his building', (tester) async {
    await _pump(tester);
    await _sweep(tester, 'opens');
  });

  testWidgets('opens: eight floors', (tester) async {
    await _pump(tester, model: _eightFloors());
    await _sweep(tester, 'opens8');
  });

  testWidgets('one bay: a single span each way', (tester) async {
    await _pump(tester, model: BuildingModel(xSpans: const [5], ySpans: const [6]));
    await _sweep(tester, 'onebay');
  });

  testWidgets('stacked: one bay, the project footings', (tester) async {
    // The design of a twelve-column building, placed on a smaller grid: that is
    // what the rule does when the project lists more footings than the grid has
    // intersections. Constructed here on purpose, to see what the rule does.
    final small = BuildingModel(xSpans: const [5, 5], ySpans: const [6]);
    final design = footingsForModel(BuildingModel());
    final nodes = modelFootings(small, design);
    final places = <String>{
      for (final n in nodes ?? const <FootingNode>[])
        '${n.xM.toStringAsFixed(2)},${n.yM.toStringAsFixed(2)}',
    };
    // ignore: avoid_print
    print('SWEEP stacked: ${design.results.length} footings on '
        '${places.length} places, grid 2x1 spans');
    final m = BuildingModel(
      xSpans: small.xSpans,
      ySpans: small.ySpans,
      floors: 5,
      storeyHeightM: 3.1,
      designLoadKnm2: 12.853,
      footings: nodes,
    );
    await _pump(tester, model: m);
    await _sweep(tester, 'stack');
  });

  testWidgets('probe: footings the engine designs', (tester) async {
    await _pump(tester);
    final m = _withFootings(BuildingModel());
    await _pump(tester, model: m);
    await _sweep(tester, 'foot');
  });
}
