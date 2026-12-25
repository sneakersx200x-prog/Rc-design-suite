import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'wall_fixture.dart';

// The whole set as the app builds it, written where a person can open it: every
// member, the wall sheets, the bar schedule and the punching page, so the cover
// and the page numbers can be read against the set they index.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the full set, with its cover as an index', () async {
    final model = BuildingModel();
    const punch = PunchInput(
      columnType: 1,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
      momentKnm: 50,
    );
    final set = setForModel(
      lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      walls: designWalls(demoWalls, demoWallConfig),
      schedule: scheduleForModel(model),
      punching: punch.design(const PunchConfig(fcu: 30))!,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    final bytes = await set.build();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final downloads = Directory('/downloads');
    if (downloads.existsSync()) {
      File('${downloads.path}/astruct-full-set.pdf').writeAsBytesSync(bytes);
    }
  });
}
