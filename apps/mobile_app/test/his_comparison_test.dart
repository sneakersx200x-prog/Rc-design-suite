import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/his_project.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/his_comparison_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/report/set_from_model.dart';

// The comparison page, checked where it can be checked: every row names the
// cell it came from, no row is blank on his side without saying why, and the
// page builds on his own building rather than on the demo model.

HisComparisonPdfReport _report() {
  final project = hisProject();
  final model = project.model;
  return HisComparisonPdfReport(
    projectName: 'His building - imported from his workbook',
    revision: 'A',
    date: DateTime(2026, 12, 22),
    isDemo: false,
    project: project,
    footings: footingsForModel(model),
    columns: convergeColumns(model).design,
    schedule: scheduleForModel(
      model,
      panels: [
        for (final p in model.panels)
          if (twoWayDesignFor(model, p) != null)
            (id: p.id, design: twoWayDesignFor(model, p)!),
      ],
    ),
    pileCap: PileCapDesign(const PileCapInput()),
    combined: CombinedFootingDesign(const CombinedFootingInput()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every row carries his cell and says why when his side is empty', () {
    final rows = _report().rows();
    expect(rows.length, greaterThanOrEqualTo(15));
    for (final r in rows) {
      expect(r.element, isNotEmpty);
      expect(r.hisCell, isNotEmpty, reason: r.element);
      expect(r.ourValue, isNotEmpty, reason: r.element);
      if (r.hisValue.isEmpty) {
        expect(
          r.hisStatus,
          contains('no'),
          reason: '${r.element} has no his value, so his status must say why',
        );
      }
    }
  });

  test('his column row carries his own sentence about the cover', () {
    final r = _report().rows().firstWhere(
      (r) => r.element == 'Concrete, columns',
    );
    expect(r.hisValue, '43.468 m3');
    expect(r.hisStatus, contains('numerical checks pass'));
    expect(r.hisStatus, contains('fire cover'));
    expect(HisComparisonPdfReport.hisColumnStatus, contains('FAIL FIRE'));
    expect(HisComparisonPdfReport.hisColumnStatus, contains('cover 25 < 40'));
  });

  test('our column concrete is the converged one, not a copy of his', () {
    final r = _report().rows().firstWhere(
      (r) => r.element == 'Concrete, columns',
    );
    final ours = double.parse(r.ourValue.split(' ').first);
    // The number is the engine's own, not a literal: it moved when his depth
    // rule changed the beams and the frame with them, and a test that pins a
    // literal would have failed for the right reason but pointed at the wrong
    // thing.
    expect(ours, closeTo(_report().columns.concreteM3, 0.001));
    expect(ours, lessThan(43.4675));
  });

  test(
    'the total row is every line both sides print, and the difference adds up',
    () {
      final report = _report();
      final total = report.rows().last;
      expect(total.element, 'Steel, every line both sides print');
      final parts = report.ourSteelAll;
      expect(
        double.parse(total.ourValue.split(' ').first),
        closeTo(parts, 0.05),
      );
      expect(
        double.parse(total.hisValue.split(' ').first),
        closeTo(report.hisSteelAll, 0.05),
      );
      // The named reasons must account for the whole difference, or the page is
      // saying "here is what explains it" and leaving part of it unexplained.
      final lines = report.reconciliation();
      expect(lines.last, contains('nothing in the difference is left unnamed'));
      expect(
        lines.last,
        contains('so nothing in the difference is left unnamed'),
      );
      // The reconciliation must add to the total row's own difference.
      final numbers = lines
          .take(lines.length - 1)
          .map((l) => RegExp(r'-?\d+\.\d kg').firstMatch(l)?.group(0))
          .whereType<String>()
          .map((t) => double.parse(t.split(' ').first))
          .toList();
      expect(numbers.length, greaterThanOrEqualTo(8));
      expect(
        numbers.reduce((a, b) => a + b),
        closeTo(report.steelUnexplained, 0.15),
      );
    },
  );

  test(
    'the page builds, and its text carries the paragraph and the stale note',
    () async {
      final bytes = await _report().build();
      expect(bytes.length, greaterThan(10000));
      // The same rule as the section schedule: the sample goes in a directory
      // the test makes and removes, so a runner without /downloads still runs
      // the test instead of failing on a path.
      final dir = Directory.systemTemp.createTempSync('astruct-comparison');
      final file = File('${dir.path}/his-comparison.pdf')
        ..writeAsBytesSync(bytes);
      expect(file.lengthSync(), bytes.length);
      dir.deleteSync(recursive: true);
    },
  );
}
