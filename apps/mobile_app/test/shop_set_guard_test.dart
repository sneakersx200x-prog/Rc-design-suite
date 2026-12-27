// The whole set, measured sheet by sheet: the same checks the acceptance gate
// names - the smallest text on the printed sheet, anything outside the frame,
// anything overlapping, and the palette - on every sheet the app builds.
//
// It builds the set the way the app does: the covers from the cover module, the
// stair's own A3 sheet, and the project's own name.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/dxf/shop_sheets.dart';
import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/stair_engine.dart';

import 'schedule_materials_fixture.dart';

import 'package:astruct/stairs_project.dart';

import 'dxf_guard.dart';
import 'fixtures/his_project.dart';

void main() {
  // One shared stair project: a flight left behind is a flight
  // the next test did not enter.
  setUp(() {
    StairsProject.resetShared();
  });

  // The grades and the loads the schedule designs from: the engines refuse a
  // building whose grade is not entered rather than designing it on their own
  // 30/400, so a test that walks the rows hands the project what the app hands
  // it. Without this every row is a refusal and the schedule is empty.
  setUp(projectWithMaterials);

  final model = hisProject().model;
  final covers = const CoverInputs(durabilityCoverMm: 35);
  final stair = StairsProject(
    base: const StairInput(fy: 400, fcu: 30, coverMm: 20),
  )..covers = covers;
  // A footing is sized on the soil report's capacity, so a project without one has no footings.
  final footings = footingsForModel(model, config: sampleFootingsConfig);
  final sheets = builtShopSheets(
    model: model,
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design,
    footings: footings,
    projectName: 'Set guard',
    levelNote: '-1.500 m',
    coverNote: '50 mm',
    concreteNote: 'fcu 30 N/mm2',
    covers: covers,
    stairSheet: stairSheetDxf(
      detail: stair.detail,
      projectName: 'Set guard',
      levelNote: '3.000 m',
      cover: stair.cover,
      date: DateTime(2026, 12, 23),
    ),
    date: DateTime(2026, 12, 23),
  );

  test('the set is the twelve sheets', () {
    final numbers = sheets.map((s) => s.number).toList();
    for (final n in [
      'S-00', 'S-01', 'S-02', 'S-03', 'S-04', 'S-05', 'S-06', 'S-07',
      'S-08', 'S-09', 'S-10',
      // The continuation sheets: four footing sizes at two a sheet, and one
      // column sheet per design group - the demo building's five floors are two
      // groups, so S-05 and S-05a.
      'S-03a', 'S-05a', 'S-11',
    ]) {
      expect(numbers, contains(n), reason: '$n is in the set');
    }
  });

  test('every sheet passes the gate on its own paper', () {
    for (final s in sheets) {
      final dxf = s.sheet.toDxf();
      // The paper is printed in the title block, and the frame follows it: an
      // A2 sheet checked against an A3 frame reports problems that are not
      // there.
      final isA2 = dxf.contains('A2   Rev');
      final right = (isA2 ? 594.0 : 420.0) * 100 - 600;
      final top = (isA2 ? 420.0 : 297.0) * 100 - 600;
      final problems = sheetProblems(
        dxf,
        name: s.number,
        printed: true,
        left: 600,
        bottom: 600,
        right: right,
        top: top,
      );
      expect(
        problems,
        isEmpty,
        reason: '${s.number} ${s.title}:\n${problems.join('\n')}',
      );
      expect(
        colorProblems(dxf, name: s.number),
        isEmpty,
        reason: '${s.number} is off the palette',
      );

      final texts = readDxf(dxf).texts;
      final minText = texts
          .map((t) => t.height)
          .reduce((a, b) => a < b ? a : b);
      expect(
        minText,
        greaterThanOrEqualTo(250),
        reason: '${s.number} prints text at ${minText.round()} units',
      );
      // The paper is named on the sheet.
      expect(
        dxf.contains('A3   Rev') || dxf.contains('A2   Rev'),
        isTrue,
        reason: '${s.number} does not name its paper',
      );
      // And the project's own name, never a probe's.
      expect(
        dxf.toLowerCase(),
        isNot(contains('probe')),
        reason: '${s.number}',
      );
      expect(
        dxf.toLowerCase(),
        contains('set guard'),
        reason: '${s.number} does not print the project it was built for',
      );
    }
  });

  test('the columns sheet is the only A2, and it is the one that needs it', () {
    final a2 = [
      for (final s in sheets)
        if (s.sheet.toDxf().contains('A2   Rev')) s.number,
    ];
    expect(a2, everyElement(startsWith('S-05')));
    expect(a2, isNotEmpty);
  });
}
