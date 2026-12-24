// 8-7-3-5-2 p.145 item 1, the six cases, and the three-valued answer.
//
// The numbers on this page are the print's: 0.25g, 20.0 m, 50.0 m. A build that
// reads a missing case as a «no» would drop a vertical component the clause
// asks for, so every test below that leaves an input out expects null.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/seismic_engine.dart';

void main() {
  test('a_vg above 0.25g applies the component to every structure', () {
    final g = SeismicActions.verticalGate(avgOverG: 0.32);
    expect(g.applies, isTrue);
    expect(g.caseName, VerticalCase.acceleration);
    expect(g.reason, contains('0.25g'));
  });

  test('a_vg at or below 0.25g is not that case, and the rest is unstated', () {
    final g = SeismicActions.verticalGate(avgOverG: 0.20);
    expect(g.applies, isNull);
    expect(g.caseName, isNull);
    expect(g.reason, contains('مش مدخل'));
  });

  test('a span of 20.0 m or more applies it, and 19.9 does not', () {
    expect(
      SeismicActions.verticalGate(longestSpanM: 20.0).caseName,
      VerticalCase.longSpan,
    );
    final short = SeismicActions.verticalGate(
      longestSpanM: 19.9,
      avgOverG: 0.1,
      longestCantileverM: 1.0,
      prestressedBeams: false,
      beamsCarryingColumns: false,
      baseIsolated: false,
    );
    expect(short.applies, isFalse);
    expect(short.reason, contains('مابيطلبش'));
  });

  test(
    'the cantilever case carries the printed 50.0 m and asks to check it',
    () {
      final g = SeismicActions.verticalGate(longestCantileverM: 55.0);
      expect(g.caseName, VerticalCase.cantilever);
      expect(g.reviewNumber, isTrue);
      expect(g.reason, contains('٥٠.٠'));
      expect(g.reason, contains('راجعه'));
    },
  );

  test('a non-linear static analysis may drop it, and the reason says so', () {
    final g = SeismicActions.verticalGate(
      nonLinearStatic: true,
      avgOverG: 0.40,
    );
    expect(g.applies, isFalse);
    expect(g.reason, contains('إستاتيكي غير خطي'));
    expect(g.reason, contains('قلب'));
  });

  test('every case stated and none holding is the only false', () {
    final g = SeismicActions.verticalGate(
      avgOverG: 0.1,
      longestSpanM: 6.0,
      longestCantileverM: 2.0,
      prestressedBeams: false,
      beamsCarryingColumns: false,
      baseIsolated: false,
    );
    expect(g.applies, isFalse);
    expect(g.caseName, isNull);
  });

  test('prestressed, beams carrying columns and isolation each apply it', () {
    expect(
      SeismicActions.verticalGate(prestressedBeams: true).caseName,
      VerticalCase.prestressed,
    );
    expect(
      SeismicActions.verticalGate(beamsCarryingColumns: true).caseName,
      VerticalCase.beamCarryingColumn,
    );
    expect(
      SeismicActions.verticalGate(baseIsolated: true).caseName,
      VerticalCase.baseIsolated,
    );
  });
}
