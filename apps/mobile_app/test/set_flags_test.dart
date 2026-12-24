// «Has he set this» is a flag the writing path sets, not a reference test
// against a literal.
//
// `identical(input, const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20))` holds only while the input is the
// canonical const the project opens with. The first copy built at run time -
// the starter numbers rebuilt, or a project grade put on the object - reads as
// «he set this», and the DXF set then draws a cap or a combined footing nobody
// entered, with nothing failing. These tests are the trap, sprung on purpose.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/dxf/dxf_set_sources.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';

void main() {
  setUp(() {
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
  });

  test('a fresh project has neither the cap nor the footing set', () {
    expect(pileCapIsSet(), isFalse);
    expect(combinedFootingIsSet(), isFalse);
  });

  test('the starter numbers built at run time are still not a set cap', () {
    // The same nine-pile cap as the starter, as a new object: the old identity
    // test answered TRUE here, and the set would have drawn it.
    PileCapProject.shared.input = PileCapInput(
      fcu: 30,
      fy: 400,
      pileCount: 9,
      maxAggregateMm: 20,
    );
    // What the old predicate answers for this very object, asserted here so the
    // trap is proved rather than described: the reference test says "he set
    // this" about a cap carrying the starter numbers.
    expect(
      identical(
        PileCapProject.shared.input,
        const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
      ),
      isFalse,
      reason: 'the old test would have called this cap his',
    );
    expect(pileCapIsSet(), isFalse);

    CombinedFootingProject.shared.input = CombinedFootingInput(
      qAllKnm2: 200,
      fcu: 30,
      fy: 400,
      p1Kn: 1500,
    );
    expect(
      identical(
        CombinedFootingProject.shared.input,
        const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      ),
      isFalse,
      reason: 'the old test would have called this footing his',
    );
    expect(combinedFootingIsSet(), isFalse);
  });

  test('a project grade put on the cap does not make it his cap', () {
    // What the next change does: a grade from the project written onto the
    // object without the screen's own edit. The cap is still not his, and the
    // set must not draw it.
    final starter = PileCapProject.shared.input;
    PileCapProject.shared.input = PileCapInput(
      pileCount: starter.pileCount,
      fcu: 40,
      fy: 500,
      maxAggregateMm: 20,
    );
    expect(pileCapIsSet(), isFalse);
  });

  test('the screen\'s own edit is what sets it', () {
    PileCapProject.shared.update(
      PileCapInput(fcu: 30, fy: 400, pileCount: 12, maxAggregateMm: 20),
    );
    expect(pileCapIsSet(), isTrue);

    CombinedFootingProject.shared.update(
      CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400, p1Kn: 2200),
    );
    expect(combinedFootingIsSet(), isTrue);
  });

  test('a project built on a cap of its own is set from the start', () {
    expect(
      PileCapProject(
        input: PileCapInput(fcu: 30, fy: 400, pileCount: 4, maxAggregateMm: 20),
      ).edited,
      isTrue,
    );
    expect(
      CombinedFootingProject(
        input: CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
      ).edited,
      isTrue,
    );
  });
}
