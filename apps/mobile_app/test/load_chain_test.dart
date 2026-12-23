import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';

// Every expected number here is worked by hand from the grid, not read back
// from the chain. The grid is 3 bays of 5 m by 2 bays of 6 m at 12.853 kN/m2:
// six panels of 30 m2, twelve columns, five floors.
void main() {
  BuildingModel model({double w = 12.853, int floors = 5}) => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    designLoadKnm2: w,
    floors: floors,
  );

  List<ChainFooting> allFootings(BuildingModel m) => [
    for (final c in m.columns)
      ChainFooting(
        code: c.id,
        columnId: c.id,
        sizeBM: 2.0,
        sizeLM: 2.0,
        designedPuKN: m.loadAtBaseOn(c),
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
      BuildingModel(
        xSpans: const [3],
        ySpans: const [9],
        designLoadKnm2: 10,
        floors: 1,
      ),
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
    expect(chain.panelTotalKN, closeTo(2313.54, 1e-9));
    expect(chain.columnTotalBaseKN, closeTo(11567.7, 1e-9));
    expect(chain.soilTotalKN, closeTo(11567.7, 1e-9));
    expect(chain.differenceKN, closeTo(0, 1e-9));
    expect(chain.noPathKN, closeTo(0, 1e-9));
    expect(chain.conserved, isTrue);
  });

  test('a column with no footing is named, not dropped', () {
    final m = model();
    final only = allFootings(m).take(4).toList();
    final chain = LoadChain.build(m, footings: only);
    // C1 and C3 are corners at 7.5 m2, C2 and C4 sit on an edge at 15 m2:
    // (7.5 + 15 + 7.5 + 15) x 12.853 x 5 floors = 2891.925 kN.
    expect(chain.soilTotalKN, closeTo(2891.925, 1e-6));
    // The rest is not lost, it is reported.
    expect(chain.noPathKN, closeTo(11567.7 - 2891.925, 1e-6));
    expect(chain.differenceKN, closeTo(0, 1e-6));
    expect(chain.conserved, isTrue);
  });

  test('a beam gives its two ends the same half', () {
    final chain = LoadChain.build(model());
    for (final e in chain.elements.where((e) => e.kind == ChainKind.beam)) {
      final out = chain.leavingFrom(e.id);
      expect(out.length, 2);
      expect(
        out[0].loadKN,
        closeTo(out[1].loadKN, 1e-9),
        reason: '${e.id} is a simple span',
      );
    }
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
    final base = chain
        .arrivingAt('C1')
        .fold(0.0, (a, l) => a + l.loadKN);
    // 7.5 m2 x 12.853 = 96.3975 kN a floor; the base is that over five floors
    // and it leaves the column on the edge to its footing.
    expect(base, closeTo(96.3975, 1e-9));
    final toFooting = chain.leavingFrom('C1').single;
    expect(toFooting.loadKN, closeTo(481.9875, 1e-9));
  });
}
