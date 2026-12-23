// The clear-spacing rule, the cover table and the audit, as tests.
//
// Each case holds two numbers a reader can check by hand: the requirement from
// clause 7-3-3-1 and the clear spacing the section actually leaves. The pair
// that matters is the same steel at two aggregate sizes, because that is the
// claim the screen makes.

import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/spacing_check.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('single bars: max(phi, 1.5 x the nominal aggregate)', () {
    expect(
      spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 10).requiredMm,
      16,
    );
    expect(
      spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20).requiredMm,
      30,
    );
    expect(
      spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20).governing,
      contains('الركام'),
    );
    expect(
      spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 10).governing,
      contains('السيخ'),
    );
  });

  test('a bundle adds the aggregate plus 15 mm', () {
    final b = spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 20,
      bundle: true,
      bundleEquivalentMm: 22,
    );
    expect(b.requiredMm, 35);
    expect(b.byBundleMm, 35);
    expect(
      spacingRequirement(
        barDiaMm: 16,
        nominalMaxAggMm: 20,
        bundle: true,
      ).review,
      isTrue,
    );
  });

  test('cover from table 4-13, never under the largest bar', () {
    expect(codeCover(exposure: 1, fcu: 30, largestBarMm: 12).requiredMm, 20);
    expect(codeCover(exposure: 2, fcu: 25, largestBarMm: 12).requiredMm, 25);
    expect(codeCover(exposure: 3, fcu: 30, largestBarMm: 12).requiredMm, 25);
    expect(codeCover(exposure: 4, fcu: 20, largestBarMm: 12).requiredMm, 40);
    final byBar = codeCover(exposure: 1, fcu: 30, largestBarMm: 25);
    expect(byBar.requiredMm, 25);
    expect(byBar.barGoverns, isTrue);
  });

  test('the same steel passes at 20 mm aggregate and fails at 30', () {
    SpacingAudit at(double d) => spacingAudit(
      widthMm: 300,
      coverMm: 25,
      barDiaMm: 20,
      barsPerRow: 5,
      rows: 1,
      nominalMaxAggMm: d,
      requiredAreaMm2: 1571,
    );
    final a20 = at(20);
    final a30 = at(30);
    expect(a20.clearMm, 37.5);
    expect(a30.clearMm, 37.5);
    expect(a20.requirement.requiredMm, 30);
    expect(a30.requirement.requiredMm, 45);
    expect(a20.pass, isTrue);
    expect(a30.pass, isFalse);
    expect(a30.fixes, isNotEmpty);
  });

  test('a beam that cannot pour carries the numbers and the moves', () {
    final beam = beamSpacingAudit(
      widthMm: 250,
      coverMm: 25,
      stirrupMm: 8,
      barDiaMm: 20,
      asMm2: 1885,
      nominalMaxAggMm: 20,
    );
    expect(barsForArea(1885, 20), 7);
    expect(beam.clearMm, closeTo(7.333, 1e-3));
    expect(beam.pass, isFalse);
    expect(beam.line, contains('مش هتتصب'));
    expect(beam.fixes, isNotEmpty);
  });

  test('a footing mesh at 150 c/c pours', () {
    final foot = footingSpacingAudit(
      widthMm: 2000,
      coverMm: 50,
      barDiaMm: 16,
      spacingC2cMm: 150,
      bars: 14,
      nominalMaxAggMm: 20,
      asMm2: 2800,
    );
    expect(foot.clearMm, 134);
    expect(foot.pass, isTrue);
  });
}
