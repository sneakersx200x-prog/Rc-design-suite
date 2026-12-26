import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// BeamResult.doublyOk defaulted to true and no caller ever set it, so flexureOk
// was true for any section whose doubly path produced compression steel -
// including one where the compression steel itself fails its own strain check.
// A default of true in a verdict is a pass nobody computed.
//
// The cases below: a section just past its limit is carried by compression
// steel and passes; a section far past it is not, and must not.

BeamResult _beam({required double depth, required double muPos}) => designBeam(
      width: 250,
      depth: depth,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: muPos,
      muNegLeft: 0,
      muNegRight: 0,
      qSupport: 20,
      clearSpanM: 4,
    );

void main() {
  test('a section under its limit needs no compression steel and passes', () {
    final limit = _beam(depth: 600, muPos: 0).muLimBottom;
    final r = _beam(depth: 600, muPos: limit * 0.8);
    expect(r.flexureOk, isTrue);
    expect(r.asPrimePos, 0);
  });

  test('a section past its limit is carried by compression steel when it can be',
      () {
    final limit = _beam(depth: 600, muPos: 0).muLimBottom;
    final r = _beam(depth: 600, muPos: limit * 1.3);
    expect(r.asPrimePos, greaterThan(0),
        reason: 'the doubly path should have produced compression steel here');
    expect(r.flexureOk, isTrue);
  });

  test('a section far past its limit does not pass on compression steel alone',
      () {
    final limit = _beam(depth: 400, muPos: 0).muLimBottom;
    final r = _beam(depth: 400, muPos: limit * 4);
    expect(r.flexureOk, isFalse,
        reason: 'four times the limit is not a section with compression steel; '
            'it is a section that has to be bigger');
  });
}
