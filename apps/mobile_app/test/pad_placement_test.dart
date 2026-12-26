// No golden tag: this file compares no pixels. It judges what the drawing did
// with the footings the model holds, and it was carrying the golden tag, which
// kept it out of CI (flutter test --exclude-tags "golden,live") while it was
// failing: a model with twelve footings came back with none drawn.

// The judge for pad placement, and for what the drawing does with a footing that
// has no column to stand on.
//
// The rules, as decided:
//  - A footing he designed stays in the model even when it has no place to be
//    drawn. Twelve stays twelve.
//  - Each pad resolves to the column its own code names, or to none. Placement
//    is by that code, never by the footing's position in a list.
//  - The drawing shows only the resolved ones: an unresolved footing produces no
//    geometry at all.
//  - So the drawn count equals the resolved count, not the footing count. Every
//    resolved pad stands at its column's coordinate. No two pads of different
//    columns share a place. Every unresolved footing is named by code in a
//    visible line, and every column two footings claim is named with both codes
//    in full.
//
// Resolution is read from the code the app already carries: 'C7' and 'C7-G1'
// both name column 7, and a code that names a column the model does not have is
// unresolved. Tolerance 1e-6 m: pads stand on grid lines, so the expected
// position is an exact coordinate, not a fitted one.
//
// Read-only. Copied into apps/mobile_app/test/ for a run, deleted after.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/design/building_3d.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/model_footings.dart';

import 'app_frame.dart';

const double _tol = 1e-6;

int? _columnNumber(String code) {
  final m = RegExp(r'^C(\d+)').firstMatch(code);
  return m == null ? null : int.parse(m.group(1)!);
}

