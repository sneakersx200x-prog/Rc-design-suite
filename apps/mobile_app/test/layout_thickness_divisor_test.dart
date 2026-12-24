// Which span/depth list a panel is measured against, held at the seam where it
// was wrong.
//
// layout_engine.dart's panelThickness applied [35, 40, 45] to every panel. That
// is 6-2-1-3-2's list for a two-way slab; the mandatory floor for a ONE-WAY slab
// is 6-2-1-2-1 item 2 - L/30 simply supported, L/35 one end, L/40 both - and
// 30/35 = 0.857, so a simply supported one-way slab was allowed to be 14.3%
// thinner than the clause's floor.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/layout_engine.dart';

void main() {
  test('a simply supported one-way panel is L/30, not L/35', () {
    final t = panelThickness(
      shortSpanM: 4,
      longSpanM: 9, // ratio 2.25: one-way
      fyMpa: 400,
      shortContinuity: 0,
      longContinuity: 0,
    );
    expect(t.ratioMm, closeTo(4000 / 30, 1e-6));
    expect(t.governedBy, 'a/30');
    expect(t.requiredMm, greaterThanOrEqualTo(4000 / 30 - 1e-6));
  });

  test('one end and both ends continuous follow the same list', () {
    final one = panelThickness(
      shortSpanM: 4,
      longSpanM: 9,
      fyMpa: 400,
      shortContinuity: 1,
      longContinuity: 1,
    );
    final both = panelThickness(
      shortSpanM: 4,
      longSpanM: 9,
      fyMpa: 400,
      shortContinuity: 2,
      longContinuity: 2,
    );
    expect(one.ratioMm, closeTo(4000 / 35, 1e-6));
    expect(both.ratioMm, closeTo(4000 / 40, 1e-6));
  });

  test('a two-way panel keeps the a/35 to a/45 of 6-2-1-3-2', () {
    final t = panelThickness(
      shortSpanM: 4,
      longSpanM: 5, // ratio 1.25: two-way
      fyMpa: 400,
      shortContinuity: 0,
      longContinuity: 0,
    );
    expect(t.ratioMm, closeTo(4000 / 35, 1e-6));
  });
}
