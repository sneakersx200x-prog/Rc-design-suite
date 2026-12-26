// The aggregate limits, against the print's own numbers.
//
// Every expected value here is arithmetic on a clause the app quotes: the cap
// 38/25 mm and the fractions 1/5, 1/3 and 3/4 from the aggregate clause
// (ص.٢-٣), and «مرة ونصف» from clause 7-3-3-1 (ص.٧-٦). The engine prints the
// page it came from; these tests hold the arithmetic, not the page.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/cover_inputs.dart' show AggregateType;

void main() {
  test(
    'a 20 mm aggregate in a 250 mm beam with 45 mm clear spacing passes',
    () {
      final r = computeAggregate(
        const AggregateInputs(
          nominalMaxMm: 20,
          kind: AggregateType.carbonate,
          member: AggregateMember.beam,
          smallestFormworkMm: 250,
          clearSpacingMm: 45,
          largestBarMm: 16,
        ),
      );
      expect(r.state, CheckState.pass);
      expect(r.failures, isEmpty);
      expect(r.checks.firstWhere((c) => c.id == 'formwork').limitMm, 50);
      expect(
        r.checks.firstWhere((c) => c.id == 'clear').limitMm,
        closeTo(33.7, 1e-9),
      );
      expect(r.checks.firstWhere((c) => c.id == 'spacing').limitMm, 30);
      expect(r.governingLimitMm, closeTo(33.7, 1e-9));
    },
  );

  test('25 mm aggregate with 30 mm clear spacing fails twice', () {
    final r = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 25,
        kind: AggregateType.carbonate,
        member: AggregateMember.beam,
        smallestFormworkMm: 250,
        clearSpacingMm: 30,
        largestBarMm: 16,
      ),
    );
    expect(r.state, CheckState.fail);
    expect(r.failures.map((c) => c.id).toList(), ['clear', 'spacing']);
    // 3/4 of 30 = 22.5, rounded down to 22.5; the required spacing is
    // 1.5 x 25 = 37.5, rounded up.
    expect(r.checks.firstWhere((c) => c.id == 'clear').limitMm, 22.5);
    expect(r.checks.firstWhere((c) => c.id == 'spacing').limitMm, 37.5);
  });

  test('the cap is 25 mm for prestressed and 38 mm for reinforced', () {
    const reinforced = AggregateInputs(
      nominalMaxMm: 38,
      kind: AggregateType.carbonate,
      member: AggregateMember.beam,
      smallestFormworkMm: 400,
      clearSpacingMm: 80,
      largestBarMm: 16,
    );
    expect(
      computeAggregate(reinforced).checks
          .firstWhere((c) => c.id == 'cap')
          .state,
      CheckState.pass,
    );
    final prestressed = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 30,
        kind: AggregateType.siliceous,
        member: AggregateMember.beam,
        prestressed: true,
        smallestFormworkMm: 400,
        clearSpacingMm: 80,
        largestBarMm: 12,
      ),
    );
    expect(
      prestressed.checks.firstWhere((c) => c.id == 'cap').state,
      CheckState.fail,
    );
    expect(prestressed.checks.firstWhere((c) => c.id == 'cap').limitMm, 25);
  });

  test('a 100 mm slab allows 33.3 mm, so 38 mm fails the slab rule alone', () {
    final r = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 38,
        kind: AggregateType.carbonate,
        member: AggregateMember.slab,
        smallestFormworkMm: 1000,
        slabThicknessMm: 100,
        clearSpacingMm: 200,
        largestBarMm: 12,
      ),
    );
    expect(r.checks.firstWhere((c) => c.id == 'cap').state, CheckState.pass);
    expect(r.checks.firstWhere((c) => c.id == 'slab').state, CheckState.fail);
    expect(
      r.checks.firstWhere((c) => c.id == 'slab').limitMm,
      closeTo(33.3, 1e-9),
    );
  });

  test('a missing input is a review, never a pass', () {
    final r = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 20,
        kind: AggregateType.carbonate,
        member: AggregateMember.column,
      ),
    );
    expect(r.state, CheckState.review);
    expect(r.checks.where((c) => c.state == CheckState.review).length, 3);
  });

  test('a bundle is left as review rather than given the single-bar rule', () {
    final r = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 20,
        kind: AggregateType.carbonate,
        member: AggregateMember.beam,
        smallestFormworkMm: 250,
        clearSpacingMm: 45,
        largestBarMm: 16,
        bundle: true,
      ),
    );
    expect(
      r.checks.firstWhere((c) => c.id == 'spacing').state,
      CheckState.review,
    );
    expect(r.state, CheckState.review);
  });

  test('the type moves the fire table only where the table separates it', () {
    expect(
      fireEffectOf(AggregateType.siliceous, AggregateMember.slab).state,
      CheckState.review,
    );
    expect(
      fireEffectOf(AggregateType.carbonate, AggregateMember.slab).state,
      CheckState.pass,
    );
    expect(
      fireEffectOf(AggregateType.mediumWeight, AggregateMember.slab).state,
      CheckState.pass,
    );
    expect(
      fireEffectOf(
        AggregateType.siliceous,
        AggregateMember.beam,
      ).variesWithAggregate,
      isFalse,
    );
    expect(
      fireEffectOf(
        AggregateType.siliceous,
        AggregateMember.column,
      ).columnMinLeastDimensionMm,
      300,
    );
    expect(
      fireEffectOf(
        AggregateType.carbonate,
        AggregateMember.column,
      ).columnMinLeastDimensionMm,
      250,
    );
    expect(
      fireEffectOf(
        AggregateType.siliceous,
        AggregateMember.footing,
      ).variesWithAggregate,
      isFalse,
    );
  });

  test(
    'the spacing is the larger of the bar and 1.5 x the nominal aggregate',
    () {
      final small = spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 10);
      final large = spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20);
      expect(small.requiredMm, 16);
      expect(large.requiredMm, 30);
      expect(small.requiredMm, isNot(large.requiredMm));
      expect(large.governing, contains('الركام'));
      expect(small.governing, contains('السيخ'));
    },
  );

  test('a bundle adds the aggregate plus 15 mm as a third term', () {
    final b = spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 20,
      bundle: true,
      bundleEquivalentMm: 22,
    );
    expect(b.requiredMm, 35);
    expect(b.byBundleMm, 35);
    // Without the equivalent diameter the bundle is a review, not a verdict.
    final unknown = spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 20,
      bundle: true,
    );
    expect(unknown.review, isTrue);
  });

  test('the cover comes from table 4-13 and never falls under the bar', () {
    expect(codeCover(exposure: 1, fcu: 30, largestBarMm: 12).requiredMm, 20);
    expect(codeCover(exposure: 2, fcu: 25, largestBarMm: 12).requiredMm, 25);
    expect(codeCover(exposure: 3, fcu: 30, largestBarMm: 12).requiredMm, 25);
    expect(codeCover(exposure: 4, fcu: 20, largestBarMm: 12).requiredMm, 40);
    final byBar = codeCover(exposure: 1, fcu: 30, largestBarMm: 25);
    expect(byBar.requiredMm, 25);
    expect(byBar.barGoverns, isTrue);
  });

  test('the same steel fails at 20 mm aggregate and passes at 10', () {
    // The bar is 12, not 20, because the clear spacing has two terms
    // (clause 7-3-3-1: not less than the bar, and not less than 1.5 x the
    // largest size). At a 20 mm bar the bar term alone refuses 16 mm at any
    // aggregate size, so the case could not show what the aggregate does.
    // At 12 mm the section's 25.6 mm sits between the two requirements and the
    // aggregate is the only thing that moves.
    final at20 = spacingAudit(
      widthMm: 250,
      coverMm: 25,
      barDiaMm: 12,
      barsPerRow: 6,
      rows: 1,
      nominalMaxAggMm: 20,
      requiredAreaMm2: 1885,
    );
    final at10 = spacingAudit(
      widthMm: 250,
      coverMm: 25,
      barDiaMm: 12,
      barsPerRow: 6,
      rows: 1,
      nominalMaxAggMm: 10,
      requiredAreaMm2: 1885,
    );
    expect(at20.clearMm, closeTo(25.6, 1e-9));
    expect(at10.clearMm, closeTo(25.6, 1e-9));
    // The aggregate is the governing term in both, so this is its effect.
    expect(at20.requirement.governing, contains('الركام'));
    expect(at10.requirement.governing, contains('الركام'));
    expect(at20.requirement.requiredMm, 30);
    expect(at10.requirement.requiredMm, 15);
    expect(at20.pass, isFalse);
    expect(at10.pass, isTrue);
    expect(at20.fixes, isNotEmpty);
    expect(at20.line, contains('مش هيتصب'));
  });

  test('a section that cannot pour gets a fix with its own arithmetic', () {
    final fixes = spacingFixes(
      requiredSpacingMm: 30,
      widthMm: 250,
      coverMm: 25,
      barDiaMm: 20,
      barCount: 6,
      requiredAreaMm2: 1885,
    );
    expect(fixes, isNotEmpty);
    expect(fixes.first.why, isNotEmpty);
  });

  test('a market name suggests a code type and never replaces the choice', () {
    expect(MarketAggregate.gravel.suggested, AggregateType.siliceous);
    expect(MarketAggregate.crushedStone.suggested, AggregateType.siliceous);
    expect(MarketAggregate.manufactured.suggested, AggregateType.mediumWeight);
    expect(MarketAggregate.crushedStone.labelAr, 'حجر مكسر');
    expect(MarketAggregate.crushedStone.noteAr, contains('كربوناتي'));
  });

  test('the grain bed is deterministic and never exceeds the nominal size', () {
    final a = grainBed(AggregateType.carbonate, nominalMaxMm: 20);
    final b = grainBed(AggregateType.carbonate, nominalMaxMm: 20);
    expect(a.length, 26);
    expect(a.first.xMm, b.first.xMm);
    expect(a.first.rotationDeg, b.first.rotationDeg);
    expect(a.every((g) => g.sizeMm <= 20.0), isTrue);
    expect(grainBedSideMm(nominalMaxMm: 20), 120);
    // A different type is a different picture.
    final rounded = grainBed(AggregateType.siliceous, nominalMaxMm: 20);
    expect(rounded.first.xMm, a.first.xMm);
    expect(
      grainShapeOf(AggregateType.carbonate).angularity,
      greaterThan(grainShapeOf(AggregateType.siliceous).angularity),
    );
  });

  _mediumWeightTests();
}

