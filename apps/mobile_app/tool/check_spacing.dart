import '../lib/aggregate_engine.dart';
import '../lib/cover_inputs.dart' show AggregateType;
import '../lib/aggregate_iso_geometry.dart';
// The spacing rule, the cover table and the audit, in plain Dart.
//
//   dart run tool/check_spacing.dart
//
// Every case prints the number it holds, so a run that silently does nothing is
// visible as a short list rather than a green line.

import '../lib/spacing_check.dart';

var failures = 0;
var checks = 0;

/// The number of checks this file is written to run. A check that silently
/// stops executing - because an edit missed its anchor, because a case was
/// dropped - makes this fail instead of printing a shorter green line.
const int expectedChecks = 71;

void near(String what, double got, double want, [double tol = 1e-6]) {
  checks++;
  if ((got - want).abs() > tol) {
    failures++;
    print('FAIL $what: got $got want $want');
  } else {
    print('  ok $what = $got');
  }
}

void isTrue(String what, bool got) {
  checks++;
  if (!got) {
    failures++;
    print('FAIL $what: got false');
  } else {
    print('  ok $what');
  }
}

void isFalse(String what, bool got) {
  checks++;
  if (got) {
    failures++;
    print('FAIL $what: got true');
  } else {
    print('  ok $what');
  }
}

