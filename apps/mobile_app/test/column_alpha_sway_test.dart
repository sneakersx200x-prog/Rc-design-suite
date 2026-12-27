import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';

// cl 6-31-a/b, printed p.6-42: alpha = H_o sqrt(N / sum(E_c I_g)).
//
// The printed note "for a building of fewer than four storeys" sits under
// 6-31-a only; under 6-31-b there is none, so "four or more" is read by
// exclusion. It is a reading, not a printed rule, and the test says so.

void main() {
  braceTests();

  test('the two limits, and the storey count that picks them', () {
    // 10 m tall, 3000 kN, walls stiff enough to keep alpha low.
    final few = alphaSway(
      hoMm: 10000,
      totalLoadKn: 3000,
      sumEcIgNmm2: 4.0e13,
      storeys: 3,
    );
    expect(few.limit, 0.6);
    // 10000 * sqrt(3000 * 1000 / 4e13) = 2.7386.
    expect(few.value, closeTo(2.7386127875258306, 1e-9));

    final many = alphaSway(
      hoMm: 10000,
      totalLoadKn: 3000,
      sumEcIgNmm2: 4.0e13,
      storeys: 5,
    );
    expect(many.limit, closeTo(0.7, 1e-12));
  });

  test('a limit over one is named, not left as a meaningless pass', () {
    final tall = alphaSway(
      hoMm: 30000,
      totalLoadKn: 3000,
      sumEcIgNmm2: 4.0e13,
      storeys: 9,
    );
    expect(tall.limit, greaterThan(1));
    expect(tall.note, isNotNull);
    expect(tall.note, contains('cannot bind'));
  });

  test('a missing input is not computed, and says which one', () {
    final none = alphaSway(
      hoMm: 0,
      totalLoadKn: 3000,
      sumEcIgNmm2: 4.0e13,
      storeys: 3,
    );
    expect(none.note, contains('not computed'));
  });
}

// cl 6-4-2, printed p.6-41: three states, not two. An unknown building is
// limited as unbraced - the tighter limit - and the card says it was assumed.

void braceTests() {
  test('unknown takes the tighter limit, and says so', () {
    const c = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);
    expect(c.brace, BraceState.unknown);
    expect(c.isBraced, isFalse);
    expect(c.lambdaLimit, c.lambdaUnbraced);
    expect(c.braceNote, isNotNull);
    expect(c.braceNote, contains('assumed unbraced'));
  });

  test('braced and unbraced are the caller\'s word, not a default', () {
    expect(
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
        fcu: 30,
        fy: 400,
        brace: BraceState.braced,
      ).lambdaLimit,
      15,
    );
    expect(
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
        fcu: 30,
        fy: 400,
        brace: BraceState.unbraced,
      ).lambdaLimit,
      10,
    );
    expect(
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400, brace: BraceState.braced).braceNote,
      isNull,
    );
  });
}
