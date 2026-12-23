// Dumps one pile's capacity, layer by layer, so the numbers can be read before
// the screen is built. This is engine output, not a screen.
import 'dart:convert';

import '../lib/geotech_engine.dart';

void main() {
  const hole = Borehole(
    id: 'BH-1',
    xM: 0,
    yM: 0,
    gwtDepthM: 4,
    groundLevelM: 12.5,
    layers: [
      SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
      SoilLayer(
        fromM: 1.5,
        toM: 6,
        kind: SoilKind.clay,
        sptN: 6,
        cuKpa: 75,
        gammaKnm3: 18,
      ),
      SoilLayer(
        fromM: 6,
        toM: 12,
        kind: SoilKind.sand,
        sptN: 18,
        phiDeg: 32,
        gammaKnm3: 19,
      ),
      SoilLayer(
        fromM: 12,
        toM: 20,
        kind: SoilKind.sand,
        sptN: 24,
        phiDeg: 34,
        gammaKnm3: 20,
      ),
    ],
  );

  final r = pileCapacity(
    PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 15,
      layers: hole.layers,
      gwtDepthM: hole.gwtDepthM,
    ),
  );

  // The same hole with the friction angle of the lower sand missing: the case
  // the app refuses to pass off as a result.
  final gap = pileCapacity(
    PileInputs(
      type: PileType.boredCastInSitu,
      diameterMm: 600,
      lengthM: 15,
      layers: [
        for (final l in hole.layers)
          if (l.fromM == 12)
            SoilLayer(
              fromM: l.fromM,
              toM: l.toM,
              kind: l.kind,
              sptN: l.sptN,
              gammaKnm3: l.gammaKnm3,
            )
          else
            l,
      ],
      gwtDepthM: hole.gwtDepthM,
    ),
  );

  final out = {
    'hole': hole.id,
    'groundLevel': hole.groundLevelM,
    'gwt': hole.gwtDepthM,
    'type': r.info.labelAr,
    'diameterMm': r.diameterMm,
    'lengthM': r.lengthM,
    'layers': [
      for (final s in r.layers)
        {
          'fromM': s.fromM,
          'toM': s.toM,
          'fromLevel': hole.levelOf(s.fromM),
          'toLevel': hole.levelOf(s.toM),
          'kind': s.kind.labelAr,
          'spt': hole.layerAt(s.fromM)?.sptN ?? 0,
          'unitSkinKpa': s.unitSkinKpa,
          'areaM2': s.areaM2,
          'capacityKN': s.capacityKN,
        },
    ],
    'baseAreaM2': r.baseAreaM2,
    'perimeterM': r.perimeterM,
    'baseUnitKpa': r.baseUnitKpa,
    'baseKN': r.baseKN,
    'skinKN': r.skinKN,
    'ultimateKN': r.ultimateKN,
    'allowableKN': r.allowableKN,
    'safetyFactor': r.safetyFactor,
    'review': r.review,
    'notes': r.notes,
    'gapSkinKN': gap.skinKN,
    'gapAllowableKN': gap.allowableKN,
    'gapReview': gap.review,
    'gapNote': gap.notes.firstWhere(
      (n) => n.contains('مفيش φ'),
      orElse: () => '',
    ),
    'basis': kPileBasis,
  };
  print(jsonEncode(out));
}
