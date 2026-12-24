import 'dart:io';

import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/dxf/dxf_set_sources.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/stairs_project.dart';
import 'package:flutter_test/flutter_test.dart';

import 'schedule_materials_fixture.dart';

import 'package:astruct/report/doc_l10n.dart';

// The schedule prints the project's cap and combined footing, or it says there
// is none. What it must never do is print the starter numbers an engineer never
// entered: a blank is obviously missing, and a plausible number is not.
//
// The proof is the same one the parent asked for on materials: a project
// without the element prints no steel row, the same project with it prints the
// rows.

List<String> _refusals(String kind) => [
  for (final e in scheduleElementsForTest())
    if (e.kind == kind)
      for (final r in e.rows)
        if (!r.counted) r.cannotCount,
];

List<bool> _counted(String kind) => [
  for (final e in scheduleElementsForTest())
    if (e.kind == kind)
      for (final r in e.rows) r.counted,
];

void main() {
  // The set loads its faces from the app's asset bundle, which needs the
  // binding up before a bare test process can read it.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    StairsProject.resetShared();
    // A project with grades: without them the page prints no steel at all, and
    // this test would pass for the wrong reason.
    projectWithMaterials();
    FootingsProject.resetShared();
    // A footing is sized on the soil report's capacity, so a project without one has no footings.
    FootingsProject.shared
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
  });

  test('an untouched starter cap and footing print no steel', () {
    expect(pileCapIsSet(), isFalse);
    expect(combinedFootingIsSet(), isFalse);

    expect(
      _refusals('Pile cap').join(' '),
      contains('no pile cap in the project'),
      reason: 'the refusal row, not a cap',
    );
    expect(
      _refusals('Combined footing').join(' '),
      contains('no combined footing in the project'),
    );
    expect(_counted('Pile cap').any((c) => c), isFalse);
    expect(_counted('Combined footing').any((c) => c), isFalse);
  });

  test('a cap the engineer set prints its rows, and the footing too', () {
    PileCapProject.shared.update(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        pileCount: 6,
        pileCapacityKn: 1800,
        maxAggregateMm: 20,
      ),
    );
    CombinedFootingProject.shared.update(
      const CombinedFootingInput(
        qAllKnm2: 200,
        fcu: 30,
        fy: 400,
        p1Kn: 1800,
        p2Kn: 1600,
      ),
    );
    expect(pileCapIsSet(), isTrue);
    expect(combinedFootingIsSet(), isTrue);

    expect(
      _refusals('Pile cap').join(' '),
      isNot(contains('no pile cap in the project')),
    );
    expect(
      _refusals('Combined footing').join(' '),
      isNot(contains('no combined footing in the project')),
    );
    expect(
      _counted('Pile cap').any((c) => c),
      isTrue,
      reason: 'a set cap has bars to print',
    );
    expect(_counted('Combined footing').any((c) => c), isTrue);
  });

  test('an absent member is on the index and carries no sheet', () async {
    final model = BuildingModel();
    final set = setForModel(
      lang: DocLang.english,
      model,
      projectName: 'Absent members',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: false,
    );
    // The index and the pages read one list: an absent member counts no sheet.
    final absent = set.members.where((m) => m.absent).map((m) => m.title);
    expect(absent, contains('Pile cap'));
    expect(absent, contains('Combined footing'));
    expect(absent, contains('Stair'));
    expect(
      set.sheetCount,
      1 + set.members.fold<int>(0, (s, m) => s + m.count),
      reason: 'the cover total is the sum of the members, absent ones included',
    );

    final bytes = await set.build();
    final dir = Directory('/downloads');
    final path =
        '${(dir.existsSync() ? dir : Directory.systemTemp).path}/set-absent-members.pdf';
    File(path).writeAsBytesSync(bytes);
    final text = _pdfText(path);
    expect(text, isNotNull, reason: 'pdftotext is not here to read the index');
    final flat = text!.replaceAll(RegExp(r'\s+'), ' ');
    expect(flat, contains('no pile cap in this project'));
    expect(flat, contains('no combined footing in this project'));
    expect(flat, contains('no stair in this project'));
  });

  test('a stair the engineer set reaches the document', () async {
    // stairIsSet() asks the flight's own input, which is the base, not the
    // room: a stair whose room changed but whose flight is the starter is still
    // the starter.
    StairsProject.shared.setBase(
      const StairInput(fy: 400, coverMm: 20, fcu: 35),
    );
    expect(stairIsSet(), isTrue);
    final set = setForModel(
      lang: DocLang.english,
      BuildingModel(),
      projectName: 'With a stair',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: false,
    );
    final stair = set.members.firstWhere((m) => m.title == 'Stair');
    expect(stair.absent, isFalse);
    expect(stair.count, 1);
    // It builds: the sheet is a page of the set, not a report of its own.
    final bytes = await set.build();
    expect(bytes.length, greaterThan(20000));
  });

  test('a stair that does not fit its room is absent, not a crash', () async {
    // 3.3 m of floor in the starter opening leaves no flight that fits: the
    // sheet must say so on the index, not throw while the set is building.
    StairsProject.shared.setBase(
      const StairInput(fy: 400, coverMm: 20, fcu: 35),
    );
    StairsProject.shared.setSpace(const StairSpaceInput(floorHeightMm: 3300));
    final set = setForModel(
      lang: DocLang.english,
      BuildingModel(),
      projectName: 'A stair that does not fit',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: false,
    );
    final stair = set.members.firstWhere((m) => m.title == 'Stair');
    expect(stair.absent, isTrue);
    expect(stair.absentReason, contains('does not fit the room'));
    final bytes = await set.build();
    expect(bytes.length, greaterThan(20000));
  });
}

/// The set as a text page, so the index can be read the way a reader reads it.
String? _pdfText(String path) {
  final which = Process.runSync('which', ['pdftotext']);
  if (which.exitCode != 0) return null;
  final r = Process.runSync('pdftotext', ['-layout', path, '-']);
  if (r.exitCode != 0) return null;
  return r.stdout as String;
}
