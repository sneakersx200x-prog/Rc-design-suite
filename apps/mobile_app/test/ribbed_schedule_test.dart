import 'package:astruct/bar_schedules.dart';
import 'package:astruct/ribbed_slab.dart';
import 'package:flutter_test/flutter_test.dart';

// One ribbed panel's schedule, from the design's own numbers.
//
// The design carries its spans, its bar and cover, and its own `missing` line;
// the schedule prints them rather than reaching outside the design or dropping
// the gap.

RibbedPanelDesign _design({bool oneWay = false, double live = 3}) =>
    ribbedPanelDesign(
      dimensions: const RibbedDimensions(
        kind: RibbedKind.ribbed,
        ribSpacingMm: 500,
        ribWidthMm: 120,
        toppingMm: 70,
        depthMm: 300,
      ),
      shortSpanM: 5,
      longSpanM: 7,
      wuKnm2: 12,
      liveLoadKnm2: live,
      flangeComplete: true,
      toppingMm: 70,
      coverMm: 25,
      barMm: 12,
      fcu: 30,
      fy: 400,
      oneWay: oneWay,
    );

void main() {
  test('a designed panel prints three rows from the design', () {
    final d = _design();
    expect(d.refused, isFalse, reason: 'the case under test is a design');
    final s = ribbedElementSchedule(d, code: 'RB1');
    expect(s.kind, 'Hollow block slab');
    expect(s.rows.length, 3);

    // Ribs across the 7 m span at a 620 mm pitch: 11 ribs, floored, plus one.
    final rib = s.rows[0];
    expect(rib.mark, 'RB1-B1');
    expect(rib.counted, isTrue);
    final pitch = d.dimensions.ribWidthMm + d.dimensions.ribSpacingMm;
    final ribs = ((d.longSpanM * 1000) / pitch).floor() + 1;
    expect(rib.count % ribs, 0, reason: 'every rib carries the same bars');

    // The mesh parallel to the ribs: three 6 mm bars a metre across 7 m.
    final mesh = s.rows[1];
    expect(mesh.mark, 'RB1-S1');
    expect(mesh.count, (3 * d.longSpanM).ceil());
    expect(mesh.diameterMm, 6);

    // The topping between the ribs.
    expect(s.rows[2].mark, 'RB1-T1');
    expect(s.rows[2].counted, isTrue);

    // The gap the design names is printed, not dropped.
    expect(
      s.notes.join(' '),
      contains('perpendicular to the ribs'),
      reason:
          'the 6-1 distribution steel the app does not read is on the sheet',
    );
  });
}