void main() {
  // ---- the cover table, cell by cell -------------------------------------
  //
  // جدول ٢-٢٨ as the code prints it: exposure 1 to 4, and 25 N/mm2 as the
  // line between the two columns. Every cell is written here by hand, because
  // a mutation of any one of them used to leave this harness green: the engine
  // could return a different cover for a whole exposure class and nothing said
  // so.
  for (final e in [1, 2, 3, 4]) {
    for (final above in [true, false]) {
      final want = switch ((e, above)) {
        (1, _) => 20.0,
        (2, true) => 20.0,
        (2, false) => 25.0,
        (3, true) => 25.0,
        (3, false) => 30.0,
        (_, true) => 35.0,
        (_, false) => 40.0,
      };
      near(
        'cover exposure $e, fcu ${above ? 'above' : 'at or under'} 25',
        codeCover(
          exposure: e,
          fcu: above ? 30 : 25,
          largestBarMm: 0,
        ).tableMm,
        want,
      );
    }
  }
  near(
    'and a bar larger than the table raises the cover',
    codeCover(exposure: 1, fcu: 30, largestBarMm: 25).requiredMm,
    25,
  );

  // ---- the aggregate cap, both concretes ---------------------------------
  //
  // 38 mm reinforced and 25 mm prestressed, from the aggregate clause. A
  // mutation of either number used to pass: the cap was only ever exercised
  // through one of them.
  AggregateCheck capOf({required bool prestressed}) => computeAggregate(
    AggregateInputs(
      nominalMaxMm: 10,
      kind: AggregateType.carbonate,
      member: AggregateMember.beam,
      prestressed: prestressed,
    ),
  ).checks.firstWhere((c) => c.id == 'cap');
  near('the reinforced cap is 38', capOf(prestressed: false).limitMm!, 38);
  near('the prestressed cap is 25', capOf(prestressed: true).limitMm!, 25);
  isTrue(
    'a 40 mm aggregate fails the reinforced cap',
    computeAggregate(
      const AggregateInputs(
        nominalMaxMm: 40,
        kind: AggregateType.carbonate,
        member: AggregateMember.beam,
      ),
    ).checks.firstWhere((c) => c.id == 'cap').state == CheckState.fail,
  );

  print('-- clause 7-3-3-1, single bars: max(phi, 1.5 D)');
  near(
    'phi 16, D 10',
    spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 10).requiredMm,
    16,
  );
  near(
    'phi 16, D 20',
    spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20).requiredMm,
    30,
  );
  isTrue(
    'D 20 governed by the aggregate',
    spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 20,
    ).governing.contains('الركام'),
  );
  isTrue(
    'D 10 governed by the bar',
    spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 10,
    ).governing.contains('السيخ'),
  );

  print('-- a bundle adds D + 15');
  near(
    'bundle phi e 22, D 20',
    spacingRequirement(
      barDiaMm: 16,
      nominalMaxAggMm: 20,
      bundle: true,
      bundleEquivalentMm: 22,
    ).requiredMm,
    35,
  );
  isTrue(
    'bundle without phi e is a review',
    spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20, bundle: true).review,
  );

  print('-- cover, table 4-13');
  near(
    'exposure 1',
    codeCover(exposure: 1, fcu: 30, largestBarMm: 12).requiredMm,
    20,
  );
  near(
    'exposure 2, fcu 25',
    codeCover(exposure: 2, fcu: 25, largestBarMm: 12).requiredMm,
    25,
  );
  near(
    'exposure 3, fcu 30',
    codeCover(exposure: 3, fcu: 30, largestBarMm: 12).requiredMm,
    25,
  );
  near(
    'exposure 4, fcu 20',
    codeCover(exposure: 4, fcu: 20, largestBarMm: 12).requiredMm,
    40,
  );
  near(
    'cover never under the bar',
    codeCover(exposure: 1, fcu: 30, largestBarMm: 25).requiredMm,
    25,
  );

  print('-- the audit: same steel, two aggregate sizes');
  final at20 = spacingAudit(
    widthMm: 300,
    coverMm: 25,
    barDiaMm: 20,
    barsPerRow: 5,
    rows: 1,
    nominalMaxAggMm: 20,
    requiredAreaMm2: 1571,
  );
  final at30 = spacingAudit(
    widthMm: 300,
    coverMm: 25,
    barDiaMm: 20,
    barsPerRow: 5,
    rows: 1,
    nominalMaxAggMm: 30,
    requiredAreaMm2: 1571,
  );
  near('clear spacing', at20.clearMm, 37.5);
  isTrue('D 20 passes (37.5 against 30)', at20.pass);
  isFalse('D 30 fails (37.5 against 45)', at30.pass);
  isTrue('the failing case carries fixes', at30.fixes.isNotEmpty);

  print('-- a beam: one row, bars from the area');
  final beam = beamSpacingAudit(
    widthMm: 250,
    coverMm: 25,
    stirrupMm: 8,
    barDiaMm: 20,
    asMm2: 1885,
    nominalMaxAggMm: 20,
  );
  near('bars for 1885 mm2 at phi 20', barsForArea(1885, 20).toDouble(), 7);
  near('clear in a 250 web', beam.clearMm, 7.333333, 1e-3);
  isFalse('a 250 web with 7 phi 20 does not pour', beam.pass);
  isTrue('and it says what to do', beam.fixes.isNotEmpty);
  for (final f in beam.fixes) {
    print('     fix: ${f.action} -> ${f.valueMm.toStringAsFixed(0)}');
  }

  print('-- a footing mesh: 150 c/c, phi 16');
  final foot = footingSpacingAudit(
    widthMm: 2000,
    coverMm: 50,
    barDiaMm: 16,
    spacingC2cMm: 150,
    bars: 14,
    nominalMaxAggMm: 20,
    asMm2: 2800,
  );
  near('clear = 150 - 16', foot.clearMm, 134);
  isTrue('the mesh pours', foot.pass);

  print('-- the cover is the greatest of its contributors, never their sum');
  final fire = coverGoverns(
    fireMm: 40,
    durabilityMm: 25,
    absoluteMinMm: 0,
    largestBarMm: 20,
  );
  near('fire governs', fire.requiredMm, 40);
  isTrue('and it is named', fire.governing.contains('الحريق'));
  final rust = coverGoverns(
    fireMm: 25,
    durabilityMm: 30,
    absoluteMinMm: 0,
    largestBarMm: 16,
  );
  near('corrosion governs', rust.requiredMm, 30);
  isTrue('and it is named', rust.governing.contains('الغطاء البيئي'));
  final bar = coverGoverns(
    fireMm: 25,
    durabilityMm: 20,
    absoluteMinMm: 0,
    largestBarMm: 32,
  );
  near('the bar governs', bar.requiredMm, 32);
  final noneCover = coverGoverns(
    fireMm: 0,
    durabilityMm: 0,
    absoluteMinMm: 0,
    largestBarMm: 0,
  );
  near('nothing entered', noneCover.requiredMm, 0);

  print('-- the column least dimension is its own check (table 2-28)');
  final c250 = columnDimensionCheck(
    leastMm: 250,
    kind: AggregateType.carbonate,
    fireHours: 2,
  );
  isTrue('250 carbonate passes at 2 h', c250.pass);
  final c250s = columnDimensionCheck(
    leastMm: 250,
    kind: AggregateType.siliceous,
    fireHours: 2,
  );
  isFalse('250 siliceous fails at 2 h (300 required)', c250s.pass);
  near('siliceous requires 300', c250s.requiredMm, 300);
  final c300s = columnDimensionCheck(
    leastMm: 300,
    kind: AggregateType.siliceous,
    fireHours: 2,
  );
  isTrue('300 siliceous passes', c300s.pass);
  final c3h = columnDimensionCheck(
    leastMm: 200,
    kind: AggregateType.carbonate,
    fireHours: 3,
  );
  isTrue('a period with no transcribed row claims nothing', c3h.pass);
  near('and asks for nothing', c3h.requiredMm, 0);

  print('-- the fire table by member');
  isTrue(
    'a footing has no fire table',
    fireEffectOf(
      AggregateType.carbonate,
      AggregateMember.footing,
    ).page.contains('٢-٣-٤-٤'),
  );
  isTrue(
    'a wall is review until 2-29 is read',
    fireEffectOf(AggregateType.carbonate, AggregateMember.wall).state ==
        CheckState.review,
  );

  print('-- the exposure condition and the cover it asks for (table ٢-٢١)');
  near('dry asks 25', ExposureCondition.dry.coverMm, 25);
  near(
    'moderate humidity asks 35',
    ExposureCondition.moderateHumidity.coverMm,
    35,
  );
  isTrue(
    'the app opens on moderate humidity',
    kDefaultExposureCondition.id == ExposureCondition.moderateHumidity.id,
  );
  near('and that default is the 35', kDefaultExposureCondition.coverMm, 35);
  isTrue(
    'only the rows read off the page are listed',
    ExposureCondition.all.length == 2,
  );
  final slabDefault = coverGoverns(
    fireMm: 25,
    durabilityMm: kDefaultExposureCondition.coverMm,
    absoluteMinMm: 20,
    largestBarMm: 16,
  );
  near('a slab: fire 25 against exposure 35', slabDefault.requiredMm, 35);
  isTrue(
    'the exposure governs and is named',
    slabDefault.governing.contains('الغطاء البيئي'),
  );
  isTrue(
    'the exposure cover is confirmed off the page',
    kExposureCoverConfirmed,
  );
  isTrue('and it cites its page', ExposureCondition.page == 'ص.٢-٣٢');
  isTrue(
    'the bond floor is named as the bond floor',
    coverGoverns(
      fireMm: 0,
      durabilityMm: 20,
      absoluteMinMm: 35,
      largestBarMm: 16,
    ).governing.contains('التماسك'),
  );

  print('-- the defaults are named as defaults');
  near('default size', kDefaultNominalMaxMm, 20);
  isTrue('default type is carbonate', kDefaultKind == AggregateType.carbonate);

  print('-- the picture: one scale for the cube and the grain');
  final o = project(const IsoVec(0, 0, 0), scale: 2);
  near('the origin projects to the origin', o.x + o.y, 0);
  final up = project(const IsoVec(0, 0, 1), scale: 2);
  near('z goes up by the scale', up.y, -2);
  final right = project(const IsoVec(1, 0, 0), scale: 2);
  isTrue('x runs right', right.x > 0);
  isTrue('and down', right.y > 0);
  isTrue('a cube has eight corners', cubeCorners(20).length == 8);
  isTrue('and twelve edges', cubeEdges.length == 12);
  near(
    '20 mm beside a 20 mm cube is the full side',
    mmToPx(20, cubeMm: 20, cubePx: 100),
    100,
  );
  near('10 mm is half the side', mmToPx(10, cubeMm: 20, cubePx: 100), 50);
  isTrue(
    'a smaller aggregate shows more grains',
    grainCountFor(10) > grainCountFor(20),
  );
  isTrue('a bigger one shows fewer', grainCountFor(38) < grainCountFor(20));
  isTrue(
    'a crushed grain is more angular than a rounded one',
    grain(sizeMm: 10, at: const IsoVec(0, 0, 0), angular: true).outline.length <
        grain(
          sizeMm: 10,
          at: const IsoVec(0, 0, 0),
          angular: false,
        ).outline.length,
  );
  isTrue(
    'the same seed draws the same grain twice',
    grain(
          sizeMm: 10,
          at: const IsoVec(0, 0, 0),
          angular: true,
          seed: 7,
        ).outline.first.x ==
        grain(
          sizeMm: 10,
          at: const IsoVec(0, 0, 0),
          angular: true,
          seed: 7,
        ).outline.first.x,
  );

  if (checks != expectedChecks) {
    failures++;
    print(
      'FAIL check count: ran $checks, expected $expectedChecks - a case is missing',
    );
  }
  print(
    failures == 0
        ? 'ALL $checks SPACING CHECKS PASS (expected $expectedChecks)'
        : '$failures PROBLEM(S) OVER $checks CHECKS',
  );
}
