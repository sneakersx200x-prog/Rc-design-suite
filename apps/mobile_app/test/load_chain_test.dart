import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_model.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/load_chain.dart';

// Every expected number here is worked by hand from the grid, not read back
// from the chain. The grid is 3 bays of 5 m by 2 bays of 6 m at 12.853 kN/m2:
// six panels of 30 m2, twelve columns, five floors.
void main() {
  BuildingModel model({double w = 12.853, int floors = 5}) => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: floors,
  );

  /// The beams' own weight per floor, worked from the design's own depth: the
  /// net depth below the slab, times the width, times the concrete, over every
  /// line's length.
  ///
  /// This is here because the depth is not a constant: it comes out of the beam
  /// design, and on 24 Dec it moved from 500 mm to 700 mm when the loads moved.
  /// A hand number pinned to one depth is a number that goes stale the next
  /// time a beam gets deeper, and the test then fails for a reason that has
  /// nothing to do with what it is checking.
  double beamWeightPerFloor(BuildingModel m) {
    var total = 0.0;
    for (final l in m.beamLines) {
      final depthMm = m.beamDepthPerLine[l.name] ?? m.beamDepthM * 1000;
      final net = depthMm / 1000 - m.slabThicknessM;
      total += m.beamWidthM * (net > 0 ? net : 0.0) * 25.0 * l.totalSpanM;
    }
    return total;
  }

  List<ChainFooting> allFootings(BuildingModel m) => [
    for (final c in m.columns)
      ChainFooting(
        code: c.id,
        columnId: c.id,
        sizeBM: 2.0,
        sizeLM: 2.0,
        designedPuKN: m.loadAtBaseOn(c) ?? 0,
      ),
  ];

  test('a panel splits into two triangles and two trapezoids that add up', () {
    final chain = LoadChain.build(model());
    // 5 x 6 m panel: short side 5, long 6, ratio 1.2 so it is two-way.
    // triangle = 5^2/4 = 6.25 m2 each, trapezoid = 5(12 - 5)/4 = 8.75 m2 each.
    final fromS1 = chain.links.where((l) => l.from == 'S1').toList();
    expect(fromS1.length, 4);
    final areas = [for (final l in fromS1) l.areaM2]..sort();
    expect(areas[0], closeTo(6.25, 1e-9));
    expect(areas[1], closeTo(6.25, 1e-9));
    expect(areas[2], closeTo(8.75, 1e-9));
    expect(areas[3], closeTo(8.75, 1e-9));
    // 6.25 + 6.25 + 8.75 + 8.75 = 30 m2, the panel's whole area.
    expect(areas.fold(0.0, (a, b) => a + b), closeTo(30.0, 1e-9));
    // And the force follows the area: 8.75 x 12.853 = 112.46375 kN
    final trapezoid = fromS1.firstWhere((l) => (l.areaM2 - 8.75).abs() < 1e-9);
    expect(trapezoid.loadKN, closeTo(112.46375, 1e-9));
  });

  test('a long panel is a one-way strip and the short span carries it', () {
    // 3 m by 9 m: ratio 3, so one-way across the 3 m direction.
    final chain = LoadChain.build(
      BuildingModel(xSpans: const [3], ySpans: const [9], floors: 1),
    );
    final fromS1 = chain.links.where((l) => l.from == 'S1').toList();
    expect(fromS1.length, 2);
    for (final l in fromS1) {
      expect(l.areaM2, closeTo(13.5, 1e-9)); // half of 27
      expect(l.basis, contains('one-way'));
    }
    // The two beams it goes to are the ones running in Y, on X lines 1 and 2.
    expect(fromS1.map((l) => l.to).toSet(), {'B3', 'B4'});
  });

  test('every column receives exactly its own tributary area', () {
    final m = model();
    final chain = LoadChain.build(m);
    for (final c in m.columns) {
      final got = chain.pathsTo(c.id).fold(0.0, (a, p) => a + p.areaM2);
      expect(
        got,
        closeTo(c.tributaryM2, 1e-9),
        reason: '${c.id} (${c.kind}) should receive ${c.tributaryM2} m2',
      );
    }
    // The areas add up to the plan: 15 x 12 = 180 m2.
    final total = [
      for (final c in m.columns)
        chain.pathsTo(c.id).fold(0.0, (a, p) => a + p.areaM2),
    ].fold(0.0, (a, b) => a + b);
    expect(total, closeTo(180.0, 1e-9));
  });

  test('the area of S1 that reaches C1 through B7 is a quarter of the panel', () {
    final chain = LoadChain.build(model());
    // S1's trapezoid share of 8.75 m2 goes to B10, and half of it lands on C1.
    final path = chain.pathOf(panelId: 'S1', beamId: 'B10', columnId: 'C1');
    expect(path, isNotNull);
    expect(path!.areaM2, closeTo(4.375, 1e-9));
    // 4.375 x 12.853 = 56.231875 kN
    expect(path.loadKN, closeTo(56.231875, 1e-9));
  });

  test('what the slabs put in is what the soil takes', () {
    final m = model();
    final chain = LoadChain.build(m, footings: allFootings(m));
    // 6 panels x 30 m2 x 12.853 = 2313.54 kN a floor, 11567.7 kN over five.
    // What the beams add a floor is worked from the design's depth, and what
    // the columns and the soil take is the two together: 12913.95 when the
    // beam was 500 mm deep, 13195.2 when it is 700.
    final beams = beamWeightPerFloor(m);
    final total = 5 * ((chain.panelTotalKN ?? 0) + beams);
    expect(chain.panelTotalKN, closeTo(2313.54, 1e-9));
    expect(chain.columnTotalBaseKN, closeTo(total, 1e-9));
    expect(chain.soilTotalKN, closeTo(total, 1e-9));
    expect(chain.beamWeightKN, closeTo(beams, 1e-9));
    expect(chain.differenceKN, closeTo(0, 1e-9));
    expect(chain.noPathKN, closeTo(0, 1e-9));
    // The panels balance to the kN. The chain is not "conserved" here: no
    // column length was given, so the columns' own weight is not in it, and a
    // chain missing an input is not a chain that passed - its stages say "not
    // computed" and it is not called balanced.
    expect(chain.complete, isFalse);
    expect(chain.conserved, isNull);
  });

  test('a column with no footing is named, not dropped', () {
    final m = model();
    final only = allFootings(m).take(4).toList();
    final chain = LoadChain.build(m, footings: only);
    // What the four footings take is an allocation inside the chain - the
    // reactions of their columns plus the beams' weight - so the test does not
    // re-derive it. What it holds is the law: the part that reaches soil plus
    // the part that has no path make the whole, and both are non-zero.
    final total = 5 * ((chain.panelTotalKN ?? 0) + beamWeightPerFloor(m));
    expect(chain.soilTotalKN, greaterThan(0));
    expect(chain.noPathKN, greaterThan(0));
    expect(chain.soilTotalKN + chain.noPathKN, closeTo(total, 1e-6));
    expect(chain.differenceKN, closeTo(0, 1e-6));
    // Not conserved: no column length was given, so the columns' own weight is
    // missing from the base and the chain says so rather than passing.
    expect(chain.conserved, isNull);
  });

  test('a line\'s reactions are the solver\'s, and they add up to its load', () {
    final m = model();
    final chain = LoadChain.build(m);
    // The first X line: B1, B2, B3 between columns C1, C4, C7, C10.
    final lineLoad = ['B1', 'B2', 'B3'].fold(
      0.0,
      (a, id) => a + chain.arrivingAt(id).fold(0.0, (x, l) => x + l.loadKN),
    );
    final reactions = [
      for (final c in ['C1', 'C4', 'C7', 'C10'])
        chain
            .arrivingAt(c)
            .where((l) => ['B1', 'B2', 'B3'].contains(l.from))
            .fold(0.0, (a, l) => a + l.loadKN),
    ];
    // Equilibrium: the line carries its panels' 3 x 80.33125 = 240.99375 kN
    // plus its own weight, which is the net depth below the slab over its three
    // 5 m spans and five floors. At 500 mm deep that was 33.75 kN; at 700 it is
    // 52.5, and the supports take the sum either way.
    final depthMm = m.beamDepthPerLine['X1'] ?? m.beamDepthM * 1000;
    final net = depthMm / 1000 - m.slabThicknessM;
    final own = 3 * m.beamWidthM * (net > 0 ? net : 0.0) * 25.0 * 5;
    expect(lineLoad, closeTo(240.99375 + own, 1e-6));
    expect(reactions.fold(0.0, (a, b) => a + b), closeTo(lineLoad, 1e-6));
    // And they are not four equal quarters: a continuous beam's interior
    // supports take more than its ends, which is the whole reason half-and-half
    // was wrong.
    expect(reactions[1], greaterThan(reactions[0]));
    expect(reactions[2], greaterThan(reactions[3]));
  });

  test('every element in the middle balances, and the checks say so', () {
    final m = model();
    final chain = LoadChain.build(m, footings: allFootings(m));
    for (final c in chain.checks) {
      expect(
        c.differenceKN.abs(),
        lessThanOrEqualTo(LoadChain.toleranceKN),
        reason: '${c.elementId}: ${c.inKN} in, ${c.outKN} out',
      );
    }
    expect(chain.checks, isNotEmpty);
  });

  test('the design load a footing was given is kept beside the chain load', () {
    final m = model();
    final footings = [
      for (final c in m.columns)
        ChainFooting(
          code: c.id,
          columnId: c.id,
          sizeBM: 2.0,
          sizeLM: 2.0,
          // A made-up Pu: the point is that the two are not merged.
          designedPuKN: 999,
        ),
    ];
    final chain = LoadChain.build(m, footings: footings);
    expect(chain.designedPuFor('C1'), 999);
    final base = chain.arrivingAt('C1').fold(0.0, (a, l) => a + l.loadKN);
    // C1 is an end support of two continuous lines, so it takes less than its
    // 7.5 m2 tributary would at the areal load: its panels' share plus the
    // weight of the beam it carries, a floor. The base is that over five, and
    // it leaves the column to its footing; the footing's own made-up 999 is
    // kept beside it and never merged into it.
    expect(base, greaterThan(0));
    expect(chain.designedPuFor('C1'), 999);
    final toFooting = chain.leavingFrom('C1').single;
    expect(toFooting.loadKN, closeTo(5 * base, 1e-9));
  });
  _completenessTests(model, allFootings);
}

