import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/shop_sheet.dart';
import 'package:astruct/dxf/shop_sheets.dart';
import 'package:astruct/footing_engine.dart';

import 'schedule_materials_fixture.dart';
import 'fixtures/his_project.dart';

// The guard on the set as a drawing, not as a data structure.
//
// Three things a sheet must be, and none of them can be checked by reading the
// code that draws it: it must be exactly the paper it says it is, nothing may
// be drawn outside its frame, and no word may print below the 2.5 mm a site
// copy has to hold. Each is a number here, measured on the drawing the sheet
// hands to the writer.
void main() {
  setUp(projectWithMaterials);

  final model = hisProject().model;
  final footings = footingsForModel(model, config: sampleFootingsConfig);

  List<({String number, String title, DxfDocument sheet})> set() =>
      builtShopSheets(
        model: model,
        columns: convergeColumns(model).design,
        footings: footings,
        projectName: 'Guard project',
        levelNote: '-1.50 m',
        coverNote: '50 mm',
        concreteNote: 'fcu 30 N/mm2',
        date: DateTime(2026, 12, 24),
      );

  /// The sheet's own size, from the frame it draws: the outer rectangle is the
  /// paper, and nothing else on the sheet is that big.
  ({double w, double h}) paperOf(DxfDocument d) {
    var w = 0.0, h = 0.0;
    for (final e in d.entities) {
      if (e is DxfPolyline && e.points.length == 4) {
        final xs = e.points.map((p) => p.x).toList()..sort();
        final ys = e.points.map((p) => p.y).toList()..sort();
        final ww = xs.last - xs.first, hh = ys.last - ys.first;
        if (ww * hh > w * h) {
          w = ww;
          h = hh;
        }
      }
    }
    return (w: w, h: h);
  }

  // The dimension on the sheet is the building's own distance, not the length
  // of the line on the paper: a bay of 5 m printed 10 000 when the plan went
  // from 1:100 to 1:50, and a doubled dimension is a set that gets built wrong.
  List<String> dimTexts(int drawingScale, SheetPaper paper) {
    final d = foundationPlanSheet(
      model: model,
      footings: footings,
      projectName: 'Guard project',
      levelNote: '-1.50 m',
      coverNote: '50 mm',
      paper: paper,
      drawingScale: drawingScale,
    );
    return [
      for (final e in d.entities)
        if (e is DxfDimension && e.textOverride != null) e.textOverride!,
    ];
  }

  test('a dimension prints the model distance at any drawing scale', () {
    final at100 = dimTexts(100, SheetPaper.a3);
    final at50 = dimTexts(50, SheetPaper.a2);
    expect(at50, at100, reason: 'the printed number must not follow the scale');
    // The guard project is 15 m x 12 m in three bays of 5 m and two of 6 m.
    final xSpans = model.xSpans.map((s) => (s * 1000).round()).toList();
    final ySpans = model.ySpans.map((s) => (s * 1000).round()).toList();
    expect(xSpans.fold<int>(0, (a, b) => a + b), 15000);
    expect(ySpans.fold<int>(0, (a, b) => a + b), 12000);
    for (final s in xSpans) {
      expect(at50.where((t) => t == s.toString()).length,
          xSpans.where((v) => v == s).length);
    }
    for (final s in ySpans) {
      expect(at50.where((t) => t == s.toString()).length,
          ySpans.where((v) => v == s).length);
    }
    expect(at50, isNot(contains('10000')));
  });

  test('every sheet is exactly the paper it prints on', () {
    const a3 = (w: 42000.0, h: 29700.0);
    const a2 = (w: 59400.0, h: 42000.0);
    for (final s in set()) {
      final p = paperOf(s.sheet);
      final isA3 = (p.w - a3.w).abs() < 1 && (p.h - a3.h).abs() < 1;
      final isA2 = (p.w - a2.w).abs() < 1 && (p.h - a2.h).abs() < 1;
      expect(
        isA3 || isA2,
        isTrue,
        reason:
            '${s.number} is ${p.w.round()} x ${p.h.round()}, which is neither '
            'A3 (42000 x 29700) nor A2 (59400 x 42000)',
      );
    }
  });

  test('nothing is drawn outside its own sheet', () {
    for (final s in set()) {
      final p = paperOf(s.sheet);
      var outside = 0;
      final firstOutside = <String>[];
      void check(double x, double y, String what) {
        if (x < -1 || y < -1 || x > p.w + 1 || y > p.h + 1) {
          outside++;
          if (firstOutside.length < 3) {
            firstOutside.add('$what at ${x.round()},${y.round()}');
          }
        }
      }

      for (final e in s.sheet.entities) {
        if (e is DxfText) {
          check(e.at.x, e.at.y, 'text "${e.text}"');
        } else if (e is DxfLine) {
          check(e.a.x, e.a.y, 'line');
          check(e.b.x, e.b.y, 'line');
        } else if (e is DxfDimension) {
          check(e.a.x, e.a.y, 'dimension');
          check(e.b.x, e.b.y, 'dimension');
        }
      }
      expect(
        outside,
        0,
        reason: '${s.number}: $outside items leave the sheet - $firstOutside',
      );
    }
  });

  test('no word prints below 2.5 mm', () {
    for (final s in set()) {
      final low = <String>[];
      for (final e in s.sheet.entities) {
        if (e is DxfText && e.heightMm < 250) {
          low.add('"${e.text}" at ${e.heightMm.toStringAsFixed(0)} units');
        } else if (e is DxfDimension && e.textHeightMm < 250) {
          low.add('a dimension at ${e.textHeightMm.toStringAsFixed(0)} units');
        }
      }
      expect(
        low,
        isEmpty,
        reason:
            '${s.number} prints ${low.length} items under the 2.5 mm floor: '
            '${low.take(5).join(", ")}',
      );
    }
  });

  test('a storey with no column group gets no sheet at all', () {
    final columns = convergeColumns(model).design;
    // A floor past the designed groups has nothing to draw, so the set must
    // not carry a page for it: a page with a title block and an empty drawing
    // area is the defect the guard test fell over on, three times.
    final beyond = model.floors + 3;
    expect(
      columnStoreyHasDetails(columns, beyond, columns.config.floorsPerGroup),
      isFalse,
      reason: 'floor $beyond has no group, so it must not ask for a sheet',
    );
    final numbers = set().map((s) => s.number).toList();
    expect(
      numbers.where((n) => n.startsWith('S-05') && n.length > 4).length,
      lessThanOrEqualTo(model.floors),
      reason: 'one sheet per floor at most: $numbers',
    );
    expect(
      numbers.toSet().length,
      numbers.length,
      reason: 'two sheets share a number: $numbers',
    );
  });
}
