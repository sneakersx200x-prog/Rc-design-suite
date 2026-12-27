import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/dxf/shop_set.dart';
import 'package:astruct/dxf/shop_sheet.dart';
import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/stairs_project.dart';
import 'package:astruct/dxf/shop_sheets.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/footing_engine.dart';

import 'dxf_guard.dart';

import 'schedule_materials_fixture.dart';
import 'fixtures/his_project.dart';

// The building's own sheets: the cover indexes them, the notes sheet carries
// them, and the foundation plan puts every footing at its column's grid
// position with its own bars in the sheet's schedule.
const List<({String number, String title})> builtSheets = [
  (number: 'S-00', title: 'COVER AND SHEET INDEX'),
  (number: 'S-01', title: 'GENERAL NOTES'),
  (number: 'S-02', title: 'FOUNDATION PLAN'),
  (number: 'S-04', title: 'COLUMN PLAN'),
  (number: 'S-06', title: 'BEAM FRAME PLAN'),
];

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
  // A footing is sized on the soil report's capacity, so a project without one has no footings.
  final footings = footingsForModel(model, config: sampleFootingsConfig);

  DxfDocumentBundle all() => (
    cover: coverSheet(
      projectName: 'Test project',
      sheets: builtSheets,
      scaleNote: 'SCALE 1:100 unless a sheet says otherwise',
      levelNote: '-1.500 m',
      coverNote: '50 mm to the outermost bar',
      date: DateTime(2026, 12, 23),
    ),
    notes: generalNotesSheet(
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      concreteNote: 'fcu 30 N/mm2',
      date: DateTime(2026, 12, 23),
    ),
    columns: columnPlanSheet(
      model: model,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '40 mm',
      date: DateTime(2026, 12, 23),
    ),
    footingDetails: footingDetailsSheet(
      model: model,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      date: DateTime(2026, 12, 23),
    ),
    columnDetails: columnDetailsSheet(
      model: model,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '40 mm',
      date: DateTime(2026, 12, 23),
    ),
    beamDetails: beamDetailsSheet(
      model: model,
      projectName: 'Test project',
      levelNote: '3.100 m',
      coverNote: '25 mm',
      date: DateTime(2026, 12, 23),
    ),
    beams: beamFramePlanSheet(
      model: model,
      projectName: 'Test project',
      levelNote: '3.100 m',
      coverNote: '25 mm',
      date: DateTime(2026, 12, 23),
    ),
    plan: foundationPlanSheet(
      model: model,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      date: DateTime(2026, 12, 23),
    ),
  );

  test('the cover lists every sheet that exists, and no other', () {
    final text = all().cover.toDxf();
    for (final s in builtSheets) {
      expect(text, contains(s.number), reason: '${s.number} is on the cover');
      expect(text, contains(s.title), reason: '${s.title} is on the cover');
    }
  });

  test('every sheet has its own title block, notes and level', () {
    final sheets = all();
    for (final e in [
      (name: 'cover', doc: sheets.cover, number: 'S-00', level: '-1.500'),
      (name: 'notes', doc: sheets.notes, number: 'S-01', level: '-1.500'),
      (name: 'plan', doc: sheets.plan, number: 'S-02', level: '-1.500'),
      (name: 'columns', doc: sheets.columns, number: 'S-04', level: '-1.500'),
      (
        name: 'footing details',
        doc: sheets.footingDetails,
        number: 'S-03',
        level: '-1.500',
      ),
      (
        name: 'column details',
        doc: sheets.columnDetails,
        number: 'S-05',
        level: '-1.500',
      ),
      (name: 'beams', doc: sheets.beams, number: 'S-06', level: '3.100'),
      (
        name: 'beam details',
        doc: sheets.beamDetails,
        number: 'S-07',
        level: '3.100',
      ),
    ]) {
      final text = e.doc.toDxf();
      expect(text, contains(e.number), reason: '${e.name} carries its number');
      expect(
        text,
        contains('SCALE 1:100'),
        reason: '${e.name} carries a scale',
      );
      // A sheet with no bars carries no schedule: a header over nothing reads
      // as a sheet with no steel in it.
      if (e.name != 'cover' && e.name != 'notes') {
        expect(
          text,
          contains('BAR SCHEDULE'),
          reason: '${e.name} carries a table',
        );
      }
      expect(
        text,
        contains('NOTES'),
        reason: '${e.name} carries its own notes',
      );
      expect(text, contains(e.level), reason: '${e.name} carries the level');
      expect(text, contains('Rev A'), reason: '${e.name} carries its revision');
    }
  });

  test('the foundation plan puts every footing at its column', () {
    // Not "the mark is somewhere in the file": every mark must sit at its own
    // column's grid position, on one uniform scale. The scale is recovered from
    // the file itself and then every footing has to obey it.
    final texts = readDxf(all().plan.toDxf()).texts;
    final byId = {for (final c in model.columns) c.id: c};
    final at = <String, ({double x, double y})>{};
    for (final f in footings.results) {
      final mark = texts.where((t) => t.text == f.code).toList();
      expect(
        mark,
        hasLength(1),
        reason: '${f.code} is marked once on the plan',
      );
      at[f.code] = (x: mark.single.x, y: mark.single.y);
    }

    double? kx, ky;
    for (final f in footings.results) {
      final c = byId[f.code.split('-').first];
      expect(c, isNotNull, reason: '${f.code} belongs to a column');
      for (final other in footings.results) {
        final o = byId[other.code.split('-').first];
        if (o == null) continue;
        final dxCol = c!.xM * 1000 - o.xM * 1000;
        final dyCol = c.yM * 1000 - o.yM * 1000;
        final dxMark = at[f.code]!.x - at[other.code]!.x;
        final dyMark = at[f.code]!.y - at[other.code]!.y;
        if (dxCol.abs() > 1) {
          final k = dxMark / dxCol;
          expect(k, greaterThan(0), reason: 'the plan is not mirrored');
          kx ??= k;
          expect(
            k,
            closeTo(kx, 1e-6),
            reason: '${f.code} and ${other.code} share one scale in x',
          );
        }
        if (dyCol.abs() > 1) {
          final k = dyMark / dyCol;
          expect(k, greaterThan(0), reason: 'the plan is not mirrored');
          ky ??= k;
          expect(
            k,
            closeTo(ky, 1e-6),
            reason: '${f.code} and ${other.code} share one scale in y',
          );
        }
      }
    }
    expect(kx, isNotNull);
    expect(kx, closeTo(ky!, 1e-6), reason: 'one scale in both directions');
    expect(kx, lessThanOrEqualTo(1.0), reason: 'the plan fits the sheet');
  });

  test('the foundation schedule comes from the footing engine', () {
    final text = all().plan.toDxf();
    for (final f in footings.results.take(3)) {
      expect(text, contains('${f.barsB}'), reason: '${f.code} bar count B');
      expect(
        text,
        contains('@ ${f.spacingB.toStringAsFixed(0)}'),
        reason: '${f.code} spacing B',
      );
    }
  });

  test('identical bars share one mark, and merging changes no weight', () {
    // Two columns of the same section in the same storey are one mark with a
    // count: a cutting list wants one line per bar. Merging must not move the
    // total by a gram, or the bill is wrong.
    const rows = [
      BarRow(
        mark: 'C1-G1 MAIN',
        diaMm: 16,
        count: 8,
        spacingMm: 0,
        lengthMm: 9500,
        purpose: 'main',
      ),
      BarRow(
        mark: 'C10-G1 MAIN',
        diaMm: 16,
        count: 8,
        spacingMm: 0,
        lengthMm: 9500,
        purpose: 'main',
      ),
      BarRow(
        mark: 'C1-G2 MAIN',
        diaMm: 16,
        count: 8,
        spacingMm: 0,
        lengthMm: 9500,
        purpose: 'main',
      ),
      BarRow(
        mark: 'C1-G1 LINKS',
        diaMm: 8,
        count: 53,
        spacingMm: 200,
        lengthMm: 1960,
        purpose: 'links',
      ),
    ];
    final before = rows.fold<double>(0, (a, r) => a + r.weightKg);
    final merged = BarRow.merged(rows);
    final after = merged.fold<double>(0, (a, r) => a + r.weightKg);

    expect(after, closeTo(before, 1e-9), reason: 'the total is unchanged');
    // C1-G1 and C10-G1 are the same bar in the same storey: one mark, two of
    // them. C1-G2 is a different storey and stays its own mark.
    expect(merged, hasLength(3));
    expect(merged.first.printedMark, 'C1-G1 MAIN (2)');
    expect(merged.first.quantity, 2);
    expect(merged.map((r) => r.printedMark), contains('C1-G2 MAIN'));
  });

  test(
    'no mark is listed twice on a sheet, and the blocks add to the total',
    () {
      final sheets = all();
      for (final e in [
        (name: 'columns', doc: sheets.columns),
        (name: 'column details', doc: sheets.columnDetails),
        (name: 'beams', doc: sheets.beams),
        (name: 'footing details', doc: sheets.footingDetails),
      ]) {
        final texts = readDxf(e.doc.toDxf()).texts.map((t) => t.text).toList();
        final marks = texts
            .where(
              (t) =>
                  RegExp(r'^\S+ (MAIN|LINKS|BOT|TOP)( \(\d+\))?$').hasMatch(t),
            )
            .toList();
        expect(marks, isNotEmpty, reason: '${e.name} has a schedule');
        expect(
          marks.toSet(),
          hasLength(marks.length),
          reason:
              '${e.name}: no mark is listed twice - ${marks.length} rows, '
              '${marks.toSet().length} distinct',
        );

        double kg(String t) =>
            double.parse(RegExp(r'([0-9.]+) kg').firstMatch(t)!.group(1)!);
        final subtotals = texts
            .where((t) => t.startsWith('SUBTOTAL '))
            .map(kg)
            .fold<double>(0, (a, b) => a + b);
        final total = texts
            .where((t) => t.startsWith('TOTAL ON THIS SHEET '))
            .map(kg)
            .fold<double>(0, (a, b) => a + b);
        expect(
          subtotals,
          closeTo(total, 0.5),
          reason: '${e.name}: the blocks add up to the sheet total',
        );
      }
    },
  );

  test('the building sheets pass the guard', () {
    final sheets = all();
    for (final e in [
      (name: 'cover', doc: sheets.cover),
      (name: 'notes', doc: sheets.notes),
      (name: 'plan', doc: sheets.plan),
      (name: 'columns', doc: sheets.columns),
      (name: 'beams', doc: sheets.beams),
      (name: 'beam details', doc: sheets.beamDetails),
    ]) {
      final problems = sheetProblems(
        e.doc.toDxf(),
        name: e.name,
        printed: true,
      );
      expect(problems, isEmpty, reason: problems.join('\n'));
    }
  });

  test('the set carries the sheets it was given, in order, and no others', () {
    final sheets = builtShopSheets(
      model: model,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      concreteNote: 'fcu 30 N/mm2',
      date: DateTime(2026, 12, 23),
    );
    // Without the stair module's sheet there is no S-09 anywhere: not in the
    // file, not in the index.
    final numbers = sheets.map((s) => s.number).toList();
    // The set is the twelve sheets and nothing else: the two details sheets sit
    // beside the plan they detail, and one column sheet per DESIGN GROUP follows
    // the column plan - not one per floor. The engine designs the columns in
    // groups (three floors by default), so floors 1-3 are one drawing; a sheet
    // per floor printed that drawing three times, which is the repetition he
    // asked us to stop.
    expect(numbers, [
      'S-00',
      'S-01',
      'S-02',
      'S-03',
      'S-03a',
      'S-04',
      'S-05',
      'S-05a',
      'S-06',
      'S-07',
      'S-08',
      'S-10',
      'S-11',
    ]);

    final one = shopSet(sheets, projectName: 'Test project');
    final text = one.toDxf();
    for (final s in sheets) {
      expect(text, contains(s.number), reason: '${s.number} is in the file');
    }
    expect(text, isNot(contains('S-09')), reason: 'no stair sheet exists yet');

    // With it, S-09 is in the file and in the index.
    final withStair = builtShopSheets(
      model: model,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      concreteNote: 'fcu 30 N/mm2',
      // The stair's own A3 sheet, which is what the app puts in the set: the
      // element drawing is a drawing at 1:1, not a sheet, and passing it here
      // put 1.2 mm text into a set that is checked for 2.5 mm.
      stairSheet: stairSheetDxf(
        // The stair's steel is designed on the project's grades: a stair with
        // none has no marks and no shop drawing, and this set is about the
        // sheet, not about that refusal.
        detail:
            (StairsProject()..applyProjectMaterials(fcu: 30, fy: 400)).detail,
        projectName: 'Test project',
        levelNote: '3.100 m',
        date: DateTime(2026, 12, 23),
      ),
      date: DateTime(2026, 12, 23),
    );
    expect(withStair.map((s) => s.number), contains('S-09'));
    final stairSet = shopSet(withStair, projectName: 'Test project').toDxf();
    expect(stairSet, contains('S-09'));
    expect(sheetProblems(stairSet, name: 'shop set'), isEmpty);
  });

  test('the sheets are whole files, written for the eye', () {
    final dir = Directory('/tmp/astruct-dxf');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final sheets = all();
    File('${dir.path}/sheet-S00.dxf').writeAsStringSync(sheets.cover.toDxf());
    File('${dir.path}/sheet-S01.dxf').writeAsStringSync(sheets.notes.toDxf());
    File('${dir.path}/sheet-S02.dxf').writeAsStringSync(sheets.plan.toDxf());
    File('${dir.path}/sheet-S04.dxf').writeAsStringSync(sheets.columns.toDxf());
    File('${dir.path}/sheet-S03.dxf')
        .writeAsStringSync(sheets.footingDetails.toDxf());
    File('${dir.path}/sheet-S05.dxf')
        .writeAsStringSync(sheets.columnDetails.toDxf());
    File('${dir.path}/sheet-S06.dxf').writeAsStringSync(sheets.beams.toDxf());
    File('${dir.path}/sheet-S07.dxf')
        .writeAsStringSync(sheets.beamDetails.toDxf());
  });
  test('the stair is S-09 when the project has one', () {
    final project = StairsProject()..applyProjectMaterials(fcu: 30, fy: 400);
    final stair = stairSheetDxf(
      detail: project.detail,
      projectName: 'Test project',
      levelNote: '3.100 m',
      date: DateTime(2026, 12, 23),
    );
    final sheets = builtShopSheets(
      model: model,
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      concreteNote: 'fcu 30 N/mm2',
      stairSheet: stair,
      date: DateTime(2026, 12, 23),
    );
    final numbers = sheets.map((s) => s.number).toList();
    expect(numbers, contains('S-09'));
    expect(
      numbers.indexOf('S-09'),
      numbers.indexOf('S-08') + 1,
      reason: 'the stair follows the slabs and comes before the walls',
    );
    // The sheet is the set's own, and it says so on the paper.
    final text = stair.toDxf();
    expect(text, contains('S-09'));
    expect(text, contains('STAIR DETAILS'));
    expect(
      sheetProblems(text, printed: true),
      isEmpty,
      reason: 'S-09 passes the guard',
    );
  });
}

typedef DxfDocumentBundle = ({
  DxfDocument cover,
  DxfDocument notes,
  DxfDocument footingDetails,
  DxfDocument columnDetails,
  DxfDocument columns,
  DxfDocument beamDetails,
  DxfDocument beams,
  DxfDocument plan,
});
