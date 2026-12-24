// The chain has to close: rows to element, elements to the building.
//
// A schedule whose rows do not add to its own element total, or whose elements do
// not add to the set's total, is a set of numbers standing beside each other
// rather than a quantity. These checks are exact: the row weights are the same
// doubles the element total is made of, so there is no rounding to allow for.
//
// The second half is the rule that a schedule must match the element's own steel:
// where an engine carries its own count - the bars in a column group, the links,
// the crossties, the footing's two directions and its dowels - the row that
// prints that steel must carry the same count and the same diameter. A row that
// disagrees with its own engine is a wrong schedule, not a different opinion.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/bar_schedules_screen.dart';

import 'schedule_materials_fixture.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/footing_engine.dart';

void main() {
  setUp(projectWithMaterials);

  test('every element is the sum of its rows, and the set is the sum of its elements', () {
    final elements = scheduleElementsForTest();
    expect(elements, isNotEmpty);
    var building = 0.0;
    for (final e in elements) {
      // The total is the sum of the weights the rows PRINT, not of the unrounded
      // ones: a reader adding the column by eye lands on the page's own number.
      final printed = e.rows.fold<double>(
        0,
        (a, r) => a + double.parse(r.weightKg.toStringAsFixed(1)),
      );
      expect(
        printed,
        closeTo(e.totalKg, 1e-9),
        reason: '${e.code}: printed rows vs total',
      );
      building += e.totalKg;
    }
    expect(building, greaterThan(0));
  });

  test('a column row carries the engine\'s own count, diameter and length', () {
    final groups = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design.groups;
    expect(groups, isNotEmpty);
    for (final g in groups.take(6)) {
      final s = columnElementSchedule(g, fcu: 30, fy: 400, nominalMaxAggMm: 20);
      final main = s.rows.firstWhere((r) => r.mark.endsWith('-M'));
      expect(main.count, g.barCount, reason: '${g.code} main count');
      expect(main.diameterMm, g.barDiaMm, reason: '${g.code} main diameter');
      final links = s.rows.firstWhere((r) => r.mark.endsWith('-S'));
      expect(links.count, g.stirrupCount, reason: '${g.code} link count');
      expect(links.cutMm, closeTo(g.stirrupLengthM * 1000, 1e-9));
      final bend = s.rows.firstWhere((r) => r.mark.endsWith('-SB'));
      expect(bend.count, g.stirrupCount, reason: '${g.code} bend count');
    }
  });

  test('the footing rows add up to the engine\'s own counts', () {
    // The sample's config: a footing is designed on the soil pressure, the two
    // grades and the dead/live split, and none of the three is a default.
    final design = footingsForModel(
      BuildingModel(),
      config: sampleFootingsConfig,
    );
    expect(design.results, isNotEmpty);
    for (final f in design.results.take(4)) {
      final s = footingElementSchedule(
        design.config,
        f,
        nominalMaxAggMm: 20,
      );
      // The rows that carry the B direction: the edges and the band. Their sum
      // is the engine's own count, and a band that covers the whole width
      // leaves no edge row at all - a row printed with 0 reads as a missing
      // bar. The band asked for 18 out of 17 before this was fixed.
      final bRows = s.rows.where(
        (r) => r.mark == '${f.code}-B' || r.mark == '${f.code}-Bm',
      );
      final lRows = s.rows.where(
        (r) => r.mark == '${f.code}-L' || r.mark == '${f.code}-Lm',
      );
      expect(
        bRows.fold<int>(0, (a, r) => a + r.count),
        f.barsB,
        reason: '${f.code} B direction',
      );
      expect(
        lRows.fold<int>(0, (a, r) => a + r.count),
        f.barsL,
        reason: '${f.code} L direction',
      );
      for (final r in s.rows) {
        expect(r.count, greaterThan(0), reason: '${f.code} ${r.mark}');
      }
      expect(bRows.first.diameterMm, f.footingBarMm);
    }
  });

  test('no element prints a weight from a count of zero', () {
    for (final e in scheduleElementsForTest()) {
      for (final r in e.rows) {
        if (r.count == 0) {
          expect(
            r.weightKg,
            0,
            reason: '${r.mark} has no count but carries weight',
          );
        }
      }
    }
  });
}
