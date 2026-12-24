// cl. 6-7-5-1-3: a pile in uplift needs top steel for the tension moment.
//
// This is the first test in the file on purpose. The engine's default input
// puts every pile in compression at every moment it was tried with (pileLoadMinKn 391.9
// kN at Mx 3000), so the tension path was never reached by any default, any
// screen and any sheet: it had never been run. The numbers below force pileLoadMinKn
// negative and are the only case that does.
//
// The allowable pile capacity is a service value. The engine compared the
// ultimate pile load against it, with no conversion, and the uplift row did not
// exist at all: `noTension` was defined and read nowhere.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/pile_cap_engine.dart';

void main() {
  // 9 piles on the default fractions, centroid 0.5, sumD = 0.735 in each
  // direction. At P_s 1000 kN the axial share is 111.1 kN; M_s 0.5 kN m puts
  // 238.1 kN on the lightest pile, so pileLoadMinKn = -127.0 kN.
  const uplift = PileCapInput(
    fcu: 30,
    fy: 400,
    puKn: 1400,
    mxKnm: 3000,
    psKn: 1000,
    msXKnm: 2600,
    maxAggregateMm: 20,
  );

  test('a pile in uplift refuses, and names the clause it needs', () {
    final r = designPileCap(uplift)!;
    expect(r.pileLoadMinServiceKn, closeTo(-127.0, 1.0));
    final row = r.checks.firstWhere((c) => c.name.contains('UPLIFT'));
    expect(row.verdict, CapVerdict.overLimit);
    expect(row.demand, closeTo(127.0, 1.0));
    expect(row.note, contains('6-7-5-1-3'));
    expect(r.overLimit, greaterThan(0));
    expect(r.overall, startsWith('FAIL'));
  });

  test('noTension is the engine\'s own answer, and it is read', () {
    expect(designPileCap(uplift)!.noTension, isFalse);
    final compressed = designPileCap(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        psKn: 4000,
        mxKnm: 0.0,
        msXKnm: 0.0,
        maxAggregateMm: 20,
      ),
    )!;
    expect(compressed.noTension, isTrue);
    expect(
      compressed.checks.firstWhere((c) => c.name.contains('UPLIFT')).verdict,
      CapVerdict.notApplicable,
    );
  });

  test('no service load means no capacity verdict, not a converted one', () {
    final r = designPileCap(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    )!;
    final row = r.checks.firstWhere((c) => c.name.contains('PILE CAPACITY'));
    expect(row.verdict, CapVerdict.notComputed);
    // The ultimate pile load is still shown, and still says it is not a
    // service load: the row refuses, it does not go blank.
    expect(row.demand, closeTo(666.67, 0.02));
    expect(row.note, contains('ultimate'));
    expect(row.note, contains('service'));
    expect(r.pileRatio, isNull);
    expect(r.noTension, isNull);
  });

  test('the capacity ratio is the service ratio, with no factor', () {
    // P_s 4000 over 9 piles, no moment: 444.4 kN against 1500 = 0.2963.
    final r = designPileCap(
      const PileCapInput(fcu: 30, fy: 400, psKn: 4000, maxAggregateMm: 20),
    )!;
    expect(r.pileLoadMaxServiceKn, closeTo(444.44, 0.02));
    expect(r.pileRatio, closeTo(0.2963, 0.0002));
    final row = r.checks.firstWhere((c) => c.name.contains('PILE CAPACITY'));
    expect(row.verdict, CapVerdict.withinLimit);
    expect(row.demand, closeTo(444.44, 0.02));
  });

  test('a zero ultimate moment needs no service moment', () {
    final r = designPileCap(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        psKn: 4000,
        mxKnm: 0,
        maxAggregateMm: 20,
      ),
    )!;
    expect(r.pileLoadMaxServiceKn, isNotNull);
  });

  test('a non-zero ultimate moment without its service one is unknown', () {
    final r = designPileCap(
      const PileCapInput(
        fcu: 30,
        fy: 400,
        psKn: 4000,
        mxKnm: 0.7,
        maxAggregateMm: 20,
      ),
    )!;
    expect(r.pileLoadMaxServiceKn, isNull);
    expect(r.pileRatio, isNull);
    expect(
      r.checks.firstWhere((c) => c.name.contains('PILE CAPACITY')).verdict,
      CapVerdict.notComputed,
    );
  });
}
