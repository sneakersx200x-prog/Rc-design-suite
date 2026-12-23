import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/cover_inputs.dart';

// The fire check is one requirement, not the whole cover rule. These hold the
// five things his second read added: the durability cover as a second
// requirement, the slab thickness by period, the mesh rule, the beam width
// bands with no interpolation, and prestressed members keeping out of the
// reinforced rows.

void main() {
  const base = CoverInputs();

  test('durability is unset by default and claims no verdict', () {
    expect(base.column.durabilitySet, isFalse);
    expect(base.durabilityLine(base.column), contains('not set'));
    expect(base.durabilityLine(base.column), contains('no durability verdict'));
  });

  test('the greater of fire and durability governs', () {
    // Two hours asks 40 mm at a column; a chloride exposure asks more, so the
    // durability value governs and the line says so.
    final c = base.withDurability(ExposureClass.chlorides, 45);
    final f = c.column;
    expect(f.fireMinimumMm, 40);
    expect(f.governingCoverMm, 45);
    expect(f.durabilityGoverns, isTrue);
    expect(c.durabilityLine(f), contains('durability governs at 45'));
    // And where fire is the greater, fire governs.
    final d = base.withDurability(ExposureClass.carbonation, 20);
    expect(d.column.governingCoverMm, 40);
    expect(d.column.durabilityGoverns, isFalse);
    expect(d.durabilityLine(d.column), contains('fire governs at 40'));
  });

  test('the column fire cover follows the period', () {
    expect(base.withFireHours(2).column.fireMinimumMm, 40);
    expect(base.withFireHours(3).column.fireMinimumMm, 45);
    expect(base.withFireHours(4).column.fireMinimumMm, 50);
    // A period with no transcribed row claims nothing rather than borrowing.
    expect(base.withFireHours(1).column.fireMinimumMm, 0);
    expect(
      base.withFireHours(1).verdictLine(base.withFireHours(1).column),
      contains('no fire verdict'),
    );
  });

  test('the slab thickness is not one value', () {
    expect(base.withFireHours(1).slabMinimumThicknessMm, 100);
    expect(base.withFireHours(1.5).slabMinimumThicknessMm, 100);
    expect(base.withFireHours(2).slabMinimumThicknessMm, 100);
    expect(base.withFireHours(3).slabMinimumThicknessMm, 150);
    expect(base.withFireHours(4).slabMinimumThicknessMm, 150);
    // A 140 mm slab is fine at two hours and short at three.
    expect(base.withFireHours(2).slabThicknessOk, isTrue);
    expect(base.withFireHours(3).slabThicknessOk, isFalse);
  });

  test('the mesh rule is carried where the cover is over 40 mm', () {
    // At two hours the column cover is exactly 40, so the note is not triggered.
    expect(
      base.withFireHours(2).meshRuleLine(base.withFireHours(2).column),
      isNull,
    );
    // At three hours the cover is 45 and the note applies.
    final c3 = base.withFireHours(3);
    final line = c3.meshRuleLine(c3.column);
    expect(line, isNotNull);
    expect(line, contains('mesh 20 mm from the face'));
    // His column cover of 25 is under the limit at every period.
    // And with a durability value over 40 the note applies whatever the period.
    final cd = base.withDurability(ExposureClass.chlorides, 45);
    expect(cd.meshRuleLine(cd.column), isNotNull);
  });

  test('a beam below the first width band has no two-hour row', () {
    // جدول ٢-٢٦: 150 mm sits in the 120 row, whose 2 h cell is a dash. No
    // interpolation, and a dash is a fail, not a pass.
    final b = base.withGeometry(beamWidthMm: 150);
    expect(b.beamBandMm, 120);
    expect(b.beamTwoHourImpossible, isTrue);
    expect(b.beam.fireMinimumMm, 0);
    expect(b.beam.fireValueTranscribed, isFalse);
    expect(b.verdictLine(b.beam), contains('no fire verdict'));
    expect(b.verdictLine(b.beam), contains('dash'));
    // At 180 continuous the row exists again.
    final ok = base.withGeometry(beamWidthMm: 180);
    expect(ok.beamTwoHourImpossible, isFalse);
    expect(ok.beam.fireMinimumMm, 30);
  });

  test('a prestressed member cannot use the reinforced rows', () {
    final p = CoverInputs(prestressed: true);
    final line = p.verdictLine(p.beam);
    expect(line, contains('prestressed'));
    expect(line, contains('no fire verdict'));
    expect(p.fireVerdictAvailable, isFalse);
  });

  test('fire-protective paint is recorded, never counted', () {
    final p = CoverInputs(fireProtectivePaint: true);
    expect(p.paintNote, contains('subject to tests'));
    expect(
      p.column.effectiveCoverMm,
      base.column.effectiveCoverMm,
      reason: 'paint must not change the cover the check uses',
    );
    expect(p.column.fireMinimumMm, base.column.fireMinimumMm);
  });

  test('the measurement point is cited from the code sentence', () {
    expect(
      base.coverMeasurementPoint,
      contains('الغطاء الخرساني خارج الكانات'),
    );
  });
}
