// The wall's diagram, held to the wall's own numbers.
//
// The wall's moment route is the column section (cl. 6-4-2 to 6-4-6), so the
// diagram must close on the same axial capacity line, and its steel must be the
// ratio the wall input states - not a ring of its own.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_interaction.dart';
import 'package:astruct/wall_interaction.dart';
import 'package:astruct/wall_engine.dart';

void main() {
  const config = WallConfig(
    fcu: 30,
    fy: 400,
    fcd: 15,
    dc: 16,
    dcs: 8,
    ka: 0.8,
    cbd: 25,
    cover: 25,
  );

  WallInput wall({double t = 250, double lw = 4000, double rho = 0.6}) =>
      WallInput(
        id: 'W1',
        t: t,
        length: lw,
        height: 3000,
        lf: 4000,
        bracing: 1,
        support: 1,
        puKn: 800,
        m2Knm: 300,
        rhoPct: rho,
      );

  test('the steel is the ratio the wall states, laid as two curtains', () {
    final w = wall(rho: 0.6);
    final wi = WallInteraction.of(w, config);
    final stated = (w.rhoPct ?? 0) / 100 * (w.t ?? 0) * (w.length ?? 0);
    // The ring the model builds holds the stated steel, within one bar.
    expect(
      wi.section.steelAreaMm2,
      closeTo(stated, 2 * wi.section.barAreaMm2),
    );
  });

  test('the diagram closes on the axial capacity line, at the wall section', () {
    final wi = WallInteraction.of(wall(), config);
    final s = wi.section;
    final byHand =
        (0.35 * s.fcu * (s.grossAreaMm2 - s.steelAreaMm2) +
            0.67 * s.fy * s.steelAreaMm2) /
        1000;
    expect(wi.curve.axialCapacityKN, closeTo(byHand, 1e-9));
    expect(wi.curve.points.last.nKN, closeTo(byHand, 1e-9));
  });

  test('a heavier wall carries more, and its point moves', () {
    final thin = WallInteraction.of(wall(t: 200), config);
    final thick = WallInteraction.of(wall(t: 300), config);
    expect(thick.curve.axialCapacityKN, greaterThan(thin.curve.axialCapacityKN));
    expect(
      thick.curve.momentCapacityAt(0),
      greaterThan(thin.curve.momentCapacityAt(0)),
    );

    // The wall's own demand, read on the same pair the column diagram plots.
    final w = wall();
    final wi = WallInteraction.of(w, config);
    final read = wi.demandOf(w);
    expect(read.utilisation.isFinite, isTrue);
    // And the reading agrees with the curve it came from.
    expect(wi.curve.contains(w.m2Knm ?? 0, w.puKn ?? 0), read.inside);
  });
}
