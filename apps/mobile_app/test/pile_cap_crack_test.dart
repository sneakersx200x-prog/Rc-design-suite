import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/crack_width.dart';
import 'package:astruct/pile_cap_engine.dart';

// The pile cap used to compute its own crack width from the workbook's C180 to
// C189: the service moment was the ultimate one divided by 1.4, the strain
// carried no (1 - beta1 beta2 (M_cr/M)^2) bracket, and the limit was a flat
// 0.2 mm whatever the exposure. Dividing by 1.4 is the invented ratio between
// the factored and the service load that the beam path is forbidden to use, and
// a flat 0.2 passes a cap in the fourth section, whose limit is 0.15.
//
// It now goes through the one crack engine, and refuses by name when one of its
// three inputs is missing.

PileCapInput _cap({
  ExposureSection? section,
  double? serviceMoment,
  double? ec,
}) => PileCapInput(
  fcu: 30,
  fy: 400,
  maxAggregateMm: 20,
  crackSection: section,
  msXKnm: serviceMoment,
  ecMpa: ec,
);

void main() {
  test(
    'no service moment: the crack check refuses, it does not divide by 1.4',
    () {
      final d = designPileCap(_cap(section: ExposureSection.first, ec: 25000))!;
      expect(d.crackLine, startsWith('REVIEW'));
      expect(d.crackLine, contains('service moment'));
      expect(d.crackOk, isFalse);
      expect(d.wk, 0);
    },
  );

  test('no exposure section: it refuses rather than taking the mildest', () {
    final d = designPileCap(_cap(serviceMoment: 800, ec: 25000))!;
    expect(d.crackLine, startsWith('REVIEW'));
    expect(d.crackLine, contains('exposure section'));
    expect(d.crackOk, isFalse);
  });

  test('no Ec: it refuses, and does not default to 4400 sqrt(fcu)', () {
    final d = designPileCap(
      _cap(section: ExposureSection.first, serviceMoment: 800),
    )!;
    expect(d.crackLine, startsWith('REVIEW'));
    expect(d.crackLine, contains('Ec'));
  });

  test('with all three it runs, and the limit is the section\'s own', () {
    final d = designPileCap(
      _cap(section: ExposureSection.first, serviceMoment: 800, ec: 25000),
    )!;
    expect(d.crackLine, isNot(startsWith('REVIEW')));
    expect(
      d.crackLine,
      contains('0.30'),
      reason: 'section 1 has a 0.30 mm limit, not the old flat 0.20',
    );
  });

  // Table 4-12 p.4-69 gives 0.30 / 0.20 / 0.15 / 0.10 for sections 1..4. The
  // point of the case is that a stricter section is not held to the looser
  // limit above it, so both of the stricter rows are checked by name.
  test('a third-section cap is held to 0.15, not 0.20', () {
    final d = designPileCap(
      _cap(section: ExposureSection.third, serviceMoment: 800, ec: 25000),
    )!;
    expect(d.crackLine, contains('0.15'));
  });

  test('a fourth-section cap is held to 0.10, not 0.15', () {
    final d = designPileCap(
      _cap(section: ExposureSection.fourth, serviceMoment: 800, ec: 25000),
    )!;
    expect(d.crackLine, contains('0.10'));
  });
}
