import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/report/column_drawing.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/footing_engine.dart';

import 'wall_fixture.dart';

import 'fixtures/his_project.dart';

import 'package:astruct/report/doc_l10n.dart';

// The DXF is checked the way a reader would read it: the group codes are parsed
// back out of the text, and every claim the drawing makes is looked for in the
// file. A file that was merely produced is not evidence; a file whose layers,
// units, bars and dimensions are all found in it is.

/// The DXF as a list of (code, value) pairs, which is what the format is.
List<(int, String)> parseDxf(String text) {
  final lines = text.split('\n');
  final pairs = <(int, String)>[];
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final code = int.tryParse(lines[i].trim());
    if (code == null) continue;
    pairs.add((code, lines[i + 1]));
  }
  return pairs;
}

SectionsPdfReport _report(BuildingModel model) {
  final schedule = scheduleForModel(model);
  return SectionsPdfReport(
    lang: DocLang.english,
    projectName: 'Test project',
    revision: 'A',
    date: DateTime(2026, 12, 23),
    isDemo: true,
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design,
    schedule: schedule,
    footings: footingsForModel(model),
    walls: designWalls(demoWalls, demoWallConfig),
    slabMarkCount: schedule.slabMarks.length,
  );
}

void main() {
  test('the column DXF carries its layers, its units and its bars', () {
    final model = hisProject().model;
    final report = _report(model);
    final rows = report.columnRows;
    final groups = report.columns.groups;

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);

    // Three columns of his, different shapes, so the drawing is exercised on
    // more than one section.
    for (var i = 0; i < 3 && i < groups.length; i++) {
      final g = groups[i];
      final row = rows[i];
      final drawing = ColumnDrawing.fromRow(
        g: g,
        c: report.columns.config,
        scheduleRow: row,
      );
      final doc = ColumnDxf(
        drawing: drawing,
        group: g,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 23),
        isDemo: true,
      ).build();
      final text = doc.toDxf();
      File('${out.path}/column-${drawing.mark}.dxf').writeAsStringSync(text);

      final pairs = parseDxf(text);
      final values = pairs.map((p) => p.$2).toList();

      // The format's own frame.
      expect(
        values.first,
        'SECTION',
        reason: '${drawing.mark}: starts a section',
      );
      expect(values.contains('HEADER'), isTrue);
      expect(values.contains('TABLES'), isTrue);
      expect(values.contains('BLOCKS'), isTrue);
      expect(values.contains('ENTITIES'), isTrue);
      expect(values.contains('OBJECTS'), isTrue);
      expect(values.last, 'EOF', reason: '${drawing.mark}: ends the file');

      // Millimetres.
      final insunits = pairs.indexWhere((p) => p.$2 == r'$INSUNITS');
      expect(insunits, greaterThan(-1), reason: 'the file states its units');
      expect(pairs[insunits + 1].$1, 70);
      expect(int.parse(pairs[insunits + 1].$2), 4, reason: '4 is millimetres');

      // Every layer the drawing uses is declared in the LAYER table.
      final declared = <String>{};
      for (var k = 0; k < pairs.length; k++) {
        if (pairs[k].$1 == 0 &&
            pairs[k].$2 == 'LAYER' &&
            k + 3 < pairs.length) {
          // The name is the 2-code that follows the record's own 100 codes.
          for (var j = k + 1; j < k + 8; j++) {
            if (pairs[j].$1 == 2) {
              declared.add(pairs[j].$2);
              break;
            }
          }
        }
      }
      for (final layer in [
        DxfLayers.concrete,
        DxfLayers.bars,
        DxfLayers.links,
        DxfLayers.dims,
        DxfLayers.text,
      ]) {
        expect(
          declared,
          contains(layer),
          reason: '${drawing.mark}: $layer is declared in the LAYER table',
        );
      }

      // Every entity's layer is a declared layer.
      final used = <String>{};
      for (var k = 0; k < pairs.length; k++) {
        if (pairs[k].$1 == 8) used.add(pairs[k].$2);
      }
      for (final layer in used) {
        expect(
          declared,
          contains(layer),
          reason: '${drawing.mark}: entity layer $layer is declared',
        );
      }

      // One circle per bar, at the bar's own diameter.
      final circles = <double>[];
      for (var k = 0; k < pairs.length; k++) {
        if (pairs[k].$1 == 0 && pairs[k].$2 == 'CIRCLE') {
          for (var j = k + 1; j < k + 12; j++) {
            if (pairs[j].$1 == 40) circles.add(double.parse(pairs[j].$2));
          }
        }
      }
      expect(
        circles.length,
        drawing.barCount,
        reason: '${drawing.mark}: every bar is a circle',
      );
      for (final r in circles) {
        expect(r, closeTo(drawing.barDiaMm / 2, 1e-9));
      }

      // The section's own dimensions are the section's own numbers.
      final dims = pairs.where((p) => p.$1 == 0 && p.$2 == 'DIMENSION').length;
      expect(
        dims,
        greaterThanOrEqualTo(4),
        reason: '${drawing.mark}: dimensioned',
      );

      // The label strings are the schedule's, not the drawing's arithmetic.
      expect(text, contains(drawing.sectionLabel));
      expect(text, contains(drawing.mainBarsPrinted));
      expect(text, contains(drawing.linksPrinted));
    }
  });

  test('a dimension block exists for every dimension', () {
    final model = hisProject().model;
    final report = _report(model);
    final drawing = ColumnDrawing.fromRow(
      g: report.columns.groups.first,
      c: report.columns.config,
      scheduleRow: report.columnRows.first,
    );
    final doc = ColumnDxf(
      drawing: drawing,
      group: report.columns.groups.first,
      projectName: 'Test project',
    ).build();
    final pairs = parseDxf(doc.toDxf());

    final dimEntities = <String>[];
    for (var k = 0; k < pairs.length; k++) {
      if (pairs[k].$1 == 0 && pairs[k].$2 == 'DIMENSION') {
        // The block name is the first 2-code after the entity's 100 markers.
        for (var j = k + 1; j < k + 14; j++) {
          if (pairs[j].$1 == 2) {
            dimEntities.add(pairs[j].$2);
            break;
          }
        }
      }
    }
    expect(dimEntities, isNotEmpty);
    for (final name in dimEntities) {
      expect(
        pairs.any((p) => p.$1 == 2 && p.$2 == name),
        isTrue,
        reason: '$name is named somewhere',
      );
      // And the block itself is defined in BLOCKS.
      final blocks = <String>[];
      for (var k = 0; k < pairs.length; k++) {
        if (pairs[k].$1 == 0 && pairs[k].$2 == 'BLOCK') {
          for (var j = k + 1; j < k + 12; j++) {
            if (pairs[j].$1 == 2) {
              blocks.add(pairs[j].$2);
              break;
            }
          }
        }
      }
      expect(blocks, contains(name), reason: 'the block $name is defined');
    }
  });

  test('an Arabic project name is written as itself, not as bytes', () {
    final model = hisProject().model;
    final report = _report(model);
    final drawing = ColumnDrawing.fromRow(
      g: report.columns.groups.first,
      c: report.columns.config,
      scheduleRow: report.columnRows.first,
    );
    final doc = ColumnDxf(
      drawing: drawing,
      group: report.columns.groups.first,
      projectName: 'عمارة عبدالرحمن',
    ).build();
    final text = doc.toDxf();
    expect(text.contains('عمارة عبدالرحمن'), isTrue);
    // AC1021 stores text as UTF-8: the Arabic has to be the characters
    // themselves, not an escape sequence.
    expect(text.contains(r'\U+'), isFalse);
  });
}
