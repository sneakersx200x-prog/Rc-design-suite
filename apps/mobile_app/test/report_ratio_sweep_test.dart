import 'package:astruct/column_engine.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/report/beam_pdf.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'engine_fixtures.dart';

/// The fixture the report used to hard-code; a test states it now.
const _slabFixture = SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10);

// Every ratio a sheet prints must divide from the numbers printed beside it.
// This walks the whole floor: every panel, every column group and every beam
// line the model holds, and counts the ratio cells it checked so the count can
// be reported rather than claimed.

void main() {
  // The grades are the project's, and the app has no fallback for them: a test
  // with no project gets a refusal from every engine it asks.
  setUp(installFixtureProject);
  tearDown(clearFixtureProject);

  // The report builds its PDF from the fonts in the app's asset bundle,
  // and loading an asset needs the binding. Without this the test dies on
  // the build machine with "Binding has not yet been initialized", which
  // is a fact about the test and not about the report.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every ratio on every sheet of the floor divides', () {
    final model = BuildingModel();
    final columns = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final failures = <String>[];
    final checked = <String>[];
    var sheets = 0;

    for (final p in model.panels) {
      final design = twoWayDesignFor(model, p, slab: _slabFixture);
      if (design == null) continue;
      sheets++;
      final r = SlabPdfReport(
        lang: DocLang.english,
        projectName: 'Sweep',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        inputs: SlabInputs(
          fcu: 30,
          fy: 400,
          cover: 20,
          barDiameter: 10,
          thickness: model.slabThicknessM * 1000,
        ),
        design: design,
      );
      for (final c in r.ratioCells) {
        checked.add('slab ${p.id}: $c');
      }
      failures.addAll(r.disagreements().map((d) => 'slab ${p.id}: $d'));
    }

    for (final g in columns.design.groups) {
      sheets++;
      final r = ColumnPdfReport(
        lang: DocLang.english,
        projectName: 'Sweep',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        config: columns.design.config,
        group: g,
      );
      for (final c in r.ratioCells) {
        checked.add('column ${g.code}: $c');
      }
      failures.addAll(r.disagreements().map((d) => 'column ${g.code}: $d'));
    }

    for (final line in model.beamLines) {
      final d = designBeamLineWithLoads(
        model,
        line,
        columnWidthM: model.columnSideM,
      )!;
      sheets++;
      final r = BeamPdfReport(
        lang: DocLang.english,
        projectName: 'Sweep',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        inputs: d.inputs,
        design: d.design,
        calls: drawnBeamCalls(
          beamElementSchedules(model, line, d, nominalMaxAggMm: 20).first,
        ),
        member: 'Beam ${line.name}',
      );
      for (final c in r.ratioCells) {
        checked.add('beam ${line.name}: $c');
      }
      failures.addAll(r.disagreements().map((x) => 'beam ${line.name}: $x'));
    }

    // ignore: avoid_print
    print(
      'swept $sheets sheets, ${checked.length} ratio cells, ${failures.length} disagreements',
    );
    expect(sheets, greaterThan(0));
    expect(failures, isEmpty, reason: failures.join('\n'));
    expect(
      checked.length,
      greaterThanOrEqualTo(sheets * 2),
      reason: 'every sheet must check at least two ratios',
    );
  });
}
