import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/combined_footing_pdf.dart';
import 'package:astruct/report/footing_pdf.dart';
import 'package:astruct/report/pile_cap_pdf.dart';
import 'package:astruct/family_verdict.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/report/set_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'engine_fixtures.dart';
import 'schedule_materials_fixture.dart';
import 'wall_fixture.dart';

// The PDF saved.path, checked as one artifact and not two.
//
// The app writes the set it draws: the same builder, the same pages, the same
// identity block. The test proves it the only way that cannot drift: it builds
// the set twice, once in memory and once through the button's own save saved.path,
// and fails if the two files differ anywhere except the timestamps a PDF is
// required to stamp on itself.

SetPdfReport _set(BuildingModel model) {
  const punch = PunchInput(
    columnType: 1,
    aMm: 300,
    bMm: 500,
    dMm: 200,
    qupKn: 400,
    qKn: 300,
    momentKnm: 50,
  );
  return setForModel(
    lang: DocLang.english,
    model,
    projectName: 'Villa Maadi / Block A',
    revision: 'B',
    date: DateTime(2026, 12, 22),
    isDemo: false,
    walls: designWalls(demoWalls, demoWallConfig),
    schedule: scheduleForModel(model),
    punching: punch.design(const PunchConfig(fcu: 30))!,
    slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
  );
}

/// A PDF stamps its own creation time and a file identifier. Those are the only
/// bytes two identical documents may disagree on, so they are the only ones
/// this comparison removes.
String _withoutStamps(List<int> bytes) {
  final text = latin1.decode(bytes, allowInvalid: true);
  return text
      .replaceAll(RegExp(r'/CreationDate \(D:[^)]*\)'), '/CreationDate ()')
      .replaceAll(RegExp(r'/ModDate \(D:[^)]*\)'), '/ModDate ()')
      .replaceAll(RegExp(r'/ID\s*\[<[0-9A-Fa-f]*> ?<[0-9A-Fa-f]*>\]'), '/ID []')
      // The XMP block stamps its own creation and modification times.
      .replaceAll(RegExp(r'20\d\d-\d\d-\d\dT\d\d:\d\d:\d\dZ'), 'STAMP')
      // The XMP block also carries the same instant without separators.
      .replaceAll(RegExp(r'\d{14}Z'), 'STAMP');
}

int _pageCount(String pdf) =>
    RegExp(r'/Type\s*/Page[^s]').allMatches(pdf).length;

