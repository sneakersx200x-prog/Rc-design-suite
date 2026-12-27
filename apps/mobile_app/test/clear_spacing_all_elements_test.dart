// Clause 7-3-3-1 item ب for every element, not for the beam alone: the rule as
// the printed page carries it, a slab, a column and a footing that pass, a
// column that only pours in two layers, and an element that fails and says why.
//
// The rule is read on printed p.7-6 (PDF 311) and p.7-7 (PDF 312) of the 2025
// copy: b = max(phi, phi-e, 1.5 x the nominal maximum aggregate). There is no
// flat 25 mm in 7-3-3 - not in 7-3-3-1, not in 7-3-3-2, not in 7-3-4 - and the
// test at the top of this file is what holds that reading.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/clear_spacing.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/slab_two_way.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);

  group('the rule on printed 7-6', () {
    test(
      'is max(phi, 1.5 D), and a 16 mm bar at a 20 mm aggregate needs 30',
      () {
        final c = ClearSpacingCheck(clearMm: 30, barMm: 16, aggregateMm: 20);
        expect(c.requirement.requiredMm, 30);
        expect(c.pass, isTrue);
        expect(c.line, contains('PASS'));
      },
    );

    test('29.9 mm clear is a FAIL that prints both numbers', () {
      final c = ClearSpacingCheck(clearMm: 29.9, barMm: 16, aggregateMm: 20);
      expect(c.pass, isFalse);
      expect(c.line, contains('FAIL'));
      expect(c.line, contains('29.9'));
      expect(c.line, contains('30'));
    });

    test(
      'there is no 25 mm floor: a 10 mm bar at a 10 mm aggregate needs 15',
      () {
        final c = ClearSpacingCheck(clearMm: 20, barMm: 10, aggregateMm: 10);
        expect(c.requirement.requiredMm, 15);
        expect(
          c.pass,
          isTrue,
          reason: 'a 25 mm floor would fail this row, and 7-3-3 prints none',
        );
      },
    );

    test(
      'a column face of n bars leaves (face - 2 cover - 2 link - n phi)/(n-1)',
      () {
        expect(
          rowClearMm(widthMm: 300, coverMm: 25, linkMm: 8, diaMm: 16, bars: 4),
          closeTo((300 - 2 * 25 - 2 * 8 - 4 * 16) / 3, 1e-9),
        );
      },
    );

    test('a mesh at 150 mm centres of 10 mm bars leaves 140 mm', () {
      expect(meshClearMm(spacingMm: 150, diaMm: 10), 140);
    });
  });

  group('slab', () {
    TwoWayDesign panel() => designTwoWaySolid(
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

    test('passes at the project aggregate, and says so with the numbers', () {
      final s = slabElementSchedule(panel(), code: 'S1', nominalMaxAggMm: 20);
      expect(s.notes.first, contains('PASS'));
      expect(s.notes.first, contains('cl. 7-3-3-1'));
      expect(s.rows.any((r) => r.mark.endsWith('-SP')), isFalse);
    });

    test(
      'fails at an aggregate the mesh cannot take, and names the reason',
      () {
        final s = slabElementSchedule(
          panel(),
          code: 'S1',
          nominalMaxAggMm: 200,
        );
        final fail = s.rows.firstWhere((r) => r.mark == 'S1-SP');
        expect(fail.counted, isFalse);
        expect(fail.cannotCount, contains('FAIL'));
        expect(fail.cannotCount, contains('7-3-3-1'));
        expect(fail.cannotCount, contains('aggregate 200'));
      },
    );

    test(
      'a mesh move is a larger bar at the same area, with the d it leaves',
      () {
        final moves = meshMoves(
          asPerMetreMm2: 600,
          thicknessMm: 140,
          coverMm: 20,
          aggregateMm: 60,
          ladder: const [10, 12, 16, 20, 25, 32],
          fromBarMm: 10,
        );
        expect(moves, isNotEmpty);
        expect(moves.first.barMm, greaterThan(10));
        expect(moves.first.effectiveDepthMm, lessThan(120));
        expect(moves.first.line, contains('mm clear'));
      },
    );
  });

  group('column', () {
    ColumnGroupResult first() => convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design.groups.first;

    test('passes on the model\'s own columns at the project aggregate', () {
      final g = first();
      final s = columnElementSchedule(g, fcu: 30, fy: 400, nominalMaxAggMm: 20);
      expect(s.rows.any((r) => r.mark.endsWith('-SP')), isFalse);
      expect(s.notes.first, contains('PASS'));
    });

    test('fails at an aggregate the face cannot take', () {
      final g = first();
      final s = columnElementSchedule(
        g,
        fcu: 30,
        fy: 400,
        nominalMaxAggMm: 200,
      );
      final fail = s.rows.firstWhere((r) => r.mark == '${g.code}-SP');
      expect(fail.cannotCount, contains('FAIL'));
      expect(fail.cannotCount, contains('7-3-3-1'));
    });

    test('a face that needs two layers gets a two-layer move, and d falls', () {
      final moves = faceMoves(
        asTotalMm2: 12000,
        faceMm: 250,
        sectionMm: 250,
        coverMm: 25,
        linkMm: 8,
        aggregateMm: 20,
        ladder: const [16, 20, 25, 32],
        fromBarMm: 16,
      );
      expect(moves, isNotEmpty);
      expect(moves.map((m) => m.layers), contains(2));
      final two = moves.firstWhere((m) => m.layers == 2);
      final one = moves.where((m) => m.layers == 1);
      for (final m in one) {
        expect(
          two.effectiveDepthMm,
          lessThan(m.effectiveDepthMm),
          reason: 'the second layer is a shallower section, not the same one',
        );
      }
    });
  });

  group('footing', () {
    test('passes on the model\'s own footings at the project aggregate', () {
      final design = footingsForModel(
        BuildingModel(),
        config: sampleFootingsConfig,
      );
      final s = footingElementSchedule(
        design.config,
        design.results.first,
        nominalMaxAggMm: 20,
      );
      expect(s.rows.any((r) => r.mark.endsWith('-SP')), isFalse);
      expect(s.notes.first, contains('PASS'));
    });

    test('fails at an aggregate the mesh cannot take, and says why', () {
      final design = footingsForModel(
        BuildingModel(),
        config: sampleFootingsConfig,
      );
      final f = design.results.first;
      final s = footingElementSchedule(design.config, f, nominalMaxAggMm: 200);
      final fail = s.rows.firstWhere((r) => r.mark == '${f.code}-SP');
      expect(fail.cannotCount, contains('FAIL'));
      expect(fail.cannotCount, contains('the footing'));
    });
  });

  test('a project with no aggregate size gets a row that names it', () {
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
    final s = slabElementSchedule(d, code: 'S1');
    expect(s.gap, GapKind.noProjectInput);
    expect(s.rows.single.counted, isFalse);
    expect(s.rows.single.cannotCount, contains('aggregate size'));
  });
}
