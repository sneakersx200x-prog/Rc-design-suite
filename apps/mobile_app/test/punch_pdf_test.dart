import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/doc_l10n.dart';

// The punching sheet in the set. The page is written to a file a person can
// open, because a page that compiles and does not print is the failure this
// test exists to catch.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set carries the punching page when the project holds a case', () async {
    final model = BuildingModel();
    const edge = PunchInput(
      columnType: 2,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
    );
    const interior = PunchInput(
      columnType: 1,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
      momentKnm: 50,
    );

    final without = setForModel(
                                lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    final withEdge = setForModel(
                                 lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      punching: edge.design(const PunchConfig(fcu: 30))!,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    final withInterior = setForModel(
                                     lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      punching: interior.design(const PunchConfig(fcu: 30))!,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );

    // The punching sheet is in the set whether or not there is a design: it
    // used to be dropped, and a dropped sheet reads as «not needed» to the man
    // holding the file. The count is the same; what changes is the page.
    expect(withEdge.members.length, without.members.length);
    expect(withEdge.sheetCount, without.sheetCount);
    final member = withEdge.members.firstWhere(
      (m) => m.title == 'Punching check',
    );
    expect(member.count, 1);
    // And a project with no grade gets the refusal, not a missing sheet.
    final refused = without.members.firstWhere(
      (m) => m.title == 'Punching check',
    );
    expect(refused.count, 1);
    expect(refused.verdicts.single, punchNoFcu);
    // The family word on the page is the sheet's own sentence, not a clean one.
    expect(member.verdicts.single, punchInteriorOnly);

    final bytes = await withEdge.build();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(20000));

    // The interior case carries the exact block, so the page has more to print.
    final interiorBytes = await withInterior.build();
    expect(interiorBytes.length, greaterThan(20000));

    final downloads = Directory('/downloads');
    if (downloads.existsSync()) {
      File('${downloads.path}/astruct-set-with-punch.pdf')
          .writeAsBytesSync(interiorBytes);
    }
  });
}