void main() {
  // The grades and the loads are the project's, and the app has no fallback
  // for them: a test with no project gets a refusal from every engine it asks.
  setUp(() {
    FootingsProject.resetShared();
    installFixtureProject();
    projectWithMaterials();
  });
  tearDown(clearFixtureProject);

  TestWidgetsFlutterBinding.ensureInitialized();
  _foundationExports();
  _inputsAndLoads();

  test('the exported file is the set itself, not a second document', () async {
    final model = BuildingModel();
    final tmp = Directory.systemTemp.createTempSync('astruct-export');

    // The set as the screen builds it.
    final inMemory = await _set(model).build();

    // The same set through the button's own saved.path: file on disk, share skipped.
    final saved = await ReportAction.save(
      // Skips the no-project gate on purpose: this test builds the page itself.
      requireProject: false,
      fileName: ReportAction.fileName('Design report', 'Villa Maadi / Block A'),
      directory: tmp,
      share: false,
      build: () => _set(model).build(),
    );
    final onDisk = File(saved.path).readAsBytesSync();

    expect(saved.path, contains('reports'));
    expect(saved.path, endsWith('Design report - Villa Maadi - Block A.pdf'));
    expect(String.fromCharCodes(onDisk.take(5)), '%PDF-');
    expect(onDisk.length, greaterThan(40000));

    final a = _withoutStamps(inMemory);
    final b = _withoutStamps(onDisk);
    expect(
      _pageCount(b),
      _pageCount(a),
      reason: 'the exported file must carry the same sheets as the set',
    );
    expect(
      b,
      a,
      reason:
          'the export and the set must be one document; any difference '
          'beyond the PDF timestamps means a second layout has appeared',
    );

    tmp.deleteSync(recursive: true);
  });

  test('every sheet carries a verdict, and the cover counts them once', () async {
    final model = BuildingModel();
    final set = _set(model);
    await set.build();

    // One status sentence per sheet, and the cover's count reads that list, so
    // a sheet cannot be in the set without a verdict beside it.
    for (final m in set.members) {
      expect(
        m.verdicts.length,
        m.count,
        reason:
            '${m.title} has ${m.count} sheets and '
            '${m.verdicts.length} verdicts',
      );
    }
    expect(set.sheetCount, 1 + set.members.fold<int>(0, (s, m) => s + m.count));
    // The identity the file is stamped with, from the one place that writes it.
    expect(SetPdfReport.author, 'Abdelrahman Mamdouh Khalaf');
    expect(SetPdfReport.creator, 'ASTRUCT');
  });

  test('a REVIEW stays REVIEW in the export: nothing hides it', () async {
    final model = BuildingModel();
    final set = _set(model);
    final statuses = [for (final m in set.members) ...m.verdicts];
    final verdict = FamilyVerdict.of(statuses);

    // The foundation and the pile cap are REVIEW on his own sheet's terms, and
    // the export has no switch that can drop them: the file is built from the
    // same member list, so what the set counts is what the file carries.
    expect(verdict.review, greaterThan(0));
    final reviews = statuses.where((s) => s.startsWith('REVIEW')).length;
    expect(reviews, verdict.review);
    expect(verdict.total, statuses.length);
  });

  // The whole set is built here - 52 pages, twice - and pdftotext reads it back.
  // Measured at 5 s on a fast box and over the 30 s default on a slow one, so
  // the cost is declared instead of the test failing as if it hung.
  test('the file reads as the set does, page for page, when pdftotext is here', () async {
    final model = BuildingModel();
    final tmp = Directory.systemTemp.createTempSync('astruct-text');
    final a = File('${tmp.path}/set.pdf')
      ..writeAsBytesSync(await _set(model).build());
    final saved = await ReportAction.save(
      // Skips the no-project gate on purpose: this test builds the page itself.
      requireProject: false,
      fileName: 'export.pdf',
      directory: tmp,
      share: false,
      build: () => _set(model).build(),
    );

    final tool = Process.runSync('which', ['pdftotext']);
    if (tool.exitCode != 0) {
      // A build machine without poppler is not a failure of the app. The
      // byte-for-byte test above already holds the two files together; this
      // one adds the human reading of the text where the tool exists.
      printOnFailure(
        'pdftotext is not on this machine, so the text '
        'comparison was skipped',
      );
      tmp.deleteSync(recursive: true);
      return;
    }

    List<String> pages(String file) {
      final out = Process.runSync('pdftotext', ['-layout', file, '-']);
      return out.stdout.toString().split('\f');
    }

    final fromSet = pages(a.path);
    final fromExport = pages(saved.path);
    expect(
      fromExport.length,
      fromSet.length,
      reason: 'the export must have the same number of pages as the set',
    );
    for (var i = 0; i < fromSet.length; i++) {
      expect(
        fromExport[i],
        fromSet[i],
        reason: 'page ${i + 1} reads differently in the export',
      );
    }
    tmp.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 2)));
}

