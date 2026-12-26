import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/load_model.dart';

import 'fixtures/his_project.dart';

// The service load chain in the columns: the axial with the loads before the
// factors, from the same beams the factored one comes from.
//
// What this replaces: the footing's service quantity was `puKN / serviceRatio`,
// a ratio for one site frozen to fifteen digits - the sheet's B9 - and
// `serviceFromChain` was false on every footing this app designed. A ratio
// between a factored load and a service load is not a number this app can
// compute for another project, and it is exactly the kind of number that reads
// right and is wrong.
//
// The chain, link by link:
//   beam line at the service intensity -> BeamLineDesign.serviceSpanLoadsKNm
//   -> reactionEnvelopeWithLoads       -> ex[c.i], ey[c.j]
//   -> the service correction ratio    -> ColumnLocation.serviceReactionKN
//   -> the same storey factors and the adopted section at 1.0
//   -> ColumnGroupResult.servicePuKN   -> FootingInput.psKN.
//
// The bounds are read from the model's own factors, never written here: a test
// that pinned 1.4 and 1.6 would pass while the engine read something else.

BuildingModel _withLive(BuildingModel base, double live) {
  final old = base.loads;
  return base.copyWith(
    loads: LoadModel(
      slabThicknessM: old.slabThicknessM,
      concreteKnm3: old.concreteKnm3,
      sdlKnm2: old.sdlKnm2,
      liveKnm2: live,
      deadFactor: old.deadFactor,
      liveFactor: old.liveFactor,
      wallKnm2: old.wallKnm2,
      wallHeightM: old.wallHeightM,
    ),
  );
}

void main() {
  final base = hisProject().model;

  test('every column carries a service reaction, and it is below the factored one', () {
    final design = modelColumnDesign(base);
    expect(design.locations, isNotEmpty, reason: 'the fixture designs columns');
    for (final loc in design.locations) {
      if (!loc.active) continue;
      expect(
        loc.serviceReactionKN,
        isNotNull,
        reason:
            'C${loc.id} has a factored reaction of ${loc.reactionKN} and no '
            'service one: the beam line under it did not carry its service '
            'loads, so the footing has nothing to take a service axial from',
      );
      expect(loc.serviceReactionKN!, greaterThan(0));
      expect(
        loc.serviceReactionKN!,
        lessThan(loc.reactionKN),
        reason:
            'C${loc.id}: the loads before the factors cannot be above the loads '
            'after them',
      );
    }
  });

  test('the ratio between the two sits between the factors, not at a constant', () {
    final design = modelColumnDesign(base);
    final lm = base.loads;
    final dead = lm.deadFactor;
    final live = lm.liveFactor;
    for (final loc in design.locations) {
      if (!loc.active || loc.serviceReactionKN == null) continue;
      final ratio = loc.serviceReactionKN! / loc.reactionKN;
      // Slack for the pattern envelopes: the factored envelope and the service
      // envelope are maxima over the same patterns, and a different span can
      // govern each. The bounds are the factors' own, widened by 10%.
      expect(
        ratio,
        greaterThan(1 / live * 0.9),
        reason: 'C${loc.id}: ${ratio.toStringAsFixed(3)} is below 1/${live.toStringAsFixed(2)}',
      );
      expect(
        ratio,
        lessThan(1 / dead * 1.1),
        reason: 'C${loc.id}: ${ratio.toStringAsFixed(3)} is above 1/${dead.toStringAsFixed(2)}',
      );
    }
  });

  test('a dead-only building closes the gap to 1/deadFactor', () {
    final model = _withLive(base, 0);
    final design = modelColumnDesign(model);
    final dead = model.loads.deadFactor;
    var checked = 0;
    for (final loc in design.locations) {
      if (!loc.active || loc.serviceReactionKN == null) continue;
      checked++;
      final ratio = loc.serviceReactionKN! / loc.reactionKN;
      expect(
        ratio,
        closeTo(1 / dead, 0.05 * (1 / dead)),
        reason:
            'C${loc.id}: with no live load the service load is the dead load '
            'and the factored load is the dead load times ${dead.toStringAsFixed(2)}, '
            'so the ratio is ${(1 / dead).toStringAsFixed(3)}, not ${ratio.toStringAsFixed(3)}',
      );
    }
    expect(checked, greaterThan(0));
  });

  test('more live load lowers the ratio', () {
    final low = modelColumnDesign(_withLive(base, 1.5));
    final high = modelColumnDesign(_withLive(base, 6.0));
    double? ratioOf(ColumnsDesign d) {
      final loc = d.locations.firstWhere(
        (l) => l.active && l.serviceReactionKN != null,
        orElse: () => d.locations.first,
      );
      if (loc.serviceReactionKN == null) return null;
      return loc.serviceReactionKN! / loc.reactionKN;
    }

    final a = ratioOf(low);
    final b = ratioOf(high);
    expect(a, isNotNull);
    expect(b, isNotNull);
    expect(
      b!,
      lessThan(a!),
      reason:
          'the live load is the load the factors inflate most, so a heavier '
          'live share must pull the service/factored ratio down: '
          '${a.toStringAsFixed(3)} then ${b.toStringAsFixed(3)}',
    );
  });

  test('the footing takes its service axial from the chain, not from a ratio', () {
    final design = modelColumnDesign(base);
    final footings = footingsForModel(base);
    final byCode = {for (final f in footings.inputs) f.code: f};
    var checked = 0;
    for (final rows in design.byLocation) {
      if (rows.isEmpty) continue;
      final ground = rows.first;
      final f = byCode[ground.code];
      expect(f, isNotNull, reason: '${ground.code} has a column row and no footing');
      expect(
        f!.psKN,
        isNotNull,
        reason:
            '${ground.code}: the footing has no service axial, so it falls back '
            'to puKN / serviceRatio - a ratio for one site',
      );
      expect(f.psKN, closeTo(ground.servicePuKN!, 1e-6));
      expect(f.psKN!, lessThan(f.puKN));
      checked++;
    }
    expect(checked, greaterThan(0));
  });
}
