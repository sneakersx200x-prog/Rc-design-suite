import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// cl 6-3-1-7: the lateral check needs the distance between the points that
// restrain the compression zone. The engine is handed the longest span, which
// is the safe direction, but a beam braced between its ends is then designed
// for a length it does not have. The stand-in is said out loud on the row.

BeamResult _beam({double unbraced = 0, bool assumed = false}) => designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 100,
      muNegLeft: 80,
      muNegRight: 80,
      qSupport: 100,
      clearSpanM: 5,
      unbracedLengthMm: unbraced,
      unbracedAssumed: assumed,
      supportWidthMm: 300,
      bearingReactionKN: 100,
    );

void main() {
  test('an assumed unbraced length says it is a stand-in', () {
    final r = _beam(unbraced: 5000, assumed: true);
    expect(r.lateral, isNotNull);
    expect(r.unbracedNote, isNotNull);
    expect(r.unbracedNote, contains('assumed'));
    expect(r.unbracedNote, contains('5000'));
  });

  test('a held unbraced length has nothing to explain', () {
    final r = _beam(unbraced: 3000);
    expect(r.lateral, isNotNull);
    expect(r.unbracedNote, isNull);
  });
}
