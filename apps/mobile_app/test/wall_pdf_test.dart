import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/doc_l10n.dart';

// The wall sheet, in the set and on its own page. The numbers are the engine's,
// and the page is written to a file a person can open, because a page that
// compiles and does not print is the failure this test exists to catch.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set carries a wall sheet per wall, and it prints', () async {
    final model = BuildingModel();
    final walls = designWalls(demoWalls, demoWallConfig);

    final withoutWalls = setForModel(
                                     lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    final withWalls = setForModel(
                                  lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      walls: walls,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );

    expect(withWalls.members.length, withoutWalls.members.length + 1);
    final wallMember = withWalls.members.firstWhere((m) => m.title == 'Walls');
    expect(wallMember.count, walls.length);
    expect(wallMember.verdicts.length, walls.length);
    // One wall in four is a failure, so the family word must not be a clean one.
    expect(wallMember.verdicts.where((v) => v.startsWith('FAIL')), isNotEmpty);

    final bytes = await withWalls.build();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    final out = File('${Directory.systemTemp.path}/astruct-wall-set.pdf');
    out.writeAsBytesSync(bytes);
    expect(out.lengthSync(), greaterThan(20000));
    // On a machine with a downloads folder, leave the set where a person can
    // open it: the page is the thing being checked, not the byte count.
    final downloads = Directory('/downloads');
    if (downloads.existsSync()) {
      File('${downloads.path}/astruct-wall-set.pdf').writeAsBytesSync(bytes);
    }
  });
}
