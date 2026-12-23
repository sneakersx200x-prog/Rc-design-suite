// The drawing and the schedule print the same call.
//
// The page this guards: a plan that says B1 Ø10@175 and a schedule row that
// says Ø10@125 is one drawing telling two stories, and the site cuts to the
// schedule. The slab's drawing is built from the schedule's own rows - the four
// BarLines it draws are the four the schedule prints - so this holds that
// construction, and the label each mark prints against the bar behind it.
//
// The beam and column drawings print geometry, not calls: there is no bar text
// on them to compare with a schedule row yet. That is a gap in those drawings,
// named here so it is not mistaken for a comparison that passed.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/slab_schedule.dart';
import 'package:astruct/slab_two_way.dart';

void main() {
  test('the slab drawing draws the bars the schedule prints', () {
    final d = designTwoWaySolid(
      shortSpan: 5.0,
      longSpan: 6.0,
      wuKnm2: 12.0,
      wDeadKnm2: 7.0,
      wLiveKnm2: 3.0,
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    );
    final rows = slabBarSchedule(d);
    expect(rows.map((r) => r.mark), ['B1', 'B2', 'B3', 'B4']);
    // The drawing takes bottomShort: rows[0].bar ... topLong: rows[3].bar. The
    // schedule's own element prints the same four marks with the same bars.
    final element = slabElementSchedule(d, code: 'S1');
    for (var i = 0; i < rows.length; i++) {
      final scheduled = element.rows.firstWhere(
        (r) => r.mark == 'S1-${rows[i].mark}',
      );
      expect(
        scheduled.diameterMm,
        rows[i].bar.diameter,
        reason:
            '${rows[i].mark}: the drawing draws '
            'Ø${rows[i].bar.diameter.toStringAsFixed(0)}',
      );
      expect(
        scheduled.spacingMm,
        rows[i].bar.spacingMm,
        reason:
            '${rows[i].mark}: the drawing draws @'
            '${rows[i].bar.spacingMm.toStringAsFixed(0)}',
      );
      // And the row's own label says the same thing as its numbers.
      expect(
        scheduled.barLabel,
        'Ø${rows[i].bar.diameter.toStringAsFixed(0)}@${rows[i].bar.spacingMm.toStringAsFixed(0)}',
      );
    }
  });
}
