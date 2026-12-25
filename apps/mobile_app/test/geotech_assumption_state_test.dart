import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

// A level that reads no layer is no soil at the level.
//
// The absence of a record is not a record of good ground: a founding level
// below the last layer, or inside a gap between two, used to fall through to
// the automatic recommendation, which read the missing layer as "no weak layer
// here" and answered with a footing type and a capacity. These tests hold the
// line: nothing automatic is published for a level nobody described, and the
// supported case still designs.

Borehole _hole({bool sample = false, double lastToM = 15}) => Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  groundLevelM: 12,
  isSample: sample,
  layers: [
    const SoilLayer(
      fromM: 0,
      toM: 6,
      kind: SoilKind.clay,
      cuKpa: 80,
      gammaKnm3: 18,
    ),
    SoilLayer(
      fromM: 6,
      toM: lastToM,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ],
);

/// Two layers with a gap between 6 and 10.
Borehole _holedWithGap() => Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  groundLevelM: 12,
  layers: const [
    SoilLayer(fromM: 0, toM: 6, kind: SoilKind.clay, cuKpa: 80, gammaKnm3: 18),
    SoilLayer(
      fromM: 10,
      toM: 15,
      kind: SoilKind.sand,
      sptN: 20,
      phiDeg: 32,
      gammaKnm3: 19,
    ),
  ],
);

void main() {
  test('no boreholes: no recommendation at all, and the refusal says so', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [],
        foundingDepthM: 2,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull);
    expect(
      kNoSoilRefusalEn,
      contains('No boreholes are entered on the project'),
    );
    expect(kNoSoilRefusalAr, contains('مفيش جسات على المشروع'));
  });

  test('a level below every recorded layer publishes nothing', () {
    final r = recommendFoundation(
      FoundationInputs(
        boreholes: [_hole()],
        foundingDepthM: 20,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull, reason: 'a level under the last layer read no soil');
  });

  test('a level inside a gap between layers publishes nothing', () {
    final r = recommendFoundation(
      FoundationInputs(
        boreholes: [_holedWithGap()],
        foundingDepthM: 8,
        allowableBearingKpa: 150,
      ),
    );
    expect(r, isNull, reason: 'a gap is not a layer');
  });

  test('the withheld answer says which level and where the layers end', () {
    final en = noLayerAtFoundingRefusal(
      arabic: false,
      foundingDepthM: 20,
      layersEndM: 15,
    );
    final ar = noLayerAtFoundingRefusal(
      arabic: true,
      foundingDepthM: 20,
      layersEndM: 15,
    );
    expect(en, contains('20.00 m'));
    expect(en, contains('15.00 m'));
    expect(en, contains('withheld'));
    expect(en, isNot(contains('no weak layer')));
    expect(ar, contains('20.00'));
    expect(ar, contains('15.00'));
    expect(ar, contains('مش هتطلع'));
  });

  test('a gap says it is a gap, not that the layers end there', () {
    final en = noLayerAtFoundingRefusal(
      arabic: false,
      foundingDepthM: 8,
      layersEndM: 15,
      inGap: true,
    );
    expect(en, contains('8.00 m'));
    expect(en, contains('gap'));
    expect(en, isNot(contains('layers end at 15.00')));
    final ar = noLayerAtFoundingRefusal(
      arabic: true,
      foundingDepthM: 8,
      layersEndM: 15,
      inGap: true,
    );
    expect(ar, contains('فجوة'));
  });

  test('a supported level still designs, and every reason speaks both', () {
    final r = recommendFoundation(
      FoundationInputs(
        boreholes: [_hole()],
        foundingDepthM: 10,
        allowableBearingKpa: 150,
        totalServiceLoadKN: 1200,
        planAreaM2: 60,
      ),
    );
    expect(r, isNotNull, reason: 'a level inside a layer is a supported case');
    expect(r!.bearingLayer, isNotNull);
    expect(r.onAssumption, isFalse);
    expect(r.kind, isNotNull);
    for (final reason in [...r.reasons, ...r.rejected]) {
      expect(
        reason.textEn,
        isNotNull,
        reason: 'reason with no English: ${reason.text}',
      );
      expect(
        reason.sourceEn,
        isNotNull,
        reason: 'source with no English: ${reason.source}',
      );
      expect(reason.textIn(arabic: false), reason.textEn);
      expect(reason.textIn(arabic: true), reason.text);
    }
  });
}
