import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/family_verdict.dart';
import 'package:astruct/verification/element_checks.dart';
import 'package:astruct/verification/verification_check.dart';

import 'fixtures/his_project.dart';

// The badge and the row's check sheet are one answer.
//
// The engine computes the steel floor (cl. 6-4-7-أ) and the steel ceiling
// (cl. 6-4-7-ب) on every group, and the check sheet printed them with their own
// verdicts. columnGroupStatus did not read either: it read the utilisations,
// whether the published size carries its demand, and the cover, and then fell
// through to the generic REVIEW sentence. So a column under its minimum steel
// said REVIEW on the strip and FAIL in its own sheet.
//
// This test holds the two together: for every group in his building, a FAIL in
// the check sheet's steel rows has to show up as a FAIL in the status, and a
// status that is not a FAIL has to have no FAIL in those rows.

void main() {
  final design = modelColumnDesign(hisProject().model, const ColumnsConfig(fcu: 30, fy: 400));
  final lambdaLimit = design.config.lambdaLimit;

  test('a failing steel check is a failing status', () {
    var checked = 0;
    for (final g in design.groups) {
      final checks = columnVerification(g, lambdaLimit: lambdaLimit);
      final steel = checks.checks.where(
        (c) => c.id == 'steel_min' || c.id == 'steel_pct',
      );
      if (steel.isEmpty) continue;
      checked++;
      final anyFail = steel.any((c) => c.verdict == CheckVerdict.fail);
      final status = columnGroupStatus(g, fireCoverPass: true);
      if (anyFail) {
        expect(
          status,
          startsWith('FAIL'),
          reason:
              '${g.code}: the check sheet fails '
              '${steel.where((c) => c.verdict == CheckVerdict.fail).map((c) => c.id).join(', ')} '
              'and the badge says "$status"',
        );
      }
      // The other direction: a badge that claims FAIL has to have a reason
      // somebody computed, not a sentence written here.
      if (status.startsWith('FAIL')) {
        final named = status.contains('steel') ||
            status.contains('utilisation') ||
            status.contains('does not carry');
        expect(named, isTrue, reason: '${g.code}: FAIL with no computed cause');
      }
    }
    expect(checked, greaterThan(0));
  });
}
