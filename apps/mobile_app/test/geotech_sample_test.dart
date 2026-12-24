// The sample soil is not a site, and nothing designs on it.
//
// The screen opens on a sample profile so it is not blank. That profile used to
// compute: the recommendation, the founding pressure and the pile capacity all
// ran on its 1.5 m of fill, its cu 80 and its phi 32, none of which anybody
// surveyed. A sample that computes is a site that is not his, so the engine
// refuses it, the screen says so in one sentence, the printed page is not
// produced, and the flag clears only when he edits the soil.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

const _sample = Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  isSample: true,
  layers: [
    SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
    SoilLayer(fromM: 1.5, toM: 6, kind: SoilKind.clay, cuKpa: 80, gammaKnm3: 18),
    SoilLayer(
      fromM: 6,
      toM: 15,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ],
);

const _his = Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  layers: [
    SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
    SoilLayer(fromM: 1.5, toM: 6, kind: SoilKind.clay, cuKpa: 80, gammaKnm3: 18),
  ],
);

void main() {
  test('a sample hole says it is a sample, and his own does not', () {
    expect(_sample.isSample, isTrue);
    expect(_his.isSample, isFalse);
    expect(soilIsSample(const [_sample]), isTrue);
    expect(soilIsSample(const [_his]), isFalse);
    expect(soilIsSample(const []), isFalse);
  });

  test('the recommendation refuses on a sample, and gives none', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_sample],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull);
  });

  test('the same soil, edited by him, recommends again', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_his],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNotNull);
    expect(r!.kind, FoundationKind.isolated);
  });

  test('one sample hole among his own still refuses', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_his, _sample],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull);
  });

  test('the flag survives the project\'s own JSON, and a plain hole reads as his',
      () {
    const sample = '[{"id":"BH-1","gwt":4,"isSample":true,"layers":[]}]';
    const plain = '[{"id":"BH-1","gwt":4,"layers":[]}]';
    expect(readBoreholes(sample).holes.single.isSample, isTrue);
    expect(readBoreholes(plain).holes.single.isSample, isFalse);
  });

  test('the refusal sentence names what is wrong and what fixes it', () {
    expect(kSampleSoilRefusalAr, contains('عيّنة'));
    expect(kSampleSoilRefusalAr, contains('مش موقعك'));
  });
}
