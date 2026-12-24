// The equation table under every chart: the rows have to be the engine's own
// numbers, and the substitution has to come to the result printed beside it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_interaction.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_interaction.dart';
import 'package:astruct/equation_rows.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/wall_interaction.dart';

ColumnSectionInput _section({
  double depthMm = 500,
  double widthMm = 500,
  int faceBars = 3,
  int sideBars = 4,
}) => ColumnSectionInput(
  depthMm: depthMm,
  widthMm: widthMm,
  dPrimeMm: 45,
  faceBars: faceBars,
  sideBars: sideBars,
  barDiaMm: 16,
  fcu: 30,
  fy: 360,
);

void main() {
  group('the column rows', () {
    final curve = ColumnInteractionCurve.of(_section());
    final n = curve.axialCapacityKN * 0.85;
    final m = curve.momentCapacityAt(n) * 0.6;
    final rows = columnDiagramRows(curve: curve, mKNm: m, nKN: n);
    EquationRow row(String symbol) =>
        rows.firstWhere((r) => r.symbol == symbol);

    test('f_cd and f_yd are the reduction factors with the numbers in', () {
      expect(row('f_cd').result, (0.67 * 30 / 1.5).toStringAsFixed(2));
      expect(row('f_yd').result, (360 / 1.15).toStringAsFixed(1));
      expect(row('f_cd').unit, 'MPa');
    });

    test('the axial capacity row is the number the diagram closes on', () {
      expect(row('p_cap').result, curve.axialCapacityKN.toStringAsFixed(1));
      final closed =
          (0.35 * 30 * (500 * 500 - curve.section.steelAreaMm2) +
              0.67 * 360 * curve.section.steelAreaMm2) /
          1000;
      expect(curve.axialCapacityKN, closeTo(closed, 1e-9));
    });

    test('the steel row is the ring the section was built from', () {
      expect(row('A_s').result, curve.section.steelAreaMm2.toStringAsFixed(0));
      expect(curve.section.steelAreaMm2, closeTo(10 * math.pi * 64, 1e-9));
    });

    test('the section at the depth lands on the design axial', () {
      final c = double.parse(row('c').result);
      final axial = double.parse(row('N(c)').result);
      expect(axial, closeTo(n, 1));
      expect(c, greaterThan(0));
    });

    test('the page carries one moment capacity, and it is the chart’s', () {
      // One state, one number: the moment under the diagram is the diagram's
      // own read, and no second closed form is printed beside it.
      final moments = rows.where((r) => r.unit == 'kN·m').toList();
      expect(moments.map((r) => r.symbol), ['M_cap(N)']);
      expect(
        moments.single.result,
        curve.momentCapacityAt(n).toStringAsFixed(1),
      );
    });

    test('the depth solved for is the one that carries the axial', () {
      // Not clamped to h: past the depth the block is full, and the depth that
      // carries the axial sits a little beyond it. What matters is that the
      // section really is at that axial there.
      final c = double.parse(row('c').result);
      final axial = double.parse(row('N(c)').result);
      expect(c, greaterThan(0));
      expect(axial, closeTo(n, 1));
    });

    test('both measures are printed and the moment one is the ratio', () {
      expect(row('u_N').result, (n / curve.axialCapacityKN).toStringAsFixed(3));
      expect(
        row('u_M').result,
        (m / curve.momentCapacityAt(n)).toStringAsFixed(3),
      );
    });

    test('a point past the axial capacity prints no division by zero', () {
      final over = columnDiagramRows(
        curve: curve,
        mKNm: 10,
        nKN: curve.axialCapacityKN * 1.2,
      );
      final uM = over.firstWhere((r) => r.symbol == 'u_M');
      expect(uM.result, anyOf('-', isNot(contains('Infinity'))));
      expect(uM.substitution, isNot(contains('Infinity')));
    });

    test('a ring under the code floor is its own failure, not a pass', () {
      final limit = SteelLimit(pct: 0.48, maxPct: 4, type: ColumnType.interior);
      expect(limit.under, isTrue);
      expect(limit.over, isFalse);
      expect(limit.minSentence, contains('0.80%'));
      expect(limit.minSentence, contains('6-4-7(a)'));
      final row = steelMinimumRow(
        steelPct: limit.pct,
        minPct: limit.minPct,
        grossAreaMm2: 500 * 500,
      );
      expect(row.result, 'UNDER-MINIMUM');
      expect(row.substitution, contains('2000'));
      expect(row.source, contains('p.6-55'));
      expect(row.substitution, contains('0.48'));
      // The same row for a ring the code allows says so instead.
      final ok = steelMinimumRow(
        steelPct: 1.2,
        minPct: 0.6,
        grossAreaMm2: 500 * 500,
      );
      expect(ok.result, 'above the floor');
    });

    test('the steel ceiling row carries the clause and the page', () {
      final r = steelCeilingRow(steelPct: 7.72, maxPct: 4);
      expect(r.source, contains('6-4-7-b'));
      expect(r.source, contains('p.6-55'));
      expect(r.substitution, contains('7.72'));
    });
  });

  group('the beam rows', () {
    final flexure = BeamFlexureCurve(
      widthMm: 250,
      depthMm: 457,
      grossDepthMm: 500,
      fcu: 30,
      fy: 360,
      asMinMm2: 200,
      flangeWidthMm: 650,
    );
    final point = BeamPoint(
      asMm2: 515,
      momentKNm: flexure.momentKNm(515),
      demandKNm: 61.3,
      inRange: true,
    );
    final rows = beamFlexureRows(curve: flexure, point: point);
    EquationRow row(String s) => rows.firstWhere((r) => r.symbol == s);

    test('x is the block the steel needs, and M_u is the engine relation', () {
      final x = 515 * flexure.fyd / (flexure.fcd * 650);
      expect(row('x').result, x.toStringAsFixed(1));
      expect(row('M_u').result, flexure.momentKNm(515).toStringAsFixed(1));
      expect(
        flexure.momentKNm(515),
        closeTo(flexure.fcd * 650 * x * (457 - x / 2) / 1e6, 1e-9),
      );
    });

    test('the two steel limits are the engine’s own', () {
      expect(row('A_s,min').result, flexure.asMinMm2.toStringAsFixed(0));
      expect(row('A_s,max').result, flexure.fullSteelMm2.toStringAsFixed(0));
    });

    test('the demand ratio is the demand over the moment carried', () {
      expect(
        row('u_M').result,
        (61.3 / flexure.momentKNm(515)).toStringAsFixed(3),
      );
    });
  });

  group('the shear rows', () {
    BeamShearCurve shear({required double qcu}) => BeamShearCurve(
      widthMm: 250,
      depthMm: 457,
      fcu: 30,
      fys: 240,
      stirrupLegs: 2,
      stirrupBarMm: 8,
      qcuMPa: qcu,
      qUmaxMPa: math.min(0.70 * math.sqrt(30 / 1.5), 4.4),
    );

    test('the concrete line and the ceiling are b d times the stress', () {
      final c = shear(qcu: 0.16 * math.sqrt(30 / 1.5));
      final rows = beamShearRows(curve: c, demandKN: 120, spacingMm: 200);
      EquationRow row(String s) => rows.firstWhere((r) => r.symbol == s);
      expect(row('V_c').result, c.concreteKN.toStringAsFixed(1));
      expect(c.concreteKN, closeTo(c.qcuMPa * 250 * 457 / 1000, 1e-9));
      expect(row('V_umax').result, c.ceilingKN.toStringAsFixed(1));
      expect(c.ceilingKN, closeTo(c.qUmaxMPa * 250 * 457 / 1000, 1e-9));
      expect(row('V').result, c.capacityKN(200).toStringAsFixed(1));
      // The demand stress is the one the engine checked, Q/(b d).
      expect(row('q_u').result, (120 * 1000 / (250 * 457)).toStringAsFixed(3));
    });

    test('the q_cu equation printed is the one the engine applied', () {
      final sq = math.sqrt(30 / 1.5);
      final before = beamShearRows(
        curve: shear(qcu: 0.16 * sq),
        demandKN: 100,
        spacingMm: 200,
      ).firstWhere((r) => r.symbol == 'q_cu');
      expect(before.equation, contains('0.16'));
      final after = beamShearRows(
        curve: shear(qcu: 0.12 * sq),
        demandKN: 100,
        spacingMm: 200,
      ).firstWhere((r) => r.symbol == 'q_cu');
      expect(after.equation, contains('0.12'));
    });
  });

  group('the wall rows', () {
    const wall = WallInput(
      id: 'W1',
      t: 250,
      length: 4000,
      height: 3000,
      rhoPct: 0.6,
      puKn: 900,
      m2Knm: 320,
      k: 1,
    );
    const config = WallConfig(
      fcu: 30,
      fy: 360,
      fcd: 13.4,
      dc: 16,
      dcs: 8,
      ka: 0.8,
      cbd: 1,
      cover: 25,
    );
    final interaction = WallInteraction.of(wall, config);
    final design = designWall(wall, config);
    final rows = wallDiagramRows(
      wall: wall,
      config: config,
      interaction: interaction,
      design: design,
    );

    test('Eq 6-56 is printed with the wall’s own area and k', () {
      final capacity = rows.firstWhere((r) => r.symbol == 'P_u (6-56)');
      expect(capacity.result, design.capacityKn!.toStringAsFixed(1));
      final kFactor = 1 - math.pow(1 * 3000 / (32 * 250), 2).toDouble();
      expect(
        design.capacityKn,
        closeTo(0.8 * 0.35 * 30 * 250 * 4000 * kFactor / 1000, 1e-6),
      );
      expect(capacity.source, contains('6-56'));
      expect(capacity.source, contains('p.6-61'));
    });

    test('the wall page also carries the diagram rows', () {
      expect(rows.any((r) => r.symbol == 'M_cap(N)'), isTrue);
      expect(rows.any((r) => r.symbol == 'u_N'), isTrue);
    });
  });

  group('the printable table', () {
    final rows = columnDiagramRows(
      curve: ColumnInteractionCurve.of(_section()),
      mKNm: 50,
      nKN: 1500,
    );

    test('six columns, in the exporter’s order', () {
      final table = equationTable(rows);
      expect(table.length, rows.length);
      expect(table.first.keys.toList(), [
        'symbol',
        'equation',
        'substitution',
        'result',
        'unit',
        'source',
      ]);
    });

    test('every row says where it comes from', () {
      for (final r in rows) {
        expect(r.source.trim(), isNotEmpty);
        expect(r.result.trim(), isNotEmpty);
        // A ratio has no unit; everything else has to name one.
        expect(r.unit.trim().isNotEmpty || r.symbol.startsWith('u_'), isTrue);
        expect(r.equation.trim(), isNotEmpty);
        expect(r.substitution.trim(), isNotEmpty);
      }
    });

    test('no row prints an infinity or a NaN', () {
      for (final r in rows) {
        expect(r.line, isNot(contains('Infinity')));
        expect(r.line, isNot(contains('NaN')));
      }
    });

    test('the CSV has a header and one line per row', () {
      final csv = equationTableCsv(rows);
      final lines = csv.split('\n');
      expect(lines.first, 'symbol,equation,substitution,result,unit,source');
      expect(lines.length, rows.length + 1);
    });
  });
}
