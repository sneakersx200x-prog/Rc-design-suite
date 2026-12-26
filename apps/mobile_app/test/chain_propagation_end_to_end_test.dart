import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';

import 'app_frame.dart';
import 'design_beam_weight.dart';
import 'loads_fixture.dart';

// The chain is a chain, and this is the test that says so.
//
// The defect this module exists to catch is a number that stops: a slab whose
// thickness moves nothing downstream, a footing sized on a load the column
// never gave it, a pile that carries a share nobody computed. So the proof is
// not that each stage has a number - it is that one input at the top moves the
// number at the bottom, by the amount the arithmetic says, with nothing left
// frozen in between.
//
// The pile stage is the last link: the load goes footing -> pile -> soil, the
// pile divides it, and the soil takes the same total it took before. A pile
// that added or lost load on the way would break the chain's one promise.

/// His building at [areal] kN/m2: the loads that produce that factored figure
/// are built, so the model derives the design load instead of being told it.
BuildingModel _model({double areal = 12.853, double slab = 0.14}) =>
    BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      slabThicknessM: slab,
      floors: 5,
      loads: loadsFor(areal, slabThicknessM: slab),
    );

List<ChainFooting> _footings(BuildingModel m) => [
  for (final c in m.columns)
    ChainFooting(
      code: c.id,
      columnId: c.id,
      sizeBM: 2.0,
      sizeLM: 2.0,
      designedPuKN: 0,
    ),
];