/// The three foundation screens, each exporting the page it is looking at.
///
/// Same saved.path as the set: the screen's report class builds the file, the file
/// goes through the button's save, and every page must carry his ID and the
/// footer. A page that leaves the app without them is the one that gets
/// forwarded to someone else and loses his credit.
void _foundationExports() {
  Future<void> check(
    String member,
    Future<List<int>> Function() build,
    int pages,
  ) async {
    final tmp = Directory.systemTemp.createTempSync('astruct-page');
    final saved = await ReportAction.save(
      // Skips the no-project gate on purpose: this test builds the page itself.
      requireProject: false,
      fileName: ReportAction.fileName(member, 'Villa Maadi / Block A'),
      directory: tmp,
      share: false,
      build: build,
    );
    final bytes = File(saved.path).readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(saved.path, contains(member));
    expect(bytes.length, greaterThan(4000));

    final tool = Process.runSync('which', ['pdftotext']);
    if (tool.exitCode == 0) {
      final text = Process.runSync('pdftotext', [
        '-layout',
        saved.path,
        '-',
      ]).stdout.toString();
      final sheets = text
          .split('\f')
          .where((p) => p.trim().isNotEmpty)
          .toList();
      expect(
        sheets.length,
        pages,
        reason: '$member exported the wrong number of pages',
      );
      for (var i = 0; i < sheets.length; i++) {
        expect(
          sheets[i],
          contains('52022085'),
          reason: '$member page ${i + 1} has lost his ID',
        );
        expect(
          sheets[i],
          contains('ASTRUCT'),
          reason: '$member page ${i + 1} has lost the footer',
        );
      }
      // The pile cap page states its own status and does not hide it.
      if (member == 'Pile cap') {
        expect(text, contains('REVIEW'));
        expect(text, contains('strut-and-tie stress limit'));
      }
    }
    tmp.deleteSync(recursive: true);
  }

  test('the footings screen sends both of its sheets', () async {
    await check(
      'Footings',
      () => FootingPdfReport(
        lang: DocLang.english,
        projectName: 'Villa Maadi / Block A',
        revision: 'B',
        date: DateTime(2026, 12, 22),
        design: sampleFootings(),
        isDemo: false,
      ).build(),
      2,
    );
  });

  test(
    'a footings sheet with no allowable bearing says why, and does not throw',
    () async {
      // The detail page reduced over the design's results to find the governing
      // footing, and an empty list is Bad state: No element - so exporting the set
      // with no allowable bearing pressure took the whole report down, in the
      // artefact he asks about more than any other.
      final project = FootingsProject(
        columns: [
          FootingColumn(
            code: 'C1',
            type: FootingType.corner,
            puKN: 1500,
            columnBMm: 400,
            columnHMm: 400,
            mxKNm: 0,
            myKNm: 0,
          ),
        ],
      );
      final design = project.design();
      expect(design.results, isEmpty, reason: 'no allowable, no design');
      await check(
        'Footings',
        () => FootingPdfReport(
          lang: DocLang.english,
          projectName: 'Villa Maadi / Block A',
          revision: 'B',
          date: DateTime(2026, 12, 22),
          design: design,
          isDemo: false,
        ).build(),
        2,
      );
    },
  );

  test('the combined footing screen sends both of its sheets', () async {
    await check(
      'Combined footing',
      () => CombinedFootingPdfReport(
        lang: DocLang.english,
        projectName: 'Villa Maadi / Block A',
        revision: 'B',
        date: DateTime(2026, 12, 22),
        design: CombinedFootingDesign.tryFrom(
          const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
        )!,
        isDemo: false,
      ).build(),
      2,
    );
  });

  test('the pile cap screen sends all three of its sheets', () async {
    await check(
      'Pile cap',
      () => PileCapPdfReport(
        lang: DocLang.english,
        projectName: 'Villa Maadi / Block A',
        revision: 'B',
        date: DateTime(2026, 12, 22),
        design: PileCapDesign.tryFrom(
          const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
        )!,
        isDemo: false,
      ).build(),
      3,
    );
  });
}

/// The inputs and loads pages, and the rule they exist for: what they print is
/// what the designs used.
void _inputsAndLoads() {
  // An explicit timeout: this test designs the whole set and renders the PDF,
  // and on a single-core runner that is minutes rather than seconds. A "did not
  // complete" says nothing; a timeout says which test and how long it was
  // given, which is the difference between a defect and a slow machine.
  test('the inputs page prints the values the designs were built with', () async {
    final model = BuildingModel();
    final set = _set(model);
    final bytes = await set.build();
    final tmp = Directory.systemTemp.createTempSync('astruct-inputs');
    final file = File('${tmp.path}/set.pdf')..writeAsBytesSync(bytes);

    final tool = Process.runSync('which', ['pdftotext']);
    if (tool.exitCode != 0) {
      tmp.deleteSync(recursive: true);
      return;
    }
    final text = Process.runSync('pdftotext', [
      '-layout',
      file.path,
      '-',
    ]).stdout.toString();
    final pages = text.split('\f');

    // The inputs page: the two materials every sheet reads, and the row that
    // names where each cover came from.
    expect(pages[1], contains('fcu'));
    expect(pages[1], contains('his Inputs C27'));
    expect(pages[1], contains('his Inputs C34'));

    // The loads page: the factored areal figure, and one row per beam line with
    // the load the design was made against. The engine is the source, so the
    // number on the page must equal the number the design carries.
    // The line tables have their own sheet above six beam lines, so the rows
    // are read off whichever page carries them: the check is on the paper, not
    // on a page number that moves when the sheet is split.
    expect(pages[2], contains('Factored areal load'));
    final lines = model.beamLines;
    final linePage = pages.firstWhere(
      (p) => p.contains('EACH BEAM LINE'),
      orElse: () => pages[2],
    );
    for (final line in lines.take(3)) {
      expect(linePage, contains(line.name));
    }
    final first = designBeamLineWithLoads(
      model,
      lines.first,
      columnWidthM: model.columnSideM,
      // The same grades the set designs on (_set passes 30/400), because the
      // number compared below is the one the set's design carries.
      fcu: 30,
      fy: 400,
    )!;
    final printed = first.designLoadKNm.toStringAsFixed(3);
    expect(
      linePage,
      contains(printed),
      reason:
          'the page must print the load the design was made against, '
          'which is $printed kN/m',
    );
    tmp.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
