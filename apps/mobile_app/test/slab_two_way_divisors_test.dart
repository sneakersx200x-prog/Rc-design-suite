// The three denominators of Eq 6-7, and which way round they go.
//
// Eq 6-7-a/b/c, p. 6-8 (guide/slab-readings.md, read from the 2025 print):
//   Ms = α·w·a²/8   simply supported on its four edges
//   Ms = α·w·a²/10  continuous one end
//   Ms = α·w·a²/12  continuous both ends
//
// The engine carried [12, 10, 8], which is those three reversed: a simply
// supported panel was designed for a third less sagging moment than the clause
// asks, and a panel continuous both ends for half again as much. The panel the
// workbook pins is continuous one end, so its /10 was right and the reversal
// never showed on the one case anybody was checking.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_two_way.dart';

TwoWayDesign panel({
  required int shortContinuity,
  required int longContinuity,
}) => designTwoWaySolid(
  shortSpan: 5,
  longSpan: 6,
  wuKnm2: 12.853,
  wDeadKnm2: 6.895,
  wLiveKnm2: 2.0,
  fcu: 25,
  fy: 400,
  coverMm: 20,
  barMm: 10,
  shortContinuity: shortContinuity,
  longContinuity: longContinuity,
  thicknessOverrideMm: 140,
)!;

void main() {
  test('a panel simply supported on its edges is designed for α w a² / 8', () {
    final d = panel(shortContinuity: 0, longContinuity: 0);
    final byClause = d.alpha * 12.853 * 25 / 8;
    expect(d.mPosShortCode, closeTo(byClause, 1e-9));
  });

  test('one end continuous takes /10, which is the case his sheet pins', () {
    final d = panel(shortContinuity: 1, longContinuity: 1);
    // Slabs!BY24 = 14.459625: α 0.45 on w a² / 10. Unchanged by the correction.
    expect(d.mPosShortCode, closeTo(14.459625, 1e-5));
  });

  test('both ends continuous takes /12, not /8', () {
    final d = panel(shortContinuity: 2, longContinuity: 2);
    expect(d.mPosShortCode, closeTo(d.alpha * 12.853 * 25 / 12, 1e-9));
  });

  test('more continuity never raises the sagging moment', () {
    final simply = panel(shortContinuity: 0, longContinuity: 0).mPosShortCode;
    final oneEnd = panel(shortContinuity: 1, longContinuity: 1).mPosShortCode;
    final both = panel(shortContinuity: 2, longContinuity: 2).mPosShortCode;
    expect(simply, greaterThan(oneEnd));
    expect(oneEnd, greaterThan(both));
  });

  test('the design still takes the larger of the two routes', () {
    final d = panel(shortContinuity: 0, longContinuity: 0);
    expect(d.mPosShort, greaterThanOrEqualTo(d.mPosShortCode));
    expect(d.mPosShort, greaterThanOrEqualTo(d.mPosShortTable));
  });
}
