import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/case_contract.dart';
import 'package:astruct/wind_case.dart';
import 'package:astruct/wind_engine.dart';
import 'package:astruct/wind_tables.dart';

// The storey forces a space frame needs, against the case's own totals.
//
// windStoreyForcesKN is a second view of the same arithmetic, and the only
// thing that keeps two views honest is a test that ties them: if the forces
// ever stop summing to the case's shear, or their first moment to its
// overturning moment, a building is being sized twice, two different ways.
List<WindStoreyBand> _bands() => const [
  WindStoreyBand(
    index: 0,
    levelM: 15,
    tributaryHeightM: 30,
    widthAcrossWindM: 20,
    depthAlongWindM: 40,
  ),
];

WindInputs _building({double height = 30, double? cs = 1.0}) => WindInputs(
  route: WindRoute.ordinary,
  site: WindSite.cairo,
  terrain: WindTerrain.flat,
  exposure: WindExposure.b,
  heightM: height,
  lengthM: 40,
  widthM: 20,
  direction: WindDirection.onLongFace,
  buildingKind: WindBuildingKind.rectangular,
  openings: WindOpenings.windward,
  csEntered: cs,
  internalHeightM: 15,
);

void main() {
  test('the storey forces are the case\'s own shear and overturning', () {
    final r = windFor(_building());
    final f = windStoreyForcesKN(
      result: r,
      exposure: WindExposure.b,
      bands: _bands(),
    );
    expect(f.refusal, isNull);
    expect(f.forcesKN.length, 1);
    final c = windCases(
      result: r,
      exposure: WindExposure.b,
      bands: _bands(),
    ).single;
    expect(
      f.forcesKN.fold(0.0, (a, b) => a + b),
      closeTo(c.effects[EffectKeys.shearX]!, 1e-6),
      reason: 'the forces sum to the case shear',
    );
    var moment = 0.0;
    for (var i = 0; i < f.forcesKN.length; i++) {
      moment += f.forcesKN[i] * f.levelsM[i];
    }
    expect(
      moment,
      closeTo(c.effects[EffectKeys.momentY]!, 1e-6),
      reason: 'their first moment is the case overturning moment',
    );
  });

  test('the distribution is per level, not a total repeated', () {
    final two = windStoreyForcesKN(
      result: windFor(_building()),
      exposure: WindExposure.b,
      bands: const [
        WindStoreyBand(
          index: 0,
          levelM: 15,
          tributaryHeightM: 15,
          widthAcrossWindM: 20,
          depthAlongWindM: 40,
        ),
        WindStoreyBand(
          index: 1,
          levelM: 30,
          tributaryHeightM: 15,
          widthAcrossWindM: 20,
          depthAlongWindM: 40,
        ),
      ],
    );
    expect(two.forcesKN.length, 2);
    expect(two.forcesKN[1], greaterThan(two.forcesKN[0]));
  });

  test('a wind that did not finish has no forces, and says why', () {
    final f = windStoreyForcesKN(
      result: windFor(const WindInputs()),
      exposure: WindExposure.b,
      bands: _bands(),
    );
    expect(f.forcesKN, isEmpty);
    expect(f.refusal, contains('WIND_SPEED_NOT_SET'));
  });
}
