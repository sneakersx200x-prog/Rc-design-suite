import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/torsion_engine.dart';

// A beam that carries torsion and whose torsion design comes back with no
// steel is not a beam with zero links at the support: it is a section the
// engine could not design. Before this test the row answered with sSupport 0,
// asvReq 0 and count 0 - a printout that reads like a designed section and is
// not one.

BeamResult _beam({double torsionKnm = 0, TorsionType? type}) => designBeam(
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
      torsionKnm: torsionKnm,
      torsionType: type,
    );

void main() {
  test('no torsion is not a review: the row designs', () {
    final r = _beam();
    expect(r.review, isNull);
    expect(r.sSupport, greaterThan(0));
  });

  test('torsion with no steel designed is a review, not zero links', () {
    // The type is left unnamed on purpose: the torsion engine refuses rather
    // than assuming a type, and that refusal has to reach the row.
    final r = _beam(torsionKnm: 20);
    expect(r.review, isNotNull);
    expect(r.review, contains('torsion'));
    expect(r.review, contains('no torsion steel'));
    // What the old row printed: a spacing of zero and no links, with no word
    // saying it was not a design.
    expect(r.sSupport, 0);
    expect(r.count, 0);
  });
}
