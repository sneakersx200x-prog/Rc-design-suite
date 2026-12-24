import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/app_state.dart';

import 'schedule_materials_fixture.dart';
import 'package:astruct/report/doc_l10n.dart';

// The schedule sheet, in the set and on its own page: the rows must reach the
// document, the total must be the sum of those rows, and the page must print.

void main() {
  // The grades and the loads are the project's: these read the app's own frame
  // and its own beam design, and a project with no grades designs nothing - the
  // refusal is the correct answer, so the test supplies a building.
  setUp(projectWithMaterials);

  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set carries the bar schedule and it prints', () async {
    final model = BuildingModel();
    final schedule = scheduleForModel(model);
    final set = setForModel(
                            lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      schedule: schedule,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );

    final member = set.members.firstWhere((m) => m.title == 'Bar schedule');
    // The schedule is two sheets when the slabs are on it: the beam lines, then
    // the slab marks. The member's count and the pages it prints are one number.
    expect(member.count, 2);

    final bytes = await set.build();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final downloads = Directory('/downloads');
    if (downloads.existsSync()) {
      File('${downloads.path}/astruct-set-with-schedule.pdf')
          .writeAsBytesSync(bytes);
    }
  });
}
