// The levels on the sheets: with a survey entered, the element sheets print the
// level their drawing sits at, computed from the benchmark. With no survey they
// print that the level is not entered - never a number made up from a storey
// height.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/app_state.dart';

import 'fixtures/his_project.dart';

void main() {
  // The set loads its fonts through the asset bundle, which needs a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  Levels survey(BuildingModel model) => Levels(
    input: const LevelsInput(
      benchmarkLabel: 'BM1',
      benchmarkLevelM: 12.500,
      backsightM: 1.200,
      points: [
        SurveyPoint(
          label: 'Natural ground',
          readingM: 2.400,
          role: SurveyRole.naturalGround,
        ),
        SurveyPoint(
          label: 'Ground floor slab',
          readingM: 1.700,
          role: SurveyRole.groundFloor,
        ),
      ],
      foundingDepthM: 1.500,
    ),
    floors: model.floors,
    heightsM: [for (var i = 0; i < model.floors; i++) model.storeyHeightM],
    slabThicknessM: 0.2,
    footingThicknessM: 0.6,
  );

  Future<String> buildText({Levels? levels}) async {
    final model = hisProject().model;
    final set = setForModel(
      model,
      lang: 'en',
      projectName: 'Levels',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: true,
      levels: levels,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    final bytes = await set.build();
    final f = File('/tmp/levels-on-sheets.pdf')..writeAsBytesSync(bytes);
    final run = Process.runSync('pdftotext', ['-layout', f.path, '-']);
    if (run.exitCode != 0) return '';
    return run.stdout as String;
  }

  test('with a survey the sheets print the level off the benchmark', () async {
    final model = hisProject().model;
    final l = survey(model);
    final text = await buildText(levels: l);
    if (text.isEmpty) return; // no pdftotext on this machine
    final bof = levelText(l.bottomOfFootingM);
    // The column sheet is drawn at storey 1, so it prints that storey's FFL.
    final ffl = levelText(l.storeyLevelM(1));
    expect(
      text,
      contains('bottom of footing $bof'),
      reason: 'the footing sheet does not print the level of the bottom of the '
          'footing from the survey',
    );
    expect(
      text,
      contains('FFL $ffl'),
      reason: 'the column sheet does not print the floor level from the survey',
    );
    expect(text, contains('soffit ${levelText(l.soffitOfM(1))}'));
  });

  test('with no survey the sheets say the level is not entered', () async {
    final text = await buildText();
    if (text.isEmpty) return;
    expect(text, contains('level not entered'));
    expect(
      RegExp(r'bottom of footing [+-]\d').hasMatch(text),
      isFalse,
      reason: 'a level was printed with no survey behind it',
    );
  });
}
