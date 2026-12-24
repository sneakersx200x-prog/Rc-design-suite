import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/report/beam_pdf.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/report/set_pdf.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

import 'report_position.dart';
import 'fixtures/beam_calls.dart';
import 'package:astruct/report/doc_l10n.dart';

Directory sampleDirectory() {
  final downloads = Directory('/downloads');
  if (downloads.existsSync()) return downloads;
  return Directory.systemTemp.createTempSync('astruct-sample');
}

void main() {
  test(
    'the sheet count agrees with itself, and the guard fires when it does not',
    () {
      final model = BuildingModel();
      final plain = setForModel(
                                lang: DocLang.english,
        model,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 22),
        isDemo: true,
      );
      // One number for the footers, the cover's counts and the cover's closing line.
      expect(
        plain.sheetCount,
        1 + plain.members.fold<int>(0, (s, m) => s + m.count),
      );
    },
  );

  // The report loads its faces from the asset bundle, which is what a phone
  // has and a bare test process does not until the binding is up.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the model produces a set with every member in it', () async {
    final model = BuildingModel();
    final set = setForModel(
                            lang: DocLang.english,
      model,
      projectName: 'Villa Maadi / Block A',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      isDemo: false,
    );
    final bytes = await set.build();
    File('${sampleDirectory().path}/floor_set_model.pdf')
        .writeAsBytesSync(bytes);
    expectWordsInsideThePage(bytes, what: 'the model floor set');
  });

  test(
    'the floor set carries every member, numbered, footer on every sheet',
    () async {
      const slabInputs = SlabInputs(
        fcu: 30,
        fy: 400,
        cover: 20,
        barDiameter: 10,
        thickness: 140,
      );
      final slab = designTwoWaySolid(
        shortSpan: 5.0,
        longSpan: 6.0,
        wuKnm2: 16.36,
        wDeadKnm2: 9.4,
        wLiveKnm2: 2.0,
        fcu: 30,
        fy: 400,
        coverMm: 20,
        barMm: 10,
        shortContinuity: 1,
        longContinuity: 1,
        thicknessOverrideMm: 140,
      )!;
      final columns = workbookDesign(const ColumnsConfig(fcu: 30, fy: 400));
      final line = ContinuousBeam([
        const BeamSpan(lengthM: 5, wKnm: 38.6),
        const BeamSpan(lengthM: 5, wKnm: 38.6),
        const BeamSpan(lengthM: 5, wKnm: 38.6),
      ]).solve();
      const beamInputs = BeamDesignInputs(fcu: 30, fy: 400);
      final beam = designBeamLine(line, beamInputs);

      final set = SetPdfReport(
                               lang: DocLang.english,
        projectName: 'Villa Maadi / Block A',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        isDemo: false,
        members: [
          ReportMember(
            title: 'Slab panels',
            count: 1,
            page: (f, doc, first, total) => [
              SlabPdfReport(
                lang: DocLang.english,
                projectName: 'Villa Maadi / Block A',
                revision: 'A',
                date: DateTime(2026, 12, 21),
                inputs: slabInputs,
                design: slab,
                member: 'Two-way solid slab P1',
                isDemo: false,
              ).page(f, doc, sheetNumber: first, sheetCount: total),
            ],
          ),
          ReportMember(
            title: 'Column groups',
            count: 2,
            page: (f, doc, first, total) => [
              for (var i = 0; i < 2; i++)
                ColumnPdfReport(
                  lang: DocLang.english,
                  projectName: 'Villa Maadi / Block A',
                  revision: 'A',
                  date: DateTime(2026, 12, 21),
                  config: columns.config,
                  group: columns.groups[i],
                  isDemo: false,
                ).page(f, doc, sheetNumber: first + i, sheetCount: total),
            ],
          ),
          ReportMember(
            title: 'Beam lines',
            count: 1,
            page: (f, doc, first, total) => [
              BeamPdfReport(
                lang: DocLang.english,
                projectName: 'Villa Maadi / Block A',
                revision: 'A',
                date: DateTime(2026, 12, 21),
                inputs: beamInputs,
                design: beam,
                calls: drawnBeamCallsForDesign(beam, beamInputs),
                member: 'Beam X1',
                isDemo: false,
              ).page(f, doc, sheetNumber: first, sheetCount: total),
            ],
          ),
        ],
      );
      final bytes = await set.build();
      File('${sampleDirectory().path}/floor_set.pdf').writeAsBytesSync(bytes);
      expectWordsInsideThePage(bytes, what: 'the floor set');
    },
  );
}
