// Every element the app designs has a bar schedule, and every row of it either
// carries a number the element's own engine produced or says in words why it
// has none. These tests hold that line: no row may be counted from a typed
// number, and no row may be quietly missing.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/slab_two_way.dart';

TwoWayDesign _panel() => designTwoWaySolid(
  shortSpan: 5.0,
  longSpan: 6.0,
  wuKnm2: 12.85,
  wDeadKnm2: 6.4,
  wLiveKnm2: 2.0,
  fcu: 30,
  fy: 400,
  coverMm: 20,
  barMm: 10,
  shortContinuity: 1,
  longContinuity: 1,
  thicknessOverrideMm: 140,
);

/// The rule every row in the set obeys: a number, or a reason.
void expectRowIsHonest(BarScheduleRow r) {
  expect(r.mark.isNotEmpty, isTrue, reason: 'a row needs a mark');
  if (r.counted) {
    expect(r.diameterMm, greaterThan(0), reason: '${r.mark} diameter');
    expect(r.count, greaterThan(0), reason: '${r.mark} count');
    expect(r.cutMm, greaterThan(0), reason: '${r.mark} cut length');
    expect(r.cannotCount, isEmpty);
  } else {
    expect(
      r.cannotCount.trim(),
      isNotEmpty,
      reason: '${r.mark} prints no number, so it has to say why',
    );
    expect(r.weightKg, 0);
  }
}

void main() {
  test('the slab panel keeps its four marks, prefixed by the element', () {
    final s = slabElementSchedule(_panel(), code: 'S1');
    expect(s.rows.map((r) => r.mark).toList(), [
      'S1-B1',
      'S1-B2',
      'S1-B3',
      'S1-B4',
    ]);
    expect(s.rows.map((r) => r.count).toList(), [35, 98, 23, 68]);
    expect(s.rows[0].cutMm, 5750);
    expect(s.rows[0].shape, ScheduleShape.hookedBoth);
    expect(s.rows[1].shape, ScheduleShape.hookedOne);
    expect(s.rows[0].barLabel, 'Ø10@175');
    for (final r in s.rows) {
      expectRowIsHonest(r);
    }
  });

  test('a beam span carries its design\'s bottom, top and links', () {
    final model = BuildingModel();
    final line = model.beamLines.first;
    final design = designBeamLineWithLoads(model, line);
    final set = beamElementSchedules(model, line, design);

    expect(set.length, line.beams.length);
    final first = set.first;
    expect(first.code, '${line.name}-1');
    expect(first.rows.map((r) => r.mark).toList(), [
      '${line.name}-1-B1',
      '${line.name}-1-T1',
      '${line.name}-1-S1',
    ]);

    final bottom = first.rows[0];
    expect(bottom.count, greaterThan(0));
    expect(bottom.cutMm, closeTo(line.beams.first.spanM * 1000, 1e-9));

    final links = first.rows[2];
    expect(links.shape, ScheduleShape.closedLink);
    expect(
      links.count,
      (line.beams.first.spanM * 1000 / design.design.stirrupSpacingMm).ceil() +
          1,
    );
    for (final r in first.rows) {
      expectRowIsHonest(r);
    }
  });

  test('a column group is counted from the group, per column', () {
    final g = convergeColumns(BuildingModel()).design.groups.first;
    final s = columnElementSchedule(g);
    final main = s.rows[0];
    final links = s.rows[1];
    expect(main.count, g.barCount);
    expect(main.diameterMm, g.barDiaMm);
    expect(
      main.cutMm,
      closeTo((g.groupHeightM + columnLapMm / 1000) * 1000, 1e-9),
    );
    expect(links.count, g.stirrupCount);
    expect(links.cutMm, closeTo(g.stirrupLengthM * 1000, 1e-9));
    for (final r in s.rows) {
      expectRowIsHonest(r);
    }
  });

  test('a footing is counted from its own two directions and its dowels', () {
    final design = workbookFootings();
    final f = design.results.first;
    final s = footingElementSchedule(design.config, f);
    expect(s.rows[0].count, f.barsB);
    expect(s.rows[1].count, f.barsL);
    expect(s.rows[2].count, f.dowelCount);
    expect(s.rows[0].cutMm, closeTo(f.barLengthB * 1000, 1e-9));
    for (final r in s.rows) {
      expectRowIsHonest(r);
    }
  });

  test(
    'the pile cap counts its bottom bars and says the top mesh has no count',
    () {
      final input = PileCapInput.sample();
      final r = designPileCap(input);
      final s = pileCapElementSchedule(input, r);
      expect(s.rows[0].count, r.barCount);
      expect(s.rows[1].counted, isFalse);
      expect(s.rows[1].cannotCount, contains('top mesh'));
      for (final row in s.rows) {
        expectRowIsHonest(row);
      }
    },
  );

  test('the combined footing says it has no engine of ours', () {
    final s = combinedFootingElementSchedule();
    expect(s.rows.single.counted, isFalse);
    expect(s.rows.single.cannotCount, contains('no combined-footing engine'));
    expectRowIsHonest(s.rows.single);
  });

  test('every element that has a design has a schedule with numbers in it', () {
    final model = BuildingModel();
    final set = <ElementSchedule>[
      slabElementSchedule(_panel(), code: 'S1'),
      ...beamElementSchedules(
        model,
        model.beamLines.first,
        designBeamLineWithLoads(model, model.beamLines.first),
      ),
      columnElementSchedule(convergeColumns(model).design.groups.first),
      footingElementSchedule(
        workbookFootings().config,
        workbookFootings().results.first,
      ),
      pileCapElementSchedule(
        PileCapInput.sample(),
        designPileCap(PileCapInput.sample()),
      ),
    ];
    for (final s in set) {
      expect(
        s.countedRows,
        greaterThan(0),
        reason: '${s.code} counted nothing',
      );
      expect(s.totalKg, greaterThan(0), reason: '${s.code} weighs nothing');
    }
  });
}