List<String> _visibleText(WidgetTester tester) => [
  for (final e in find.byType(Text).evaluate())
    (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '',
];

/// A visible line naming every code in [codes], if the screen has one. Matching
/// on full codes matters: 'C1' sits inside 'C1-G1', so a looser test would pass
/// on a line that names neither footing.
String? _warningNaming(WidgetTester tester, List<String> codes) {
  if (codes.isEmpty) return null;
  for (final t in _visibleText(tester)) {
    if (!t.toLowerCase().contains('footing')) continue;
    if (codes.every(t.contains)) return t;
  }
  return null;
}

class _Verdict {
  final wrong = <String>[];
  int designed = 0;
  int resolved = 0;
  int boxes = 0;
  int places = 0;
  final unresolved = <String>[];
  final shared = <String>[];

  bool get clean => wrong.isEmpty;
}

Future<_Verdict> _judge(
  WidgetTester tester,
  String label,
  BuildingModel model,
) async {
  final verdict = _Verdict();
  final pads = model.footings ?? const <FootingNode>[];
  final byId = {for (final c in model.columns) c.id: c};
  final places = <String, List<String>>{};
  final claim = <String, List<String>>{};

  for (final pad in pads) {
    final n = _columnNumber(pad.id);
    final column = n == null ? null : byId['C$n'];
    if (column == null) {
      verdict.unresolved.add(pad.id);
      continue;
    }
    verdict.resolved++;
    claim.putIfAbsent('C$n', () => []).add(pad.id);
    final pos = '${pad.xM.toStringAsFixed(2)},${pad.yM.toStringAsFixed(2)}';
    places.putIfAbsent(pos, () => []).add(pad.id);
    final dx = (pad.xM - column.xM).abs();
    final dy = (pad.yM - column.yM).abs();
    if (dx > _tol || dy > _tol) {
      verdict.wrong.add(
        '${pad.id} at ($pos) should stand at C$n '
        '(${column.xM.toStringAsFixed(2)},${column.yM.toStringAsFixed(2)}), '
        'off by ${dx.toStringAsFixed(2)} / ${dy.toStringAsFixed(2)} m',
      );
    }
  }

  // Two footings on one column are drawn centred on it, one on the other. Pads
  // of two different columns on one place is a defect.
  for (final e in places.entries) {
    if (e.value.length < 2) continue;
    final numbers = {
      for (final id in e.value)
        if (_columnNumber(id) != null) _columnNumber(id),
    };
    if (numbers.length > 1) {
      verdict.wrong.add(
        'pads of different columns on one place (${e.key}): '
        '${e.value.join(", ")}',
      );
    }
  }
  for (final e in claim.entries) {
    if (e.value.length < 2) continue;
    verdict.shared.add(e.key);
    final column = byId[e.key]!;
    for (final id in e.value) {
      final pad = pads.firstWhere((p) => p.id == id);
      final dx = (pad.xM - column.xM).abs();
      final dy = (pad.yM - column.yM).abs();
      if (dx > _tol || dy > _tol) {
        verdict.wrong.add(
          '$id is offset beside ${e.key} by '
          '${dx.toStringAsFixed(2)} / ${dy.toStringAsFixed(2)} m; both '
          'footings must be drawn centred on the column',
        );
      }
    }
  }

  // The drawing shows only what resolved.
  final drawnBoxes = buildBuildingBoxes(model)
      .where((b) => b.kind == 'footing');
  verdict.boxes = drawnBoxes.length;
  if (verdict.boxes != verdict.resolved) {
    verdict.wrong.add(
      'the drawing has ${verdict.boxes} footing boxes for '
      '${verdict.resolved} resolved footings (${pads.length} designed)',
    );
  }
  for (final b in drawnBoxes) {
    final cx = (b.x0 + b.x1) / 2;
    final cy = (b.y0 + b.y1) / 2;
    final hit = places.keys.any((k) {
      final parts = k.split(',');
      return (cx - double.parse(parts[0])).abs() < 1e-3 &&
          (cy - double.parse(parts[1])).abs() < 1e-3;
    });
    if (!hit) {
      verdict.wrong.add(
        'a footing box stands at '
        '(${cx.toStringAsFixed(2)},${cy.toStringAsFixed(2)}) where no '
        'resolved pad is',
      );
    }
  }

  verdict.designed = pads.length;
  verdict.places = places.length;

  // The words the decision requires.
  final unresolvedLine = _warningNaming(tester, verdict.unresolved);
  if (verdict.unresolved.isNotEmpty && unresolvedLine == null) {
    verdict.wrong.add(
      'no visible line names the footings with no column: '
      '${verdict.unresolved.join(", ")}',
    );
  }
  final sharedCodes = [
    for (final e in claim.entries)
      if (e.value.length > 1) ...e.value,
  ];
  final sharedLine = _warningNaming(tester, sharedCodes);
  if (verdict.shared.isNotEmpty && sharedLine == null) {
    verdict.wrong.add(
      'no visible line names the columns two footings claim: '
      '${sharedCodes.join(", ")}',
    );
  }

  // ignore: avoid_print
  print(
    'JUDGE $label: ${verdict.designed} designed, ${verdict.resolved} '
    'resolved, ${verdict.boxes} drawn, ${verdict.places} places, '
    '${verdict.unresolved.length} with no column, '
    '${verdict.shared.length} columns claimed twice, '
    '${verdict.wrong.length} wrong',
  );
  for (final w in verdict.wrong) {
    // ignore: avoid_print
    print('JUDGE   $w');
  }
  if (unresolvedLine != null) {
    // ignore: avoid_print
    print('JUDGE   names the unplaced: "$unresolvedLine"');
  }
  if (sharedLine != null) {
    // ignore: avoid_print
    print('JUDGE   names the shared: "$sharedLine"');
  }
  return verdict;
}

Future<BuildingModel> _drawnModel(
  WidgetTester tester,
  Brightness brightness,
  Widget home,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(appFrame(home, brightness: brightness));
  await tester.pumpAndSettle();
  return tester.widget<Building3D>(find.byType(Building3D)).model;
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  for (final theme in [Brightness.dark, Brightness.light]) {
    final name = theme == Brightness.dark ? 'dark' : 'light';

    testWidgets('$name: the model the screen opens with', (tester) async {
      final m = await _drawnModel(tester, theme, const BuildingScreen());
      final v = await _judge(tester, '$name opening', m);
      // ignore: avoid_print
      print(
        'JUDGE $name opening columns: '
        '${m.columns.map((c) => "${c.id}(${c.xM.toStringAsFixed(1)},"
            "${c.yM.toStringAsFixed(1)})").join(" ")}',
      );
      expect(
        v.wrong,
        isEmpty,
        reason: 'every pad must stand at the column its code names',
      );
    });

    testWidgets('$name: two footings naming one column', (tester) async {
      final m = BuildingModel(
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        footings: const [
          FootingNode(
            id: 'C1',
            xM: 0,
            yM: 0,
            widthM: 2.3,
            lengthM: 2.3,
            depthM: 0.71,
          ),
          FootingNode(
            id: 'C1-G1',
            xM: 0,
            yM: 0,
            widthM: 2.45,
            lengthM: 2.45,
            depthM: 0.71,
          ),
        ],
      );
      final drawn = await _drawnModel(tester, theme, BuildingScreen(model: m));
      final v = await _judge(tester, '$name two-on-C1', drawn);
      expect(
        v.wrong,
        isEmpty,
        reason: 'two footings on one column need one centred pad and a word',
      );
    });

    testWidgets('$name: twelve footings on a six-place grid', (tester) async {
      final small = BuildingModel(xSpans: const [5, 5], ySpans: const [6]);
      // The footings stand on the columns, and a column with no grade has no
      // design: the default config carries none, so this came back empty and the
      // test placed no footing at all. The fixture's grades, which is what every
      // other footing fixture in the suite uses.
      final design = footingsForModel(
        BuildingModel(),
        config: sampleFootingsConfig,
      );
      final nodes = modelFootings(small, design);
      final m = BuildingModel(
        xSpans: small.xSpans,
        ySpans: small.ySpans,
        floors: 5,
        storeyHeightM: 3.1,
        footings: nodes,
      );
      final drawn = await _drawnModel(tester, theme, BuildingScreen(model: m));
      final v = await _judge(tester, '$name 12-on-6', drawn);
      expect(
        v.designed,
        12,
        reason: 'the model keeps all twelve footings he designed',
      );
      expect(
        v.wrong,
        isEmpty,
        reason: 'six resolve and are drawn, six are named and not drawn',
      );
    });
  }
}
