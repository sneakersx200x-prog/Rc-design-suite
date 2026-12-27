// The palette every printed sheet carries, checked on the sheets the app
// actually builds rather than on a drawing made up for the test.
//
// The rule the user set: black for the geometry, red for the main bars, blue
// for the links, green for the secondary steel, orange for the notes, olive for
// a warning - and no yellow anywhere. A sheet is read on white paper, often on
// a printer with one colour in it, so the palette is not decoration: it is what
// tells a fixer which line is a bar.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/shop_sheets.dart';
import 'package:astruct/footing_engine.dart';

import 'dxf_guard.dart';
import 'fixtures/his_project.dart';

void main() {
  final model = hisProject().model;
  final sheets = builtShopSheets(
    model: model,
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design,
    footings: footingsForModel(model),
    projectName: 'Palette test',
    levelNote: '-1.500 m',
    coverNote: '50 mm',
    concreteNote: 'fcu 30 N/mm2',
    date: DateTime(2026, 12, 23),
  );

  test('the set has sheets to check', () {
    expect(sheets, isNotEmpty);
  });

  test('every sheet prints in the palette and nothing else', () {
    for (final s in sheets) {
      final problems = colorProblems(s.sheet.toDxf(), name: s.number);
      expect(
        problems,
        isEmpty,
        reason:
            '${s.number} ${s.title}:\n'
            '${problems.join('\n')}',
      );
    }
  });

  test('no sheet carries yellow, or any colour that prints as it', () {
    // Yellow is the failure the user started from: it is AutoCAD's default
    // model-space colour, and on white paper it is nearly invisible. Index 50
    // is the same yellow under another number, so both are banned.
    for (final s in sheets) {
      final dxf = s.sheet.toDxf();
      final layers = dxfLayers(dxf);
      for (final l in layers.values) {
        expect(
          kDxfBannedColors.contains(l.color),
          isFalse,
          reason: '${s.number}: layer ${l.name} is colour ${l.color}',
        );
        if (l.trueColor != null) {
          final rgb = l.trueColor!;
          expect(
            printGrey(rgb),
            greaterThan(kDxfWarnGreyMin),
            reason: '${s.number}: ${l.name} prints too dark to be a warning',
          );
          expect(
            printGrey(rgb),
            lessThan(kDxfWarnGreyMax),
            reason: '${s.number}: ${l.name} prints too light to be seen',
          );
        }
      }
      for (final e in dxfEntities(dxf)) {
        final color = e.color ?? layers[e.layer]?.color;
        expect(
          kDxfBannedColors.contains(color),
          isFalse,
          reason: '${s.number}: a ${e.type} on ${e.layer} is colour $color',
        );
      }
    }
  });

  test('the warning carries the olive as true colour, not as an index', () {
    // Index 50 is (255,255,0) in AutoCAD's own table - plain yellow. The shade
    // the user asked for only exists as RGB, so every sheet that can carry a
    // warning writes it.
    for (final s in sheets) {
      final warn = dxfLayers(s.sheet.toDxf())['WARN'];
      expect(warn, isNotNull, reason: '${s.number} declares a WARN layer');
      expect(
        warn!.trueColor,
        kDxfWarnRgb,
        reason: '${s.number}: the warning carries its olive',
      );
      expect(
        warn.lineWeight,
        greaterThanOrEqualTo(kDxfWarnFloorWeight),
        reason: '${s.number}: the warning is not a hairline',
      );
    }
  });

  test('the warning prints as a middle grey on a greyscale plot', () {
    final grey = printGrey(kDxfWarnRgb);
    expect(grey, inInclusiveRange(kDxfWarnGreyMin, kDxfWarnGreyMax));
    // And it is not the pale olive the index would have given it: the index for
    // a khaki in AutoCAD's table is yellow, whose grey is near white.
    expect(
      grey,
      lessThan(printGrey(0xFFFF00) - 60),
      reason: 'the olive is darker than yellow by a print-visible margin',
    );
  });

  test('a monochrome print still tells the steel from the concrete', () {
    // Colour is gone on a black-and-white copy, so the line width has to carry
    // the meaning. Every sheet orders them the same way, and the order is the
    // one a fixer reads: a main bar is the heaviest line, the concrete the thin
    // outline it sits in, a dimension thinner still.
    final weights = <String, int>{};
    for (final s in sheets) {
      final layers = dxfLayers(s.sheet.toDxf());
      for (final name in ['REBAR', 'LINKS', 'MESH', 'CONCRETE', 'DIM']) {
        final l = layers[name];
        expect(l, isNotNull, reason: '${s.number} declares $name');
        final w = l!.lineWeight;
        final seen = weights[name];
        if (seen == null) {
          weights[name] = w;
        } else {
          expect(w, seen, reason: '${s.number}: $name keeps its width');
        }
      }
    }
    expect(
      weights['REBAR']!,
      greaterThan(weights['LINKS']!),
      reason: 'a main bar reads heavier than a link',
    );
    expect(
      weights['LINKS']!,
      greaterThan(weights['MESH']!),
      reason: 'a link reads heavier than the secondary steel',
    );
    expect(
      weights['MESH']!,
      greaterThan(weights['CONCRETE']!),
      reason: 'steel reads heavier than the concrete around it',
    );
    expect(
      weights['CONCRETE']!,
      greaterThan(weights['DIM']!),
      reason: 'the outline reads heavier than the dimension it carries',
    );
  });

  test('on a greyscale plot the steel still reads in the right order', () {
    // A greyscale plot turns each colour into its own luminance. The main bars
    // must print darker than the links, and the links darker than the mesh, or
    // a black-and-white copy shows the wrong bar as the important one.
    final layers = dxfLayers(sheets.first.sheet.toDxf());
    final main = layerPrintGrey(layers['REBAR']!);
    final links = layerPrintGrey(layers['LINKS']!);
    final mesh = layerPrintGrey(layers['MESH']!);
    expect(
      main,
      lessThan(links),
      reason: 'main bars $main print darker than links $links',
    );
    expect(
      links,
      lessThan(mesh),
      reason: 'links $links print darker than mesh $mesh',
    );
    expect(mesh, lessThan(200), reason: 'the mesh does not fade to white');
    // And every sheet says the same thing, because the palette is declared once.
    for (final s in sheets) {
      final l = dxfLayers(s.sheet.toDxf());
      expect(layerPrintGrey(l['REBAR']!), main, reason: '${s.number} REBAR');
      expect(layerPrintGrey(l['LINKS']!), links, reason: '${s.number} LINKS');
      expect(layerPrintGrey(l['MESH']!), mesh, reason: '${s.number} MESH');
    }
  });

  test('the palette is six colours and yellow is not one of them', () {
    expect(
      kDxfPalette,
      hasLength(5),
      reason: 'black, red, blue, green, orange - the warning adds its own RGB',
    );
    expect(kDxfPalette.contains(2), isFalse);
    expect(kDxfPalette.contains(50), isFalse);
    expect(kDxfBannedColors.contains(2), isTrue);
    expect(kDxfBannedColors.contains(50), isTrue);
  });
}
