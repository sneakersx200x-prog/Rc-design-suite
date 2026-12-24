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
}
