import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/dxf/shop_sheets.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/stairs_project.dart';

import 'schedule_materials_fixture.dart';
import 'fixtures/his_project.dart';

// The sheets carry the survey's levels, and say what they are measured from.
//
// A level on a sheet that does not name its datum is a number the site has to
// guess the meaning of, and a level typed into the sheet is a number with no
// source at all. These two tests hold the built set to the survey.

void main() {
  setUp(projectWithMaterials);

  final model = hisProject().model;
  final footings = footingsForModel(model, config: sampleFootingsConfig);
  final columns = convergeColumns(
    model,
    config: const ColumnsConfig(fcu: 30, fy: 400),
  ).design;

  const survey = Levels(
    input: LevelsInput(
      benchmarkLabel: 'BM1',
      benchmarkLevelM: 12.5,
      backsightM: 1.234,
      points: [
        SurveyPoint(
          label: 'Natural ground',
          readingM: 1.9,
          role: SurveyRole.naturalGround,
        ),
        SurveyPoint(
          label: 'Ground floor slab',
          readingM: 0.4,
          role: SurveyRole.groundFloor,
        ),
      ],
      foundingDepthM: 1.8,
    ),
    floors: 5,
    heightsM: [3.0, 3.0, 3.0, 3.0, 3.0],
    slabThicknessM: 0.14,
    footingThicknessM: 0.6,
  );

  List<({String number, String title, String text})> sheets(Levels? levels) => [
    for (final s in builtShopSheets(
      // The stair plate is built outside this function in the app; it is
      // handed in here the way the app hands it in, with the level it starts
      // from.
      stairSheet: stairSheetDxf(
        detail: (StairsProject()..applyProjectMaterials(fcu: 30, fy: 400))
            .detail,
        projectName: 'Test project',
        // The stair plate carries no level: its own rise check consumes the
        // note, so an absolute level there prints a false "does not reach".
        levelNote: 'typical floor',
        date: DateTime(2026, 12, 23),
      ),
      model: model,
      columns: columns,
      footings: footings,
      projectName: 'Test project',
      levelNote: '-1.500 m',
      coverNote: '50 mm',
      concreteNote: 'fcu 30 N/mm2',
      levels: levels,
    ))
      (number: s.number, title: s.title, text: s.sheet.toDxf()),
  ];

  test('the foundation plan prints the survey level and its bench mark', () {
    final plan = sheets(survey).firstWhere((s) => s.number == 'S-02');
    // +13.334 floor less the 1.800 founding depth.
    expect(plan.text, contains('+11.534 m'));
    expect(plan.text, contains('from BM1 +12.500 m'));
  });

  test('without a survey the sheet prints no level rather than a depth', () {
    final plan = sheets(null).firstWhere((s) => s.number == 'S-02');
    expect(plan.text, contains('LEVEL: -1.500 m'));
    expect(plan.text, isNot(contains('from BM1')));
  });

  test('the beam and slab plates carry both levels and the mark', () {
    final all = sheets(survey);
    final beams = all.firstWhere((s) => s.number == 'S-06');
    final beamDetails = all.firstWhere((s) => s.number == 'S-07');
    final slab = all.firstWhere((s) => s.number == 'S-08');
    // Storey 1's top is the ground floor +13.334 plus one 3.0 m storey:
    // +16.334. The beam's soffit is that less the model's beam depth and the
    // slab's is that less the slab's thickness: two different numbers on one
    // floor, which is what a floor looks like in section.
    for (final e in [beams, beamDetails, slab]) {
      expect(e.text, contains('from BM1 +12.500 m'), reason: e.number);
      expect(e.text, contains('+16.334 m'), reason: e.number);
    }
    expect(beams.text, contains('soffit'));
    expect(slab.text, contains('slab top'));
    // The plate's soffit is the section's soffit: one convention, one number.
    final soffit = survey.beamSoffitOfM(1, beamDepthM: model.beamDepthM)!;
    expect(beams.text, contains(soffit.toStringAsFixed(3)));
  });

  test('every plate names what its level is', () {
    // The sweep: a plate whose level line carries a number must say what the
    // number is, and the name must match the plate. S-05 read "FFL floor 1" and
    // printed the top of storey 1 for months, and S-10 carried a slab soffit on
    // a walls plate: a number that is right under a label that is wrong is a
    // level a man sets out from the wrong datum.
    const subject = {
      'S-00': 'BM1 = ',
      'S-01': 'BM1 = ',
      'S-02': 'bottom of footing',
      'S-03': 'bottom of footing',
      'S-03a': 'bottom of footing',
      'S-04': 'FFL',
      'S-05': 'column top, storey',
      'S-05a': 'column top, storey',
      'S-06': 'beam top',
      'S-07': 'beam top',
      'S-08': 'slab top',
      // The stair plate says it has no level rather than carrying one: its
      // own rise check consumes the note, and an absolute level there printed
      // a false "does not reach" warning.
      'S-09': 'typical floor',
      'S-10': 'wall base, storey',
      'S-11': 'FFL',
    };
    for (final s in sheets(survey)) {
      final line = s.text
          .split('\n')
          .firstWhere((l) => l.startsWith('LEVEL: '), orElse: () => '');
      if (line.isEmpty) continue;
      final want = subject[s.number];
      expect(want, isNotNull, reason: '${s.number} prints a level nobody named');
      expect(line, contains(want!), reason: '${s.number}: $line');
      // And no plate falls back to the typed note while a survey exists.
      expect(line, isNot(contains('-1.500')), reason: '${s.number}');
    }
  });
}