// The rule the whole chain follows: an input that is not there makes the
// stages that need it null, and a null stage is never called balanced.
void _completenessTests(
  BuildingModel Function({double w, int floors}) model,
  List<ChainFooting> Function(BuildingModel) allFootings,
) {
  test('with every length given, the chain is complete and conserved', () {
    final m = model();
    final chain = LoadChain.build(
      m,
      footings: allFootings(m),
      columnLengthsM: {for (final c in m.columns) c.id: 16.729},
    );
    expect(chain.complete, isTrue);
    expect(chain.conserved, isTrue);
    expect(chain.stages.every((s) => s.totalKN != null), isTrue);
  });

  test('without the lengths, the stages that need them are null', () {
    final m = model();
    final chain = LoadChain.build(m, footings: allFootings(m));
    final stages = {for (final s in chain.stages) s.name: s};
    expect(chain.complete, isFalse);
    expect(chain.conserved, isNull);
    expect(stages["Columns' own weight"]!.totalKN, isNull);
    expect(stages["Columns' own weight"]!.notComputed, contains('no length'));
    expect(stages['Footings']!.totalKN, isNull);
    expect(stages['Soil']!.totalKN, isNull);
    // The stages that do not need a length still have their numbers.
    expect(stages['Slab']!.totalKN, isNotNull);
    expect(stages['Columns']!.totalKN, isNotNull);
  });

  test(
    'no slab load, no chain: the first stage is null and so is the last',
    () {
      // No loads entered: the chain has nothing to start from.
      final m = BuildingModel(
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 5,
        loads: LoadModel.of(
          const LoadsInputs(gConc: 25, tSlab: 140),
          slabThicknessM: 0.14,
          wallKnm2: 11.024 / 2.96,
          wallHeightM: 2.96,
        ),
      );
      final chain = LoadChain.build(
        m,
        footings: allFootings(m),
        columnLengthsM: {for (final c in m.columns) c.id: 16.729},
      );
      final stages = {for (final s in chain.stages) s.name: s};
      expect(stages['Slab']!.totalKN, isNull);
      expect(stages['Slab']!.notComputed, contains('design load'));
      expect(stages['Beams']!.totalKN, isNull);
      expect(chain.conserved, isNull);
    },
  );
}