// Table 2-28 prints three rows and only two are transcribed. The medium-weight
// row used to be given the carbonate number by `kind == siliceous ? 300 : 250`,
// so a man who picked it got a checked-looking design on a number that belongs
// to another row. It is a REVIEW until the page says what its row says.
void _mediumWeightTests() {
  test('medium weight prints its own 250, cell for cell', () {
    final r = computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 20,
        kind: AggregateType.mediumWeight,
        member: AggregateMember.column,
        smallestFormworkMm: 300,
        clearSpacingMm: 60,
        largestBarMm: 16,
      ),
    );
    // p.2-41 prints the medium-weight row identical to the carbonate row:
    // 200, 200, 250, 250, 300, 400. It is the page's own number, not borrowed.
    expect(r.fire.state, CheckState.pass);
    expect(r.fire.columnMinLeastDimensionMm, 250);
    expect(r.fire.text, contains('متوسط الوزن'));
    expect(r.fire.text, contains('مطبوع مطابق'));
  });

  test('the column dimension check judges medium weight at 250', () {
    final c = columnDimensionCheck(
      leastMm: 250,
      kind: AggregateType.mediumWeight,
      fireHours: 2,
    );
    expect(c.requiredMm, 250);
    expect(c.pass, isTrue);
    expect(c.line, contains('ساعة'));
  });

  test('the period is the table\'s own row, not a default', () {
    // p.2-41: carbonate 200, 200, 250, 250, 300, 400 at 0.5, 1, 1.5, 2, 3, 4.
    double req(double h) => columnDimensionCheck(
      leastMm: 1000,
      kind: AggregateType.carbonate,
      fireHours: h,
    ).requiredMm;
    expect(req(0.5), 200);
    expect(req(1), 200);
    expect(req(1.5), 250);
    expect(req(2), 250);
    expect(req(3), 300);
    expect(req(4), 400);
    // A period the table does not print claims nothing.
    expect(req(5), 0);
    expect(
      columnDimensionCheck(
        leastMm: 1000,
        kind: AggregateType.siliceous,
        fireHours: 1.5,
      ).requiredMm,
      250,
    );
  });

  test('carbonate still gets its own 250 and siliceous its 300', () {
    expect(
      columnDimensionCheck(
        leastMm: 250,
        kind: AggregateType.carbonate,
        fireHours: 2,
      ).requiredMm,
      250,
    );
    expect(
      columnDimensionCheck(
        leastMm: 300,
        kind: AggregateType.siliceous,
        fireHours: 2,
      ).requiredMm,
      300,
    );
  });
}
