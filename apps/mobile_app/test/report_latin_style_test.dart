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
      final exempt = exemptions.keys.where(text.startsWith).toList();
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
    // An exemption that stops firing is a stale line number or a strip that
    // now covers it: either way the list is lying, and it says so.
    expect(seenExemptions, exemptions.keys.toSet());
    expect(ReportShell.audit.length, greaterThan(3000));
  });
}
