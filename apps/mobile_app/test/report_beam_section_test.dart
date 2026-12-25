// The report's project data block names the beam's section, not half of it.
//
// The sheet prints the beam width on its own; the report prints the section the
// way the results screen's key does, width by depth. The width stays the row's
// own value - a project that has not entered one keeps its missing row, it does
// not borrow the model's default - and the depth is the beam engine's.

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/report/project_report_button.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the section is the width by the designed depth', () {
    expect(beamSectionValue('250', 700), '250 × 700');
    expect(beamSectionValue('300', 650.4), '300 × 650');
  });

  test('a width the project has not entered is not completed for it', () {
    final rows = projectDataSectionsForReport()
        .expand((section) => section.$2)
        .toList();

    // This test runs with no saved project: the beam width row is missing, so
    // there is no section row and no depth printed beside a width nobody
    // entered.
    final width = rows.where((r) => r.label == tr('Beam width')).toList();
    if (width.isEmpty) {
      expect(rows.any((r) => r.label == tr('Beam section')), isFalse);
    } else {
      expect(width.single.unit, isNot('mm'));
    }
    expect(AppState.instance.project, isNull);
  });
}
