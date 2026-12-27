import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

import 'loads_fixture.dart';

// The sizing loop across eight building shapes: 192 rows. Every published size
// is checked against the size its own demand asks for at that same size. This
// is the sweep the workbook's defect was found with, run on the app.
//
// The probe below recomputes the demand's ask independently of the engine's own
// flag, so the two have to agree: a row the engine calls carried that the probe
// says is short would be a disagreement, not a rounding.

double _ceilTo(double v, double step) => (v / step).ceilToDouble() * step;

void main() {
  test('every published size carries its own demand, over eight building shapes', () {
    const c = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
    final cases = <String, BuildingModel>{
      'demo': BuildingModel(),
      'light 8': BuildingModel(loads: loadsFor(8)),
      'heavy 16': BuildingModel(loads: loadsFor(16)),
      'heavy 24': BuildingModel(loads: loadsFor(24)),
      '3 floors': BuildingModel(floors: 3),
      '8 floors': BuildingModel(floors: 8),
      'narrow bays': BuildingModel(
        xSpans: const [3, 3, 3],
        ySpans: const [3, 3],
      ),
      'wide bays': BuildingModel(xSpans: const [8, 8, 8], ySpans: const [7, 7]),
    };

    double secondOrder(double lam, double divisor, double minDim) =>
        lam / minDim > c.lambdaLimit ? lam * lam / (2000 * divisor) : 0.0;

    (double, double) askAt(
      double t,
      double factor,
      double b0,
      double h0,
      double ex,
      double ey,
      double lam,
    ) {
      final pd = math.max(
        t * factor,
        t *
            (1 +
                6 *
                    math.max(
                      0,
                      ex + secondOrder(lam, b0, math.min(b0, h0)) - 0.05 * b0,
                    ) /
                    b0 +
                6 *
                    math.max(
                      0,
                      ey + secondOrder(lam, h0, math.min(b0, h0)) - 0.05 * h0,
                    ) /
                    h0),
      );
      final b = math.max(
        c.minDimMm,
        _ceilTo(math.sqrt(pd * 1000 / c.sizingDenominator / c.areaRatio), 50),
      );
      final h = math.max(c.minDimMm, _ceilTo(b * c.areaRatio, 50));
      return (b, h);
    }

    var rows = 0;
    var short_ = 0;
    for (final entry in cases.entries) {
      // The config says how many floors the building has, and it is the
      // building's own number: the design reads the storeys the envelope was
      // solved for, so a config that says five over a three-storey model asks
      // for two storeys that do not exist and every column is refused by name.
      final cfg = ColumnsConfig(beamMaxDepthMm: 700, fcu: 30, fy: 400, nFloors: entry.value.floors);
      final design = modelColumnDesign(entry.value, cfg, const {}, null);
      for (final g in design.groups) {
        rows++;
        final share = g.group == cfg.groupCount ? 1.0 : 0.5;
        final t = g.puKN;
        final lamMm = g.lambda * g.minDimMm;
        final ex = t > 0 ? share * g.mxKNm * 1000 / t : 0.0;
        final ey = t > 0 ? share * g.myKNm * 1000 / t : 0.0;
        final ask = askAt(t, g.momentFactor, g.bMm, g.hMm, ex, ey, lamMm);
        final carries = ask.$1 <= g.bMm + 1e-9 && ask.$2 <= g.hMm + 1e-9;
        if (!carries) short_++;
        expect(
          carries,
          isTrue,
          reason:
              '${entry.key} ${g.code}: published ${g.bMm.round()}x${g.hMm.round()} '
              'asks ${ask.$1.round()}x${ask.$2.round()}',
        );
        expect(
          g.publishedCarriesDemand,
          isTrue,
          reason: '${entry.key} ${g.code}',
        );
      }
    }
    // ignore: avoid_print
    print(
      'swept $rows rows over ${cases.length} shapes, $short_ short of their own demand',
    );
    // 192: six five-storey shapes at two groups of twelve columns (144), the
    // three-storey one at one group (12), and the eight-storey one at three
    // groups (36). The count follows each shape's own floors, so it only comes
    // out when every shape is designed on a config that says how tall it is.
    expect(rows, 192);
  });
}
