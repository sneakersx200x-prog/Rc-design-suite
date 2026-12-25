// The bill's arithmetic, and what it refuses to invent.
//
// A quantity that becomes money has two ways to be wrong: a part left out
// silently, and a part guessed. This test holds both: the waste is the stated
// percentage of the designed steel, and the two parts the rows cannot supply
// are absent and named - not zero, not a percentage of a guess.

import 'package:astruct/bar_schedule.dart';
import 'package:astruct/materials/steel_quantity.dart';
import 'package:flutter_test/flutter_test.dart';

ElementSchedule column(
  int bars,
  double phi,
  double cutMm, {
  int laps = 0,
  int anchorages = 0,
}) => ElementSchedule(
  code: 'C1',
  kind: 'Column',
  basis: 'per column of the group',
  rows: [
    BarScheduleRow(
      mark: 'C1-M',
      role: 'main, per column',
      diameterMm: phi,
      shape: ScheduleShape.straight,
      cutMm: cutMm,
      count: bars,
      laps: laps,
      anchorages: anchorages,
    ),
  ],
);

void main() {
  final schedules = [column(8, 16, 3100), column(4, 12, 2800)];

  test('the designed part is the schedule total, to the printed tenth', () {
    final q = SteelQuantity.of(
      schedules: schedules,
      ldMm: 828,
      lapMm: 800,
      wastePercent: 8,
    );
    final printed = schedules.fold<double>(0, (a, e) => a + e.totalKg);
    expect(q.designedKg, closeTo(printed, 1e-9));
    expect(q.byKind['Column'], closeTo(printed, 1e-9));
  });

  test('the waste is the stated percentage of the designed steel', () {
    final q = SteelQuantity.of(
      schedules: schedules,
      ldMm: 828,
      lapMm: 800,
      wastePercent: 8,
    );
    expect(q.wasteKg, closeTo(q.designedKg! * 0.08, 1e-9));
    expect(q.computedKg, closeTo(q.designedKg! * 1.08, 1e-9));
  });

  test('laps and anchorage are absent and named, never zero', () {
    final q = SteelQuantity.of(
      schedules: schedules,
      ldMm: 828,
      lapMm: 800,
      wastePercent: 8,
    );
    expect(q.complete, isFalse);
    expect(q.lapsKg, isNull);
    expect(q.anchorageKg, isNull);
    expect(q.missing.map((p) => p.name), ['laps', 'anchorage']);
    expect(q.part('laps').basis, contains('spliced'));
    expect(q.part('anchorage').basis, contains('anchored end'));
  });

  test(
    'a row that states a lap and an anchored end is counted at its length',
    () {
      // A column bar: one splice at the floor, no anchored end. The lap is the
      // lap length times the bar's own weight per metre, once per bar.
      final rows = [column(8, 16, 3100, laps: 1)];
      final q = SteelQuantity.of(
        schedules: rows,
        ldMm: 828,
        lapMm: 1040,
        wastePercent: 8,
      );
      final perMetre = 16 * 16 / 162.2;
      expect(q.lapsKg, closeTo(8 * 1.040 * perMetre, 1e-9));
      expect(q.anchorageKg, isNull, reason: 'no end is stated as anchored');

      // Two anchored ends on a beam bar are two development lengths.
      final beam = [column(4, 20, 5000, anchorages: 2)];
      final q2 = SteelQuantity.of(
        schedules: beam,
        ldMm: 828,
        lapMm: 800,
        wastePercent: 8,
      );
      expect(q2.anchorageKg, closeTo(4 * 2 * 0.828 * (20 * 20 / 162.2), 1e-9));
      expect(q2.lapsKg, isNull);
    },
  );

  test('no length for the project is said as such', () {
    final q = SteelQuantity.of(
      schedules: schedules,
      ldMm: null,
      lapMm: null,
      wastePercent: 8,
    );
    expect(q.part('laps').basis, contains('no lap length'));
    expect(q.part('anchorage').basis, contains('no development length'));
  });
}
