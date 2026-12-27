import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

// The columns card prints the joint moment and, under it, the design moment the
// steel and the capacity check are made against. Two numbers on one card is how
// this project has shipped a card printing one value while the design used
// another, so this file recomputes the design moment from the values printed
// beside it and fails if the card and the arithmetic part ways.

double _floor(double dimMm, double puKN) =>
    math.max(0.05 * dimMm, 20) * puKN / 1000;

/// The workbook's rows and the frame's rows both have to hold.
void main() {
  final designs = <String, ColumnsDesign>{
    'workbook rows': workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400)),
    'frame rows': modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ),
  };

  for (final entry in designs.entries) {
    group(entry.key, () {
      final design = entry.value;

      test(
        'the design moment never falls below the minimum-eccentricity floor',
        () {
          for (final g in design.groups) {
            expect(
              g.mdXKNm,
              greaterThanOrEqualTo(_floor(g.bMm, g.puKN) - 1e-6),
              reason: '${g.code} Md x against its own printed b and Pu',
            );
            expect(
              g.mdYKNm,
              greaterThanOrEqualTo(_floor(g.hMm, g.puKN) - 1e-6),
              reason: '${g.code} Md y against its own printed h and Pu',
            );
          }
        },
      );

      test(
        'the design moment never falls below the joint moment it carries',
        () {
          // The joint moment is shared between the two groups of a column: the
          // base group takes all of it, the group above takes half.
          final perLocation = <String, int>{};
          for (final g in design.groups) {
            final key = g.code.split('-').first;
            perLocation[key] = (perLocation[key] ?? 0) + 1;
          }
          for (final g in design.groups) {
            final key = g.code.split('-').first;
            final share = g.group == perLocation[key] ? 1.0 : 0.5;
            expect(
              g.mdXKNm,
              greaterThanOrEqualTo(share * g.mxKNm - 1e-6),
              reason: '${g.code} Md x against the joint moment it is built on',
            );
            expect(
              g.mdYKNm,
              greaterThanOrEqualTo(share * g.myKNm - 1e-6),
              reason: '${g.code} Md y against the joint moment it is built on',
            );
          }
        },
      );

      test('the bending utilisation is the one the design moment gives', () {
        // Recompute max(mEqX / mCapX, mEqY / mCapY) from the printed Md, Pu, b,
        // h and the two capacities, and hold the printed utilisation to it.
        const c = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
        for (final g in design.groups) {
          final dPrime = c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2;
          final depthX = g.bMm - 2 * dPrime;
          final depthY = g.hMm - 2 * dPrime;
          final beta = math.min(
            0.8,
            math.max(0.6, 0.9 - g.puKN * 1000 / (g.bMm * g.hMm * c.fcu!) / 2),
          );
          final majorX = g.mdXKNm / depthX > g.mdYKNm / depthY;
          final mEqX = majorX
              ? g.mdXKNm + beta * depthX / depthY * g.mdYKNm
              : g.mdXKNm;
          final mEqY = majorX
              ? g.mdYKNm
              : g.mdYKNm + beta * depthY / depthX * g.mdXKNm;
          final util = math.max(
            mEqX / math.max(g.mCapXKNm, 0.001),
            mEqY / math.max(g.mCapYKNm, 0.001),
          );
          expect(
            g.bendingUtil,
            closeTo(util, 1e-6),
            reason:
                '${g.code} bending utilisation recomputed from its own card',
          );
        }
      });

      test('the utilisation is not the one the joint moment alone would give', () {
        // At least one group where the floor governs must read differently from
        // the joint moment's own utilisation, or the design moment is on the card
        // but not in the design.
        const c = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
        var differs = 0;
        for (final g in design.groups) {
          final dPrime = c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2;
          final depthX = g.bMm - 2 * dPrime;
          final depthY = g.hMm - 2 * dPrime;
          final beta = math.min(
            0.8,
            math.max(0.6, 0.9 - g.puKN * 1000 / (g.bMm * g.hMm * c.fcu!) / 2),
          );
          final perLocation = <String, int>{};
          for (final r in design.groups) {
            final key = r.code.split('-').first;
            perLocation[key] = (perLocation[key] ?? 0) + 1;
          }
          final share = g.group == perLocation[g.code.split('-').first]
              ? 1.0
              : 0.5;
          final jx = share * g.mxKNm;
          final jy = share * g.myKNm;
          final majorX = jx / depthX > jy / depthY;
          final jEqX = majorX ? jx + beta * depthX / depthY * jy : jx;
          final jEqY = majorX ? jy : jy + beta * depthY / depthX * jx;
          final jointUtil = math.max(
            jEqX / math.max(g.mCapXKNm, 0.001),
            jEqY / math.max(g.mCapYKNm, 0.001),
          );
          if ((g.bendingUtil - jointUtil).abs() > 0.01) differs++;
        }
        expect(
          differs,
          greaterThan(0),
          reason: 'the design moment has to change what the card checks',
        );
      });
    });
  }

  test('an interior column\'s design moment is its floor, as his sheet has it', () {
    // His sheet gives an interior column no moment at all, so the floor is the
    // whole of its design moment. Ours must show the same shape where the frame
    // hands the column nothing.
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    final interior = design.groups.where(
      (g) => g.type == ColumnType.interior && g.mxKNm == 0,
    );
    expect(interior, isNotEmpty);
    for (final g in interior) {
      expect(
        g.mdXKNm,
        closeTo(_floor(g.bMm, g.puKN), 1e-6),
        reason: '${g.code}: no joint moment on x, so the floor is the design',
      );
    }
  });
}
