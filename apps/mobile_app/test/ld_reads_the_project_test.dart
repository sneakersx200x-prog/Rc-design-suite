// The anchorage length is the project's grade's, not the engine's.
//
// `LdRule` and `LdCode` held 30 and 400, and the bar schedule built both with
// no argument, so a project on C40 had its rows printed with the C30 band: the
// same bar, a different building's anchorage, and no page said so.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/ld_code.dart';
import 'package:astruct/ld_rule.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/schedule_screen.dart';
import 'package:astruct/design/element_status.dart';

import 'fixtures/his_project.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the row Ld follows the project grade, band and all', () {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('ld grade');
    p.setValue('slab', 'fcu', 40.0);
    p.setValue('slab', 'fy', 400.0);
    final model = hisProject().model;
    final schedule = scheduleForModel(model);
    final row = schedule.rows.firstWhere((r) => r.ldCodeMm > 0);
    // C40 is the 42 band, not the 50 the C30 default carried.
    expect(LdRule(fcu: 40).k, 42);
    expect(LdRule(fcu: 30).k, 50);
    final expected = LdCode(fcu: 40, fy: 400).finalLd(
      double.parse(RegExp(r'T(\d+)').firstMatch(row.bottomBars)!.group(1)!),
    );
    expect(row.ldCodeMm, closeTo(expected, 1e-9));
  });

  test('no grade, no anchorage length', () {
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('ld no grade');
    final model = hisProject().model;
    // The beam refuses first, so the schedule has no row to print an Ld on.
    expect(scheduleForModel(model).rows, isEmpty);
  });

  test('the sheet word is read off the rows, not written by the page', () {
    ScheduleRow row({required double has, required double needs}) =>
        ScheduleRow(
          mark: 'X1',
          member: 'Beam X1',
          section: '250x500',
          bottomBars: '3 T16',
          topBars: '2 T16',
          topLayers: 1,
          stirrups: '-',
          steelKg: 1,
          status: '',
          ldBottomMm: 672,
          ldTopMm: 874,
          availableMm: 0,
          ldCodeMm: 898,
          ldRequiredMm: needs,
          ldLeftMm: has,
          anchorage: '',
        );
    expect(scheduleStatus(const []), ElementStatus.invalid);
    expect(scheduleStatus([row(has: 1048, needs: 1021)]), ElementStatus.review);
    // 672 is his ladder's Ld, not the available length: the row is judged on
    // what the bar has against what the clause needs.
    expect(scheduleStatus([row(has: 900, needs: 1021)]), ElementStatus.fail);
  });
}
