// The foundation recommendation and the pile arithmetic.
//
// These hold the decision procedure and the hand values; none of them is a code
// clause, because ECP 203 has none for soil or piles. Each case names the input
// that decides it.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

const _layers = [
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
];

const _borehole = Borehole(
  id: 'BH-1',
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  layers: _layers,
);

void main() {
  test('a good site gets isolated footings, with the area stated', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_borehole],
        foundingDepthM: 2.0,
        allowableBearingKpa: 200,
        totalServiceLoadKN: 20000,
        planAreaM2: 600,
        columnSpacingM: 5,
        columnCount: 12,
      ),
    )!;
    expect(r.kind, FoundationKind.isolated);
    expect(r.requiredAreaM2, closeTo(100, 1e-9));
    expect(r.areaFraction, closeTo(100 / 600, 1e-9));
    expect(r.reasons, isNotEmpty);
    expect(r.caveat, contains('٢٠٢'));
  });

  test('a soft clay layer under the founding level sends it to piles', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [
          Borehole(
            id: 'BH-1',
            xM: 0,
            yM: 0,
            gwtDepthM: 4,
            layers: [
              const SoilLayer(fromM: 0, toM: 2, kind: SoilKind.sand, sptN: 12),
              const SoilLayer(
                fromM: 2,
                toM: 8,
                kind: SoilKind.clay,
                cuKpa: 15,
                gammaKnm3: 17,
              ),
            ],
          ),
        ],
        foundingDepthM: 2.0,
        allowableBearingKpa: 150,
        totalServiceLoadKN: 20000,
        planAreaM2: 600,
        columnSpacingM: 5,
        columnCount: 12,
      ),
    )!;
    expect(r.kind, FoundationKind.piles);
    expect(r.reasons.any((x) => x.text.contains('15')), isTrue);
  });

  test('an allowable pressure under 100 kPa sends it to piles', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_borehole],
        foundingDepthM: 2.0,
        allowableBearingKpa: 80,
        totalServiceLoadKN: 20000,
        planAreaM2: 600,
        columnCount: 12,
        columnSpacingM: 5,
      ),
    )!;
    expect(r.kind, FoundationKind.piles);
  });

  test('footings that do not fit become a raft', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [_borehole],
        foundingDepthM: 2.0,
        allowableBearingKpa: 120,
        totalServiceLoadKN: 40000,
        planAreaM2: 500,
        columnCount: 12,
        columnSpacingM: 5,
      ),
    )!;
    expect(r.kind, FoundationKind.raft);
    expect(r.areaFraction, greaterThan(0.5));
  });

  test('rock at the founding level carries isolated footings', () {
    final r = recommendFoundation(
      const FoundationInputs(
        boreholes: [
          Borehole(
            id: 'BH-2',
            xM: 0,
            yM: 0,
            gwtDepthM: 9,
            layers: const [
              SoilLayer(fromM: 0, toM: 2, kind: SoilKind.sand, sptN: 25),
              SoilLayer(fromM: 2, toM: 9, kind: SoilKind.rock),
            ],
          ),
        ],
        foundingDepthM: 2.0,
        allowableBearingKpa: 500,
        totalServiceLoadKN: 10000,
        planAreaM2: 400,
        columnCount: 8,
        columnSpacingM: 6,
      ),
    )!;
    expect(r.kind, FoundationKind.isolated);
    expect(r.reasons.first.text, contains('الصخر'));
  });

  test(
    'the design pressure comes from the weakest layer, not one flat number',
    () {
      const strong = Borehole(
        id: 'BH-1',
        xM: 0,
        yM: 0,
        gwtDepthM: 4,
        layers: [
          SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
          SoilLayer(
            fromM: 1.5,
            toM: 6,
            kind: SoilKind.clay,
            cuKpa: 120,
            qAllKpa: 250,
          ),
        ],
      );
      const weak = Borehole(
        id: 'BH-2',
        xM: 20,
        yM: 0,
        gwtDepthM: 4,
        layers: [
          SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
          SoilLayer(
            fromM: 1.5,
            toM: 6,
            kind: SoilKind.clay,
            cuKpa: 45,
            qAllKpa: 90,
          ),
        ],
      );
      final b = bearingAtFounding(const [strong, weak], 2.0, flatQAllKpa: 200);
      expect(b.fromLayers, isTrue);
      expect(b.qAllKpa, 90);
      expect(b.boreholeId, 'BH-2');
      expect(b.note, contains('BH-2'));

      final flat = bearingAtFounding([_borehole], 2.0, flatQAllKpa: 200);
      expect(flat.fromLayers, isFalse);
      expect(flat.qAllKpa, 200);
      expect(flat.note, contains('رقم واحد'));
    },
  );

  test('the pile type is part of the capacity', () {
    const layers = [
      SoilLayer(fromM: 0, toM: 12, kind: SoilKind.clay, cuKpa: 75, qAllKpa: 90),
    ];
    final bored = pileCapacity(
      const PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 500,
        lengthM: 12,
        layers: layers,
        gwtDepthM: 4,
      ),
    );
    final under = pileCapacity(
      const PileInputs(
        type: PileType.underReamed,
        diameterMm: 500,
        lengthM: 12,
        layers: layers,
        gwtDepthM: 4,
      ),
    );
    expect(under.allowableKN, isNot(bored.allowableKN));
    expect(pileTypes[PileType.underReamed]!.bulb, isTrue);
    expect(under.notes.any((n) => n.contains('قاعدة موسّعة')), isTrue);
  });

  test('a pile in clay: skin and base against the hand value', () {
    final p = pileCapacity(
      const PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 15,
        layers: const [
          SoilLayer(
            fromM: 0,
            toM: 15,
            kind: SoilKind.clay,
            cuKpa: 75,
            gammaKnm3: 18,
          ),
        ],
        gwtDepthM: 20,
      ),
    );
    final perimeter = math.pi * 0.6;
    final area = math.pi * 0.36 / 4;
    expect(p.perimeterM, closeTo(perimeter, 1e-12));
    expect(p.baseAreaM2, closeTo(area, 1e-12));
    expect(p.layers.first.unitSkinKpa, closeTo(0.45 * 75, 1e-12));
    expect(p.skinKN, closeTo(0.45 * 75 * perimeter * 15, 1e-9));
    expect(p.baseUnitKpa, closeTo(9 * 75, 1e-12));
    expect(p.baseKN, closeTo(9 * 75 * area, 1e-9));
    expect(
      p.ultimateKN,
      closeTo(0.45 * 75 * perimeter * 15 + 9 * 75 * area, 1e-9),
    );
    expect(p.allowableKN, closeTo(p.ultimateKN / 2.5, 1e-9));
  });

  test('a pile in sand uses the effective stress at mid-depth', () {
    final p = pileCapacity(
      const PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 10,
        layers: const [
          SoilLayer(
            fromM: 0,
            toM: 10,
            kind: SoilKind.sand,
            phiDeg: 30,
            gammaKnm3: 18,
          ),
        ],
        gwtDepthM: 100,
      ),
    );
    final fs = 0.70 * 18 * 5.0 * math.tan(22.5 * math.pi / 180);
    expect(p.layers.first.unitSkinKpa, closeTo(fs, 1e-9));
    expect(p.skinKN, closeTo(fs * math.pi * 0.6 * 10, 1e-9));
    expect(p.baseUnitKpa, closeTo(30 * 18 * 10.0, 1e-9));
  });

  test('below the water table the stress is buoyant', () {
    final p = pileCapacity(
      const PileInputs(
        type: PileType.boredCastInSitu,
        diameterMm: 600,
        lengthM: 10,
        layers: const [
          SoilLayer(
            fromM: 0,
            toM: 10,
            kind: SoilKind.sand,
            phiDeg: 30,
            gammaKnm3: 18,
          ),
        ],
        gwtDepthM: 2,
      ),
    );
    final sigma = 18 * 2 + (18 - 9.81) * 3;
    expect(
      p.layers.first.unitSkinKpa,
      closeTo(0.70 * sigma * math.tan(22.5 * math.pi / 180), 1e-9),
    );
  });

  test('a diameter outside the type range is said out loud', () {
    final p = pileCapacity(
      const PileInputs(
        type: PileType.microPile,
        diameterMm: 600,
        lengthM: 10,
        layers: const [
          SoilLayer(fromM: 0, toM: 10, kind: SoilKind.clay, cuKpa: 50),
        ],
        gwtDepthM: 5,
      ),
    );
    expect(p.notes.any((n) => n.contains('خارج المدى')), isTrue);
  });

  test('no founding level, no verdict: the layer is read off the depth', () {
    const soil = [
      Borehole(
        id: 'BH-1',
        xM: 0,
        yM: 0,
        gwtDepthM: 4,
        layers: [
          SoilLayer(fromM: 0, toM: 6, kind: SoilKind.clay, cuKpa: 80),
          SoilLayer(fromM: 6, toM: 15, kind: SoilKind.sand, phiDeg: 32),
        ],
      ),
    ];
    FoundationRecommendation? at(double depth) => recommendFoundation(
      FoundationInputs(
        boreholes: soil,
        foundingDepthM: depth,
        allowableBearingKpa: 200,
      ),
    );
    // 2 m sits in the clay, 8 m in the sand: the depth decides the verdict,
    // which is why it cannot be supplied by the code.
    expect(at(0), isNull);
    expect(at(-1), isNull);
    expect(at(2), isNotNull);
    // And the depth chooses the layer the verdict stands on.
    expect(at(2)!.bearingLayer!.kind, SoilKind.clay);
    expect(at(8)!.bearingLayer!.kind, SoilKind.sand);
  });
}
