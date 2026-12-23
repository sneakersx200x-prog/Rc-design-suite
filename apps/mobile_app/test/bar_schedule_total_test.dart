// The card and the body must add up.
//
// A schedule whose printed rows do not sum to the printed total is worse than a
// missing total: the reader adds the column by eye and finds a number that
// disagrees, and there is no way to tell which of the two is wrong. This walks
// every element the page builds and checks the two against each other at the
// precision they are printed to.
//
// It also holds the second half of the same rule: no row or note may describe a
// state the sheet has moved past. "Proposed" was right while the sheet had no
// lap; it is a lie the moment the sheet computes one.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);

  test('the printed rows add up to the printed total, on every element', () {
    final elements = scheduleElementsForTest();
    expect(elements, isNotEmpty);
    for (final e in elements) {
      final printed = e.rows.fold<double>(
        0,
        (a, r) => a + double.parse(r.weightKg.toStringAsFixed(1)),
      );
      expect(
        printed,
        closeTo(e.totalKg, 0.15 * (e.rows.isEmpty ? 1 : e.rows.length) + 0.05),
        reason: '${e.code}: printed rows $printed against total ${e.totalKg}',
      );
    }
  });

  test('no row calls a number proposed', () {
    for (final e in scheduleElementsForTest()) {
      for (final r in e.rows) {
        expect(
          '${r.rule} ${r.cannotCount}'.toLowerCase(),
          isNot(contains('proposed')),
          reason: '${r.mark} still says proposed',
        );
      }
      for (final n in e.notes) {
        expect(
          n.toLowerCase(),
          isNot(contains('proposed')),
          reason: '${e.code} note still says proposed',
        );
      }
    }
  });
}
