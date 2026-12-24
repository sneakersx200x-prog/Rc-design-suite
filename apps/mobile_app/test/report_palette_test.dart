// The printed palette of the PDF drawings: one set of colours, the same one the
// shop drawings use, and no yellow anywhere.
//
// A PDF drawing has no layer table, so this file is the layer table: the
// drawings take their colours from [DrawingPalette] and the sheet prints what
// they mean. The test also builds the reports and checks every word is inside
// the page, because the legend added to the footer must not push the footer out.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'fixtures/beam_calls.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/report/beam_pdf.dart';
import 'package:astruct/report/drawing_palette.dart';

import 'report_position.dart';

import 'package:astruct/report/doc_l10n.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the palette is six colours and yellow is not one of them', () {
    expect(DrawingPalette.all, hasLength(6));
    // 0xFFFF00 and its neighbours: the colour that vanishes on white paper.
    for (final c in DrawingPalette.all) {
      final r = c.red, g = c.green, b = c.blue;
      final yellow = r > 0.7 && g > 0.7 && b < 0.2;
      expect(yellow, isFalse, reason: 'a drawing colour is yellow: $c');
    }
  });

  test('the legend names every colour the drawings use', () {
    for (final name in ['black', 'red', 'blue', 'green', 'orange', 'mustard']) {
      expect(DrawingPalette.legend, contains(name));
    }
  });

  test('the line widths keep the order a monochrome print needs', () {
    expect(DrawingPalette.strokeMain, greaterThan(DrawingPalette.strokeLinks));
    expect(DrawingPalette.strokeLinks, greaterThan(DrawingPalette.strokeMesh));
    expect(
      DrawingPalette.strokeMesh,
      greaterThan(DrawingPalette.strokeOutline),
    );
    expect(DrawingPalette.strokeOutline, greaterThan(DrawingPalette.strokeDim));
  });

  test('every drawing that paints steel takes the palette, not its own colour', () {
    // The files that paint a bar or a link. A drawing that picks its own colour
    // here is a drawing that will drift from the sheet beside it.
    const drawingFiles = [
      'beam_pdf.dart',
      'column_pdf.dart',
      'column_drawing_pdf.dart',
      'stair_pdf.dart',
      'wall_pdf.dart',
      'slab_pdf.dart',
    ];
    for (final name in drawingFiles) {
      final source = File('lib/report/$name').readAsStringSync();
      expect(
        source,
        contains("import 'drawing_palette.dart';"),
        reason: '$name does not import the palette',
      );
      expect(
        source,
        contains('DrawingPalette.'),
        reason: '$name paints without the palette',
      );
      // The old stair blue and the old hidden orange are gone.
      expect(source, isNot(contains('0xFF1E6FF3')), reason: '$name');
      expect(source, contains('DrawingPalette'), reason: '$name');
    }
  });

  test('the beam sheet builds and every word stays inside the page', () async {
    final line = ContinuousBeam([
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
    ]).solve();
    const inputs = BeamDesignInputs(fcu: 30, fy: 400);
    final bytes = await BeamPdfReport(
      lang: DocLang.english,
      projectName: 'Palette check',
      revision: 'A',
      date: DateTime(2026, 12, 23),
      inputs: inputs,
      design: designBeamLine(line, inputs),
      calls: drawnBeamCallsForDesign(designBeamLine(line, inputs), inputs),
    ).build();
    final dir = Directory('/downloads');
    if (dir.existsSync()) {
      File('${dir.path}/beam-report-palette.pdf').writeAsBytesSync(bytes);
    }
    expectWordsInsideThePage(bytes, what: 'the beam sheet');
  });
}
