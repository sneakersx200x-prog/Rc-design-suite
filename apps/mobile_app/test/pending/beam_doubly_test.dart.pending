import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/beam_engine.dart';

// Doubly reinforced rectangular section, ECP 203-2025 cl. 4-2-1-2-d:
// eq [4-6] and [4-7] p.4-8, conditions p.4-9 items 1..5.
//
// The governing limit is the app's own AZ8 limit (kKlim), the same one the
// section search uses -- one limit, one rule. It is about 20% below the
// Table 4-1 value, so the concrete block stops earlier and the compression
// steel carries the rest. Every reference number below was worked out by hand
// from that rule and is quoted here so a change in the arithmetic is caught:
//   Mu,max = kKlim (0.67 fcu/gc) b d^2
//   a,max  = d - sqrt(d^2 - 2 Mu,max/((0.67 fcu/gc) b))
//   As'    = (Mu - Mu,max) / ((fy/gs)(d - d'))
//   As     = ((0.67 fcu/gc) b a,max + As' fy/gs) / (fy/gs)

void main() {
  test('Table 4-1 and 4-2 rows are the printed values', () {
    expect(kTable41.length, 7);
    expect(kTable41[0].fy, 240);
    expect(kTable41[3].cmaxOverD, 0.41);
    expect(kTable41[3].rmax, 0.186);
    expect(kTable42[3].cmaxOverD, 0.31);
    expect(kTable42[3].rmax, 0.146);
    // Between printed grades the row is interpolated: 360 sits 20% of the
    // way from 350 to 400.
    final r = rMaxRowFor(360);
    expect(r.cmaxOverD, closeTo(0.444, 1e-9));
    expect(r.rmax, closeTo(0.1946, 1e-9));
    expect(rMaxRowFor(200).fy, 240);
    expect(rMaxRowFor(800).fy, 700);
  });

  test('A: 250x500, fcu 30, fy 420, d 500, d\' 50, Mu 450 kNm', () {
    final r = designDoublyReinforced(
        width: 250, d: 500, dPrime: 50, fcu: 30, fy: 420, muKnm: 450);
    expect(r.muMax, closeTo(186.96, 0.02));
    expect(r.asPrime, closeTo(1600.53, 0.5));
    expect(r.as, closeTo(2774.62, 1.0));
    expect(r.fsPrime, closeTo(412.5, 1.0));
    expect(r.strainOk, isTrue);
    // d'/d = 0.10 exactly: the p.4-9 waiver needs < 0.10, so the check stays.
    expect(r.strainCheckRequired, isTrue);
    expect(r.asPrimeAbovePreferred, isTrue); // 57.7% > 4%, flagged only
    expect(r.leverArm, closeTo(436.0, 0.5));
    expect(r.ok, isTrue);
  });

  test('B: 300x550, fcu 35, fy 400, d\' 40, Mu 600 kNm', () {
    final r = designDoublyReinforced(
        width: 300, d: 550, dPrime: 40, fcu: 35, fy: 400, muKnm: 600);
    expect(r.muMax, closeTo(316.70, 0.02));
    expect(r.asPrime, closeTo(1597.01, 0.5));
    expect(r.as, closeTo(3495.52, 1.0));
    expect(r.strainCheckRequired, isFalse); // d'/d 0.0727 < 0.10
    expect(r.fsPrime, closeTo(463.6, 1.0));
    expect(r.ok, isTrue);
  });

  test('C: Mu under the limit stays singly reinforced on eq [4-2]', () {
    final r = designDoublyReinforced(
        width: 250, d: 500, dPrime: 50, fcu: 30, fy: 420, muKnm: 150);
    expect(r.doublyReinforced, isFalse);
    expect(r.asPrime, 0);
    expect(r.as, closeTo(912.13, 1.0));
  });

  test('D: fy 500 always carries the strain check, and here it fails', () {
    final r = designDoublyReinforced(
        width: 300, d: 600, dPrime: 60, fcu: 30, fy: 500, muKnm: 700);
    expect(r.muMax, closeTo(323.06, 0.02));
    expect(r.asPrime, closeTo(1605.48, 0.5));
    expect(r.as, closeTo(3025.67, 1.0));
    expect(r.strainCheckRequired, isTrue);
    // The block stops at the app's limit, so the neutral axis is at 0.32 d and
    // the compression steel only reaches 412 MPa against fyd 434.8.
    expect(r.fsPrime, closeTo(412.5, 1.0));
    expect(r.strainOk, isFalse);
    expect(r.ok, isFalse);
    expect(r.notes.any((n) => n.startsWith('FAIL | p.4-9 item 1')), isTrue);
  });

  test('p.4-9 item 5: compression steel is raised to 0.8% of As', () {
    final r = designDoublyReinforced(
        width: 250, d: 500, dPrime: 50, fcu: 30, fy: 420, muKnm: 187.2);
    expect(r.asPrimeBelowFloor, isTrue);
    expect(r.asPrime, closeTo(9.468, 0.02));
    expect(r.as, closeTo(1183.56, 1.0));
    expect(r.asPrimeOverAs, closeTo(0.008, 1e-4));
    expect(r.notes.any((n) => n.contains('item 5 applied')), isTrue);
  });

  test('p.4-9 item 2: stirrup spacing over 15 db is a FAIL', () {
    final r = designDoublyReinforced(
        width: 250,
        d: 500,
        dPrime: 50,
        fcu: 30,
        fy: 420,
        muKnm: 450,
        compressionBarDiameter: 16,
        stirrupSpacing: 300);
    expect(r.notes.any((n) => n.startsWith('FAIL | p.4-9 item 2')), isTrue);
  });

  test('p.4-9 item 3 is named and not evaluated, because the code prints '
      'no limit for it', () {
    final r = designDoublyReinforced(
        width: 250, d: 500, dPrime: 50, fcu: 30, fy: 420, muKnm: 450);
    expect(r.notes.any((n) => n.contains('item 3')), isTrue);
    // Nothing numeric was invented for it.
    expect(r.notes.any((n) => n.contains('t/e')), isFalse);
    expect(r.notes.any((n) => n.contains('0.95')), isFalse);
  });

  test('the switch is on, and a capped-depth beam gets a section instead of '
      'infinity', () {
    expect(kDoublyReinforcedSection, isTrue);
    // 250 wide, 600 deep, fcu 30, fy 420, Mu 700: the singly reinforced
    // quadratic has no root (0.5 fcd b d^2 = 603 kNm), so before this unit
    // the row carried As = infinity and the app showed no steel at all.
    final r = designBeam(
      width: 250,
      depth: 600,
      fcu: 30,
      fy: 420,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 700,
      muNegLeft: 0,
      muNegRight: 0,
      qSupport: 0,
    );
    expect(r.asPos.isFinite, isTrue);
    expect(r.asPos, closeTo(3777.55, 2.0));
    expect(r.asPrimePos, closeTo(2464.91, 2.0));
    // d'/d = 41/559 = 0.073 < 0.10, so the item 1 check is waived at fy 420.
    expect(r.doublyNote, contains('item 1 waived'));
  });

  test('a beam inside the limit is untouched by the switch', () {
    final r = designBeam(
      width: 250,
      depth: 600,
      fcu: 30,
      fy: 420,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 150,
      muNegLeft: 0,
      muNegRight: 0,
      qSupport: 0,
    );
    expect(r.asPrimePos, 0);
    expect(r.doublyNote, isEmpty);
  });
}
