import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';
import 'package:astruct/report/doc_l10n.dart';

// The seismic sheet: it leaves the phone.
//
// Two things are proved here, and the second is the one that matters. The set
// carries a seismic member only when the project holds an input, and it says
// why on the index when it does not. When it does, the printed sheet carries
// the clause and the page on the steps and the base shear the engine computed,
// read back out of the PDF rather than out of the widget tree.

SeismicInput _cairo() => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: DuctilityLevel.limited,
  storeys: [
    for (var k = 0; k < 6; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: true,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

void _project() {
  AppState.instance.project = Project(
    name: 'seismic sheet',
    modules: {
      'app': {'language': 'ar', 'theme': 'dark'},
    },
  );
  AppState.instance.revision.value++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no input in the project: no sheet, and the index says why', () {
    _project();
    final members = seismicMembers(
      lang: DocLang.english,
      projectName: 'p',
      revision: 'A',
      date: DateTime(2026, 12, 24),
      isDemo: false,
    );
    expect(members, hasLength(1));
    expect(members.first.count, 0);
    expect(members.first.absentReason, contains('not been filled'));
  });

  test(
    'the input survives the project file, and the sheet prints it',
    () async {
      _project();
      // Exactly what the page writes when the engineer changes a field.
      AppState.instance.touch(
        kSeismicModule,
        kSeismicInputKey,
        encodeSeismicInput(_cairo()),
      );

      final back = decodeSeismicInput(
        AppState.instance.project!.modules[kSeismicModule]![kSeismicInputKey]
            as String,
      );
      expect(back, isNotNull);
      expect(back!.storeys, hasLength(6));
      expect(back.storeys.first.elasticDriftM, closeTo(0.0018, 1e-9));
      expect(back.system, StructuralSystem.momentFrames);
      expect(back.periodSource, PeriodSource.codeFormula);

      final members = seismicMembers(
        lang: DocLang.english,
        projectName: 'p',
        revision: 'A',
        date: DateTime(2026, 12, 24),
        isDemo: false,
      );
      // The member's own sheet count: three since the limits moved to their
      // own sheet instead of falling off the foot of the second one.
      expect(members.first.count, 3);

      final fonts = await ReportFonts.load();
      final doc = pw.Document();
      final pages = members.first.page!(fonts, doc, 1, 3);
      // Three sheets since 25 December: the limits had fallen off the foot of
      // the second one and the sheet still promised them in its subtitle. The
      // paper carries its assumptions and its gaps or it does not claim them.
      expect(pages, hasLength(3));
      for (final p in pages) {
        doc.addPage(p);
      }
      final bytes = await doc.save();
      final file = File('/tmp/seismic-sheet.pdf')..writeAsBytesSync(bytes);
      expect(bytes.length, greaterThan(2000));

      final text = Process.runSync('pdftotext', [
        '-layout',
        file.path,
        '-',
      ]).stdout.toString();
      // The number the chapter's example prints, and the clause it came from.
      // R = 4.25 by 6-8-2-1 while the detailing is not in the build.
      expect(text, contains('302.91'));
      expect(text, contains('8-16'));
      expect(text, contains('p.136'));
      // The chain, the checks and what the sheet does not do.
      expect(text, contains('8-8-2-6'));
      expect(text, contains('8-8-3-2'));
      // The vertical-spectrum limit is on the sheet; its page, not its clause
      // number, is what the extraction keeps in order.
      expect(text, contains('p.124'));
      // The storeys, one line each.
      expect(text, contains('86.54'));
    },
  );
}
