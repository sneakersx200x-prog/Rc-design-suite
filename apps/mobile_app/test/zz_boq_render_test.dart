import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/boq_pdf.dart';
import 'package:astruct/schedule_engine.dart';

// Renders the bill of quantities page to a PDF a person can look at. It is a
// harness, not a product screen: the page it writes is the page the set prints.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('write the bill of quantities page', () async {
    final model = BuildingModel();
    final boq = BoqPdfReport(
      projectName: 'مشروع تجريبي',
      revision: 'A',
      date: DateTime(2026, 12, 23),
      isDemo: true,
      footings: footingsForModel(model),
      columns: convergeColumns(model).design,
      schedule: scheduleForModel(model),
      pileCap: PileCapDesign(const PileCapInput()),
      combined: CombinedFootingDesign(const CombinedFootingInput()),
      wallCount: 4,
      storeys: model.floors,
      overallHeightM: model.heightM,
      columnLocations: convergeColumns(model).design.byLocation.length,
      columnGroups: convergeColumns(model).design.groups.length,
      beamLineCount: model.beamLines.length,
    );
    final bytes = await boq.build();
    final out = File(
      '/downloads/${Platform.environment['BOQ_OUT'] ?? 'boq_page'}.pdf',
    );
    await out.writeAsBytes(bytes);
    // ignore: avoid_print
    print('wrote ${out.path} ${bytes.length} bytes');
  });
}
