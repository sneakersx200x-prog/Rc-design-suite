// A count is only worth printing if it is right. These three checks take a row
// from three different elements, recompute its count by hand from the design's
// own spacing and the member's own length, and fail if the page's number and the
// hand number differ. The arithmetic is printed so a reader can follow it.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/slab_two_way.dart';

import 'schedule_materials_fixture.dart';

void main() {
  // The project's grades: a beam with none has no design to count.
  setUp(projectWithMaterials);

  test('slab S1, bottom bar B1: bars across the long span at the design spacing', () {
    final d = designTwoWaySolid(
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
    final row = slabElementSchedule(
      d,
      code: 'S1',
      nominalMaxAggMm: 20,
    ).rows.first;
    final spacing = row.spacingMm;
    final spanMm = d.longSpan * 1000;
    final hand = (spanMm / spacing).floor() + 1;
    // ignore: avoid_print
    print(
      'SLAB  ${row.mark}: design spacing ${spacing.toStringAsFixed(0)} mm, '
      'long span ${spanMm.toStringAsFixed(0)} mm, '
      'floor(${spanMm.toStringAsFixed(0)}/${spacing.toStringAsFixed(0)}) + 1 = $hand; '
      'page prints ${row.count}',
    );
    expect(row.count, hand);
  });

  test('beam X1-1, link S1: links along the span at the design spacing', () {
    final model = BuildingModel();
    final line = model.beamLines.first;
    final design = designBeamLineWithLoads(model, line)!;
    final row = beamElementSchedules(
      model,
      line,
      design,
      nominalMaxAggMm: 20,
    ).first.rows.last;
    final spacing = design.design.stirrupSpacingMm;
    final spanMm = line.beams.first.spanM * 1000;
    final perPosition = (design.design.stirrupLegs / 2).ceil();
    final hand = ((spanMm / spacing).ceil() + 1) * perPosition;
    // ignore: avoid_print
    print(
      'BEAM  ${row.mark}: design spacing ${spacing.toStringAsFixed(0)} mm, '
      'span ${spanMm.toStringAsFixed(0)} mm, '
      'ceil(${spanMm.toStringAsFixed(0)}/${spacing.toStringAsFixed(0)}) + 1 = '
      '${(spanMm / spacing).ceil() + 1} positions, x $perPosition link unit(s) per position '
      '(the design has ${design.design.stirrupLegs.toStringAsFixed(0)} branches) = $hand; '
      'page prints ${row.count}',
    );
    expect(row.count, hand);
  });

  test('footing F1, mesh B: bars across the footing at the design spacing', () {
    final design = sampleFootings();
    final f = design.results.first;
    final row = footingElementSchedule(
      design.config,
      f,
      nominalMaxAggMm: 20,
    ).rows.first;
    final hand =
        ((f.sizeLM * 1000 - 2 * design.config.coverMm) / f.spacingB).floor() +
        1;
    // ignore: avoid_print
    print(
      'FOOT  ${row.mark}: design spacing ${f.spacingB.toStringAsFixed(0)} mm, '
      'width ${(f.sizeLM * 1000).toStringAsFixed(0)} mm less two covers '
      '(${design.config.coverMm.toStringAsFixed(0)} mm), '
      'floor(${(f.sizeLM * 1000 - 2 * design.config.coverMm).toStringAsFixed(0)}/'
      '${f.spacingB.toStringAsFixed(0)}) + 1 = $hand; page prints ${row.count}',
    );
    expect(row.count, hand);
  });

  test('combined footing CF1, bottom B: bars across the width at the design spacing', () {
    final d = CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!;
    final row = combinedFootingElementSchedule(d).rows.first;
    final clear = d.i.widthMm - 2 * d.i.coverMm;
    final hand = (clear / d.barSpacingMm).floor() + 1;
    // ignore: avoid_print
    print(
      'CFoot ${row.mark}: design spacing ${d.barSpacingMm.toStringAsFixed(1)} mm, '
      'width ${d.i.widthMm.toStringAsFixed(0)} mm less two covers, '
      'floor(${clear.toStringAsFixed(0)}/${d.barSpacingMm.toStringAsFixed(1)}) + 1 = $hand; '
      'page prints ${row.count}',
    );
    expect(row.count, hand);
  });

  test('a four-branch web counts two link units per position', () {
    // A 6.00 m span at 100 kN/m is heavy enough that the width search lands on a
    // 400 mm web, which cl 4-2-2-1-6-b details with four branches.
    final result = ContinuousBeam([BeamSpan(lengthM: 6.0, wKnm: 100)]).solve();
    final design = designBeamLine(
      result,
      BeamDesignInputs(
        fcu: 30,
        fy: 400,
        widthMm: 250,
        flangeWidthMm: 650,
        maxDepthMm: 700,
      ),
    );
    expect(design.widthMm, 400);
    expect(design.stirrupLegs, 4);
    final model = BuildingModel();
    final line = BeamLine(
      name: 'H1',
      axis: 'heavy',
      beams: const [
        BeamNode(
          id: 'H1-1',
          axis: 'X',
          spanM: 6.0,
          tributaryWidthM: 3.0,
          lineLoadKNm: 100,
        ),
      ],
    );
    final schedule = beamElementSchedules(
      model,
      line,
      BeamLineDesign(
        design: design,
        result: result,
        inputs: BeamDesignInputs(
          fcu: 30,
          fy: 400,
          widthMm: 250,
          flangeWidthMm: 650,
          maxDepthMm: 700,
        ),
        designLoadKNm: 100,
        // The frame side of the same composition. Equal to the moment side
        // here because the fixture's slab share is zero: with no panel load
        // there is no P/Q difference to carry.
        frameLoadKNm: 100,
        // Not read here: the schedule counts marks and cuts. It is the design
        // moment over the load factor, so the row holds a service value below
        // the design one, as the field says.
        serviceMomentKNm: design.muKNm / 1.4,
        slabLoadKNm: 0,
        shearLoadKNm: 0,
        wallKNm: 0,
        selfWeightKNm: 0,
        // Nothing is redistributed in this fixture - there is no envelope and
        // no interior support - so the design moment and the elastic one are
        // the same number, which is what the design was made with.
        elasticMomentKNm: design.muKNm,
        redistributedMomentKNm: design.muKNm,
        elasticHoggingKNm: -design.hoggingKNm,
        redistributedHoggingKNm: -design.hoggingKNm,
        elasticSaggingKNm: design.saggingKNm,
        redistributedSaggingKNm: design.saggingKNm,
      ),
      nominalMaxAggMm: 20,
    ).first;
    final row = schedule.rows.last;
    final positions = (6000 / design.stirrupSpacingMm).ceil() + 1;
    // ignore: avoid_print
    print(
      '4-LEG H1-1-S1: width ${design.widthMm.toStringAsFixed(0)} mm, '
      '${design.stirrupLegs.toStringAsFixed(0)} branches at '
      '${design.stirrupSpacingMm.toStringAsFixed(0)} mm, '
      '$positions positions x 2 = ${positions * 2} link units; page prints ${row.count}',
    );
    expect(row.count, positions * 2);
  });

  test('a column with crossties prints them, and the two rows add up to the engine', () {
    // A section of twelve bars carries two crossties a position in the engine's
    // own rule, at 0.6 of a link's length. If the schedule left them out, its
    // weight would be the engine's over the factor and nothing would notice.
    final g = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design.groups.firstWhere((g) => g.barCount >= 12);
    final s = columnElementSchedule(g, fcu: 30, fy: 400, nominalMaxAggMm: 20);
    final links = s.rows.firstWhere((r) => r.mark.endsWith('-S'));
    final cross = s.rows.firstWhere((r) => r.mark.endsWith('-C'));
    final per = crosstiesPerPosition(g);
    expect(per, greaterThan(0));
    expect(cross.count, links.count * per);
    // ignore: avoid_print
    print(
      'CROSS ${g.code}: ${g.barCount} bars, $per crosstie(s) a position, '
      '${links.count} links + ${cross.count} crossties = ${links.weightKg + cross.weightKg} kg '
      'against the engine\'s stirrup steel ${g.stirrupSteelKg.toStringAsFixed(1)} kg',
    );
    // The rows carry steel the engine's length leaves out: the 10 d hooks on the
    // crossties and the quarter turn at every bend, on the links and on the
    // crossties. That steel is named here and added to the engine's figure, so
    // the test is an equation rather than an inequality that hides a drift.
    // The links already carry their own bend in the cut length; the crossties
    // are the rows that add the 10 d hooks and the quarter turns the engine's
    // 0.6-of-a-link figure leaves out.
    final chairsKg =
        (2 * hookBendMm(g.stirrupDiaMm) +
            2 * math.max(10 * g.stirrupDiaMm, 75)) *
        cross.count /
        1000 *
        barKgPerM(g.stirrupDiaMm);
    expect(
      links.weightKg + cross.weightKg,
      closeTo(g.stirrupSteelKg + chairsKg, 0.01),
    );
  });

  test('a web that widens in the search cannot leave a link cut for the old width', () {
    // The width search starts at 250 and climbs; the row must read the section
    // the design ended on, not the one it started from.
    final result = ContinuousBeam([BeamSpan(lengthM: 6.0, wKnm: 100)]).solve();
    final inputs = BeamDesignInputs(
      fcu: 30,
      fy: 400,
      widthMm: 250,
      flangeWidthMm: 650,
      maxDepthMm: 700,
    );
    final design = designBeamLine(result, inputs);
    final model = BuildingModel();
    final line = BeamLine(
      name: 'H1',
      axis: 'heavy',
      beams: const [
        BeamNode(
          id: 'H1-1',
          axis: 'X',
          spanM: 6.0,
          tributaryWidthM: 3.0,
          lineLoadKNm: 100,
        ),
      ],
    );
    final row = beamElementSchedules(
      model,
      line,
      BeamLineDesign(
        design: design,
        result: result,
        inputs: inputs,
        designLoadKNm: 100,
        frameLoadKNm: 100,
        // This test counts bar marks and cuts, and it never reads the service
        // moment. It is given the design moment over the load factor so the
        // row holds a service value below the design one, as the field says.
        serviceMomentKNm: design.muKNm / 1.4,
        slabLoadKNm: 0,
        shearLoadKNm: 0,
        wallKNm: 0,
        selfWeightKNm: 0,
        // As above: one span, nothing redistributed, so the design moment is
        // the elastic one.
        elasticMomentKNm: design.muKNm,
        redistributedMomentKNm: design.muKNm,
        elasticHoggingKNm: -design.hoggingKNm,
        redistributedHoggingKNm: -design.hoggingKNm,
        elasticSaggingKNm: design.saggingKNm,
        redistributedSaggingKNm: design.saggingKNm,
      ),
      nominalMaxAggMm: 20,
    ).first.rows.firstWhere((r) => r.mark.endsWith('-S1'));
    final onFinal = closedLinkCutMm(
      widthMm: design.widthMm,
      depthMm: design.depthMm,
      coverMm: 25,
      linkDiaMm: design.stirrupBarMm,
    );
    final onStart = closedLinkCutMm(
      widthMm: 250,
      depthMm: design.depthMm,
      coverMm: 25,
      linkDiaMm: design.stirrupBarMm,
    );
    // ignore: avoid_print
    print(
      'WIDTH ${row.mark}: design ends at ${design.widthMm.toStringAsFixed(0)} mm, '
      'cut ${row.cutMm.toStringAsFixed(0)} mm; the final section gives '
      '${onFinal.toStringAsFixed(0)}, the starting 250 would give '
      '${onStart.toStringAsFixed(0)}',
    );
    expect(row.cutMm, onFinal);
    expect(row.cutMm, isNot(onStart));
  });

  test('column C5-G1, links S: links over the group height at the two spacings', () {
    final model = BuildingModel();
    final g = convergeColumns(
      model,
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design.groups.firstWhere((g) => g.code == 'C5-G1');
    final row = columnElementSchedule(
      g,
      fcu: 30,
      fy: 400,
      nominalMaxAggMm: 20,
    ).rows.firstWhere((r) => r.mark.endsWith('-S'));
    // The engine's own rule, written out: the band is a whole number of storeys,
    // each carrying two confinement lengths at the end spacing and the rest at
    // the middle spacing.
    final storeys = (g.groupHeightM / model.storeyHeightM).round();
    final perStorey =
        2 * (g.confineLengthMm / g.stirrupEndMm).ceil() +
        math.max(
          0,
          ((g.groupHeightM * 1000 / storeys - 2 * g.confineLengthMm) /
                  g.stirrupMidMm)
              .ceil(),
        );
    final hand = storeys * perStorey + 1;
    // ignore: avoid_print
    print(
      'COL   ${row.mark}: height ${(g.groupHeightM * 1000).toStringAsFixed(0)} mm, '
      'confine ${g.confineLengthMm.toStringAsFixed(0)} mm, ends at '
      '${g.stirrupEndMm.toStringAsFixed(0)} mm, middle at ${g.stirrupMidMm.toStringAsFixed(0)} mm, '
      'per storey $perStorey, x $storeys + 1 = $hand; page prints ${row.count}',
    );
    expect(row.count, hand);
  });
}
