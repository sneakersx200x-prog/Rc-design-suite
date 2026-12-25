import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/report_shell.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/footing_engine.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/report/footing_pdf.dart';
import 'package:astruct/report/report_fonts.dart';

import 'schedule_materials_fixture.dart';

import 'wall_fixture.dart';

// A line on paper is one script, and this is the check on the strip that makes
// it so.
//
// The report writers are English by design; the engines are not. A column is
// 'داخلي | interior' in the engine, a slab row is 'العمق الفعّال | Effective
// depth d', a punching verdict is 'ℹ داخلي فقط | interior only'. Every one of
// them is stripped to its English half before it reaches the page - and until
// this test existed, nothing checked that it happened. A writer that printed
// the engine's own label would set Arabic in the Latin face, which lays its
// words out backwards and breaks its joining forms: his own name came out of
// that once, on every sheet, looking like a name nobody has.
//
// So the set is built the way the PDF button builds it, every string the shell
// sets in the Latin style is captured with the line that handed it in, and any
// string carrying an Arabic letter fails - unless it is one of the exemptions
// below, each named with its reason. A fourth one has to be added here on
// purpose.
void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  // The project's grades: a set with no grades prints a refusal where the
  // numbers would be, which is the answer working, so the test supplies them.
  setUp(projectWithMaterials);

  TestWidgetsFlutterBinding.ensureInitialized();

  /// The clause letter ج, and nothing else.
  ///
  /// ECP prints the item letter of 4-2-5-1 in Arabic, so a Latin sentence that
  /// cites the clause carries one Arabic letter. Writing 'g' would misquote the
  /// clause, and putting the letter on a line of its own reads worse than the
  /// sentence does. One letter inside an identifier is not a line in two
  /// scripts.
  ///
  /// Each entry is the line, and the first words of the string, so an
  /// exemption cannot widen: a different Arabic string fails even if it starts
  /// the same way. They are keyed by the words and not by the line number
  /// because two of the three are page-level strings, and the pdf writer lays
  /// those out later, so the stack at that moment is the writer's own page
  /// code, not the line in footing_pdf that wrote them.
  String bare(String s) => s.replaceAll(RegExp(r'\d+(\.\d+)?'), '#');

  const exemptions = <String, String>{
    // lib/report/footing_pdf.dart:282
    'from the column bars, cl 4-2-5-1-ج':
        'the clause letter: item ج of 4-2-5-1, as the code prints it',
    // lib/report/footing_pdf.dart:190
    'ECP 203-2025 · depth 4-2-1 and 4-2-2, dowel anchorage 4-2-5-1-ج':
        'the same clause letter, in the sheet subtitle',
    // lib/report/footing_pdf.dart:287, with lib/report/thickness_sentence.dart:48
    'The governing footing is the one whose utilisation is highest.':
        'the same clause letter, inside the governing-footing note',
    // lib/report/footing_pdf.dart: the dowel note, whose first word is the bar
    // count and so changes with the footing. The matcher below compares the
    // numbers cut out of both sides, which is what lets this one entry cover
    // '8 φ' and '40 φ' without widening to any line that carries the letter.
    '40 φ of cl 4-2-5-1-ج': 'the same clause letter, in the dowel note',
  };

  test('no Arabic reaches the Latin style, but the clause letter', () async {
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
    FootingsProject.shared
      ..setMaterials(fcu: 30, fy: 400)
      ..setServiceRatio(
        const ServiceRatio(
          ratio: 1.44496908375492,
          raw: 1.44496908375492,
          capped: false,
        ),
      )
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    final set = setForModel(
      lang: DocLang.english,
      model,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      walls: designWalls(demoWalls, demoWallConfig),
      // The schedule refuses a footing the project has no soil report for, so
      // the set is built on a project that has one: without it the footing row
      // is not there and the exemption below has nothing to fire on.
      schedule: scheduleForModel(model),
      punching: punch.design(const PunchConfig(fcu: 30))!,
      slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
    );
    await set.build();

    final arabic = RegExp(r'[\u0600-\u06FF]');
    final failures = <String>[];
    final seenExemptions = <String>{};
    for (final entry in ReportShell.audit) {
      final cut = entry.indexOf('\u0001');
      final where = entry.substring(0, cut);
      final text = entry.substring(cut + 1);
      if (!arabic.hasMatch(text)) continue;
      final exempt = exemptions.keys
          .where((k) => bare(text).startsWith(bare(k)))
          .toList();
      if (exempt.isNotEmpty) {
        seenExemptions.add(exempt.first);
        continue;
      }
      failures.add('$where  "$text"');
    }

    expect(
      failures,
      isEmpty,
      reason:
          'Arabic was set in the Latin style. It prints with its words in '
          'reverse order and its letters unjoined. Strip the Arabic half, or '
          'set the line in the Arabic face - and if the Arabic belongs there, '
          'add the line to the exemptions with its reason.\n'
          '${failures.join('\n')}',
    );
    // The footing exemptions are checked in the test below, on a page that has
    // a footing to print. This set is built with no project open, so
    // footingsConfigFromAppState() has no grades to design with, the footing
    // detail page takes its no-results branch, and requiring those three here
    // asked this test to prove something its own fixture cannot produce. The
    // list is still checked for staleness - just where the pages exist.
    expect(exemptions.keys.toSet().containsAll(seenExemptions), isTrue);
    expect(ReportShell.audit.length, greaterThan(3000));
  });

  test('the footing detail page keeps its three exemptions', () async {
    final f = await ReportFonts.load();
    final design = FootingsDesign(
      FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        exposureClass: 1,
        fcu: 30,
        fy: 420,
        serviceRatio: 1.4,
        correctedCover: true,
      ),
      [
        FootingInput(
          code: 'C1',
          type: FootingType.interior,
          puKN: 800,
          columnBMm: 400,
          columnHMm: 400,
          mxKNm: 40,
          myKNm: 0,
          dowelCount: 8,
        ),
        FootingInput(
          code: 'C2',
          type: FootingType.edge,
          puKN: 600,
          columnBMm: 350,
          columnHMm: 400,
          mxKNm: 30,
          myKNm: 0,
          dowelCount: 6,
        ),
      ],
    );
    expect(design.results, isNotEmpty);
    ReportShell.audit.clear();
    final report = FootingPdfReport(
      lang: DocLang.english,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      design: design,
      isDemo: true,
    );
    final doc = pw.Document();
    // The page's words are set when it is laid out, not when it is built, so
    // the document is actually written: a page that is only constructed records
    // nothing and this test would pass over an empty list.
    doc.addPage(report.detailPage(f, doc, sheetNumber: 2, sheetCount: 3));
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(500));
    final seen = <String>{};
    final arabic = RegExp(r'[\u0600-\u06FF]');
    for (final entry in ReportShell.audit) {
      final text = entry.substring(entry.indexOf('\u0001') + 1);
      final exempt = exemptions.keys
          .where((k) => bare(text).startsWith(bare(k)))
          .toList();
      if (exempt.isNotEmpty) {
        seen.add(exempt.first);
        continue;
      }
      expect(
        arabic.hasMatch(text),
        isFalse,
        reason: 'Arabic was set in the Latin style: "$text"',
      );
    }
    expect(
      seen,
      exemptions.keys.toSet(),
      reason:
          'an exemption that stops firing is a stale line or a strip that now '
          'covers it: either way the list is lying',
    );
  });
}