void main() {
  // The beams have to be designed for the chain to have a beam. With no project
  // there are no grades, `designBeamLineWithLoads` returns null for every line,
  // and the model falls back to the provisional 700 mm - so the depth is the
  // same at every load and the hop this file is about (a heavier floor designs
  // a deeper beam, and the beams' own weight follows) cannot happen at all.
  // His grades and his cover, so the depth is a design and not a fallback.
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('chain end to end');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('one more kN/m2 at the slab reaches the soil, to the last kN', () {
    final m = _model();
    final a = LoadChain.build(m, footings: _footings(m));
    // 16.0 and not a half-kN step: the design searches depth 300..1400 in
    // 50 mm steps and keeps the smallest concrete area, so a 0.5 kN/m2 rise
    // crosses no step for any line and the beams' own weight would not move at
    // all. A pair that does not straddle a step proves nothing about the hop
    // this test is about, and the red it leaves reads as a broken chain when it
    // is only the granularity. This pair straddles one (X2 500 -> 550 mm, Y2
    // and Y3 700 -> 750).
    final b = LoadChain.build(_model(areal: 16.0), footings: _footings(m));

    // 180 m2 of slab, five floors: 900 m2, so 3.147 kN/m2 is 2832.3 kN of slab
    // at the soil - and the chain does not stop there: a heavier floor designs
    // a deeper beam, so the beams' own weight grows as well and the soil takes
    // that much more. Both hops are the chain working, and the second one is
    // worked from the two designs rather than written down: the depth is the
    // beam design's to give.
    const slabAtSoil = 5 * 180 * (16.0 - 12.853);
    final beamsGrown =
        beamWeightPerFloor(_model(areal: 16.0)) -
        beamWeightPerFloor(_model());
    expect(
      beamsGrown,
      greaterThan(0),
      reason: 'a heavier floor designs a deeper beam',
    );
    expect(
      b.soilTotalKN - a.soilTotalKN,
      closeTo(slabAtSoil + 5 * beamsGrown, 1e-6),
    );
    // The same growth, per floor and over the five.
    expect(b.beamWeightKN - a.beamWeightKN, closeTo(beamsGrown, 1e-6));
    expect(
      (b.beamWeightKN - a.beamWeightKN) * 5,
      closeTo(5 * beamsGrown, 1e-6),
    );
    // And it arrives stage by stage, not in one jump at the end.
    expect(
      b.columnTotalBaseKN - a.columnTotalBaseKN,
      closeTo(slabAtSoil + 5 * beamsGrown, 1e-6),
    );
    expect(b.differenceKN, closeTo(0, 1e-6));
    expect(a.differenceKN, closeTo(0, 1e-6));
  });

  test('the slab difference arrives at the soil and the column bases', () {
    // The guard the hop above cannot be, and the one that would have caught a
    // real break instead of a granular one. This pair crosses no design step, so
    // the beams' own weight is constant and the only thing that moves is the
    // slab: whatever the design does, what leaves the slab arrives at the
    // column bases and at the soil, and both chains close.
    final a = _model();
    final b = _model(areal: 13.353);
    final ca = LoadChain.build(a, footings: _footings(a));
    final cb = LoadChain.build(b, footings: _footings(b));

    final beamsGrown = beamWeightPerFloor(b) - beamWeightPerFloor(a);
    final expected = 5 * 180 * (13.353 - 12.853) + 5 * beamsGrown;
    expect(cb.soilTotalKN - ca.soilTotalKN, closeTo(expected, 1e-6));
    expect(
      cb.columnTotalBaseKN - ca.columnTotalBaseKN,
      closeTo(expected, 1e-6),
    );
    expect(ca.differenceKN, closeTo(0, 1e-6));
    expect(cb.differenceKN, closeTo(0, 1e-6));
  });

  test('the load goes footing, pile, soil, and the pile divides it', () {
    final m = _model();
    final withoutPiles = LoadChain.build(m, footings: _footings(m));
    final onPiles = LoadChain.build(
      m,
      footings: _footings(m),
      pilesPerFooting: 9,
      pileCapacityKN: 1500,
    );

    // A pile does not create load: the soil takes the same total.
    expect(onPiles.soilTotalKN, closeTo(withoutPiles.soilTotalKN, 1e-6));
    expect(onPiles.differenceKN, closeTo(0, 1e-6));

    // Every footing hands its load to its piles, and each pile's share is the
    // footing's load divided by nine.
    final piles = onPiles.elements.where((e) => e.kind == ChainKind.pile);
    expect(piles.length, m.columns.length);
    for (final p in piles) {
      final inKN = onPiles.arrivingAt(p.id).fold(0.0, (x, l) => x + l.loadKN);
      final share = inKN / 9;
      final outKN = onPiles.leavingFrom(p.id).fold(0.0, (x, l) => x + l.loadKN);
      expect(outKN, closeTo(inKN, 1e-9), reason: '${p.id} passes on its load');
      expect(
        p.label,
        contains(share.toStringAsFixed(2)),
        reason: '${p.id} prints the share it computed',
      );
    }
    // And the soil takes them all, from the piles and not from the footings.
    for (final l in onPiles.arrivingAt(LoadChain.kSoil)) {
      expect(l.from.startsWith('P-'), isTrue, reason: '${l.from} to soil');
    }
  });

  test('a pile over its capacity is named, and one without a capacity is not '
      'called safe', () {
    final m = _model();
    final tight = LoadChain.build(
      m,
      footings: _footings(m),
      pilesPerFooting: 9,
      pileCapacityKN: 100,
    );
    final over = tight.pilesOverCapacity;
    expect(over, isNotEmpty);
    for (final (id, share, capacity) in over) {
      expect(share, greaterThan(capacity), reason: id);
    }

    // No capacity given: the chain prints the share and claims nothing.
    final unknown = LoadChain.build(
      m,
      footings: _footings(m),
      pilesPerFooting: 9,
    );
    expect(unknown.pilesOverCapacity, isEmpty);
    expect(unknown.pileCapacityKN, isNull);
  });

  test('the pile stage is in the tree, between the footing and the soil', () {
    final m = _model();
    final chain = LoadChain.build(
      m,
      footings: _footings(m),
      pilesPerFooting: 9,
      pileCapacityKN: 1500,
    );
    final names = [for (final s in chain.stages) s.name];
    expect(names, contains('Piles'));
    expect(names.indexOf('Piles'), names.indexOf('Footings') + 1);
    expect(names.last, 'Soil');
    // The piles carry the footings' total into the soil, to the kN.
    final piles = chain.stages.firstWhere((s) => s.name == 'Piles');
    expect(piles.totalKN, closeTo(chain.soilTotalKN, 1e-6));
  });

  test('every element between the slab and the soil has both ends', () {
    final m = _model();
    final chain = LoadChain.build(
      m,
      footings: _footings(m),
      pilesPerFooting: 9,
      pileCapacityKN: 1500,
    );
    for (final e in chain.elements) {
      if (e.kind == ChainKind.panel || e.kind == ChainKind.soil) continue;
      if (e.kind == ChainKind.selfWeight) continue;
      expect(chain.arrivingAt(e.id), isNotEmpty, reason: '${e.id} takes');
      expect(chain.leavingFrom(e.id), isNotEmpty, reason: '${e.id} hands on');
    }
  });
}
