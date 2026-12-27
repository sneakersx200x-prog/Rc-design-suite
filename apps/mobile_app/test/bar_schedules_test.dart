// Every element the app designs has a bar schedule, and every row of it either
// carries a number the element's own engine produced or says in words why it
// has none. These tests hold that line: no row may be counted from a typed
// number, and no row may be quietly missing.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/wall_engine.dart';

import 'pile_cap_fixture.dart';

import 'schedule_materials_fixture.dart';

import 'wall_fixture.dart';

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
)!;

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
  // The project's grades and loads: a schedule with no grades prints no steel,
  // which is the refusal working, so a test that wants rows supplies them.
  setUp(projectWithMaterials);

  test('the slab panel keeps its four marks, prefixed by the element', () {
    final s = slabElementSchedule(_panel(), code: 'S1', nominalMaxAggMm: 20);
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
    final design = designBeamLineWithLoads(model, line, fcu: 30, fy: 420)!;
    final set = beamElementSchedules(model, line, design, nominalMaxAggMm: 20);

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
    final g = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design.groups.first;
    final s = columnElementSchedule(g, fcu: 30, fy: 400, nominalMaxAggMm: 20);
    final main = s.rows[0];
    final links = s.rows[1];
    expect(main.count, g.barCount);
    expect(main.diameterMm, g.barDiaMm);
    // The main bar is the column's height: the splice is its own row now, and it
    // is counted twice a bar because a column cast storey by storey has two
    // joints. Folding the lap into the main cut would count it once, in a place
    // where the reader cannot see which of the two it is.
    expect(main.cutMm, closeTo(g.groupHeightM * 1000, 1e-9));
    final splice = s.rows.firstWhere((r) => r.mark.endsWith('-LP'));
    expect(
      splice.cutMm,
      closeTo(2 * columnSpliceMm(g.barDiaMm, fcu: 30, fy: 400)!, 1e-9),
    );
    expect(splice.count, g.barCount);
    expect(links.count, g.stirrupCount);
    expect(links.cutMm, closeTo(g.stirrupLengthM * 1000, 1e-9));
    for (final r in s.rows) {
      expectRowIsHonest(r);
    }
  });

  test('a footing is counted from its own two directions and its dowels', () {
    final design = sampleFootings();
    final f = design.results.first;
    final s = footingElementSchedule(design.config, f, nominalMaxAggMm: 20);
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
      final input = samplePileCapInput();
      final r = designPileCap(input)!;
      final s = pileCapElementSchedule(input, r);
      expect(s.rows[0].count, r.barCount);
      expect(s.rows[1].counted, isFalse);
      expect(s.rows[1].cannotCount, contains('top mesh'));
      for (final row in s.rows) {
        expectRowIsHonest(row);
      }
    },
  );

  test('the combined footing is counted from its own engine', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    final s = combinedFootingElementSchedule(d);
    expect(s.rows[0].count, d.barsLongitudinal);
    expect(s.rows[0].spacingMm, d.barSpacingMm);
    expect(s.rows[0].cutMm, closeTo(d.lengthMm - 2 * d.i.coverMm, 1e-9));
    expect(s.rows[1].count, d.barsTop);
    // The transverse steel is an area per metre with no bar call: the row says so.
    expect(s.rows[2].counted, isFalse);
    expect(s.rows[2].cannotCount, contains('transverse'));
    for (final row in s.rows) {
      expectRowIsHonest(row);
    }
  });

  test(
    'a one-way panel is counted from its own steel and the slab chooser',
    () {
      final r = designOneWayPanel(
        spanM: 3.0,
        otherSpanM: 7.0,
        wu: 12.85,
        fcu: 30,
        fy: 400,
        thickness: 140,
        cover: 20,
        barDiameter: 10,
        continuity: 1,
      );
      final s = oneWayPanelSchedule(
        r,
        shortSpan: 3.0,
        longSpan: 7.0,
        code: 'S9',
      );
      final bottom = s.rows.first;
      expect(bottom.mark, 'S9-B1');
      expect(bottom.count, (7000 / bottom.spacingMm).floor() + 1);
      expect(bottom.cutMm, greaterThan(3000));
      for (final row in s.rows) {
        expectRowIsHonest(row);
      }
    },
  );

  test('a wall bar is chosen from the engine\'s steel each face', () {
    final w = designWalls(const [
      WallInput(
        id: 'W1',
        t: 200,
        length: 3000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 0.6,
        puKn: 800,
        m2Knm: 120,
        m1Knm: 60,
        k: 0.8,
      ),
    ], demoWallConfig).single;
    final s = wallElementSchedule(w);
    expect(s.code, 'W1');
    // The wall's row is counted: the chooser turns the engine's steel each face
    // into a bar call, where it used to carry the area alone and no bar.
    final row = s.rows.single;
    expect(row.counted, isTrue);
    expect(row.role, contains('each face'));
    expect(row.rule, contains('chooser'));
    expectRowIsHonest(row);
  });

  test('every element that has a design has a schedule with numbers in it', () {
    final model = BuildingModel();
    final set = <ElementSchedule>[
      slabElementSchedule(_panel(), code: 'S1', nominalMaxAggMm: 20),
      ...beamElementSchedules(
        model,
        model.beamLines.first,
        designBeamLineWithLoads(
          model,
          model.beamLines.first,
          fcu: 30,
          fy: 420,
        )!,
        nominalMaxAggMm: 20,
      ),
      columnElementSchedule(
        convergeColumns(
          model,
          config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
        ).design.groups.first,
        nominalMaxAggMm: 20,
      ),
      footingElementSchedule(
        sampleFootings().config,
        sampleFootings().results.first,
        nominalMaxAggMm: 20,
      ),
      pileCapElementSchedule(
        samplePileCapInput(),
        designPileCap(samplePileCapInput())!,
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
