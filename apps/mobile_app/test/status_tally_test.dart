import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/widgets.dart';
import 'package:astruct/slab_engine.dart';

// One row, one verdict, and the verdict is the worst thing on it. These are the
// rules the workbook's own status cells are read by, so the app and the sheet
// agree when he puts them side by side.

void main() {
  test('FAIL counts anywhere in the sentence, not only at its start', () {
    expect(statusKindOf('FAIL FIRE: cover 25 < 40 mm'), MStatusKind.fail);
    expect(
      statusKindOf('numerical checks OK; FAIL FIRE: cover 25 < 40 mm'),
      MStatusKind.fail,
    );
    expect(
      statusKindOf('all checks pass but the section FAILS in shear'),
      MStatusKind.fail,
    );
  });

  test('a row carrying REVIEW and FAIL is a FAIL', () {
    expect(
      statusKindOf('REVIEW | numerical checks OK; FAIL FIRE'),
      MStatusKind.fail,
    );
  });

  test('a warning sign with no FAIL is a FAIL', () {
    expect(
      statusKindOf('\u26A0 cover below the requirement'),
      MStatusKind.fail,
    );
    expect(statusKindOf('WARNING: the model is unverified'), MStatusKind.fail);
  });

  test('REVIEW with neither a failure nor a warning is a REVIEW', () {
    expect(
      statusKindOf('REVIEW | column code/model unverified'),
      MStatusKind.review,
    );
  });

  test('a pass that disclaims its model is OPEN, not CLEAN', () {
    expect(
      statusKindOf('numerical checks OK; column code/model unverified'),
      MStatusKind.open,
    );
    expect(
      statusKindOf('PASS, moment assumed from the beam end'),
      MStatusKind.open,
    );
  });

  test('an affirmative pass with nothing held back is CLEAN', () {
    expect(statusKindOf('all checks OK'), MStatusKind.clean);
    expect(statusKindOf('PASS'), MStatusKind.clean);
  });

  slabFire();

  test('empty is not clean: it is counted apart', () {
    expect(statusKindOf(''), MStatusKind.none);
    expect(statusKindOf('   '), MStatusKind.none);
    expect(statusKindOf(''), isNot(MStatusKind.clean));
  });
}

// The slab fire cover is the case that had no verdict: 20 mm adopted against the
// 25 mm the table requires at two hours was computed and printed and read by
// nothing.
void slabFire() {
  test('the slab cover failure reaches a verdict', () {
    // The comparison is now against MAX(durability, fire), as the workbook
    // takes it. With the durability leg set to 25, a 20 mm cover fails against
    // the greater of the two; without it the verdict cannot be given and says
    // REVIEW rather than comparing against the fire value alone.
    const his = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 20,
      barDiameter: 10,
      thickness: 140,
      durabilityCoverMm: 25,
    );
    final rows = his.results;
    final cover = rows.firstWhere((r) => r.label.contains('Cover verdict'));
    expect(cover.value, contains('FAIL'));
    expect(
      statusKindOf(cover.value),
      MStatusKind.fail,
      reason: 'a computed FAIL must be a failure of the element',
    );

    const covered = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 30,
      barDiameter: 10,
      thickness: 140,
      durabilityCoverMm: 25,
    );
    final ok = covered.results.firstWhere(
      (r) => r.label.contains('Cover verdict'),
    );
    expect(statusKindOf(ok.value), isNot(MStatusKind.fail));

    const unknownDurability = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 20,
      barDiameter: 10,
      thickness: 140,
    );
    final held = unknownDurability.results.firstWhere(
      (r) => r.label.contains('Cover verdict'),
    );
    expect(held.value, 'REVIEW');
    expect(held.note.toLowerCase(), contains('durability cover is not set'));
  });
}
