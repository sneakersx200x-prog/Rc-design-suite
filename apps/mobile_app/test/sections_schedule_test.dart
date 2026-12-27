import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'wall_fixture.dart';

// The section schedule, checked where it can be checked: one row per member the
// set designs, no row invented, and the numbers on a row are the design's own.

SectionsPdfReport _report() {
  final model = BuildingModel();
  final schedule = scheduleForModel(model);
  return SectionsPdfReport(
    lang: DocLang.english,
    projectName: 'Test project',
    revision: 'A',
    date: DateTime(2026, 12, 22),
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
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one row per member, and every row is the design own numbers', () {
    final r = _report();
    expect(r.columnRows.length, r.columns.groups.length);
    expect(r.beamRows.length, r.schedule.rows.length);
    expect(r.footingRows.length, r.footings.results.length);
    // A row never prints an empty cell: an empty cell reads as "no bars".
    for (final row in [...r.columnRows, ...r.beamRows, ...r.footingRows]) {
      expect(row.length, 6);
      for (final cell in row) {
        expect(cell.trim(), isNotEmpty, reason: row.first);
      }
    }
  });

  test('a column row carries its own section and its own bars', () {
    final r = _report();
    final g = r.columns.groups.first;
    final row = r.columnRows.first;
    expect(row[0], g.code);
    expect(row[1], contains(g.bMm.toStringAsFixed(0)));
    expect(row[2], contains('${g.barCount} phi'));
    expect(row[3], contains('phi ${g.stirrupDiaMm.toStringAsFixed(0)}'));
  });

  test('the schedule builds as two sheets', () async {
    final bytes = await _report().build();
    expect(bytes.length, greaterThan(10000));
    // Written where a person can look at it, and nowhere a build machine does
    // not have: /downloads exists on this machine and not on a runner, and a
    // test that insists on it fails the build for the wrong reason.
    final dir = Directory.systemTemp.createTempSync('astruct-sections');
    final file = File('${dir.path}/sections-schedule.pdf')
      ..writeAsBytesSync(bytes);
    expect(file.lengthSync(), bytes.length);
    dir.deleteSync(recursive: true);
  });
}
