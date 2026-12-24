import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

Borehole hole(String id, List<List<Object>> layers) => Borehole(
  id: id,
  xM: 0,
  yM: 0,
  gwtDepthM: 4,
  groundLevelM: 12,
  layers: [
    for (final l in layers)
      SoilLayer(
        fromM: l[0] as double,
        toM: l[1] as double,
        kind: l[2] as SoilKind,
        sptN: 0,
        cuKpa: 0,
        phiDeg: 0,
        gammaKnm3: 18,
        qAllKpa: 0,
      ),
  ],
);

void main() {
  test('two holes that disagree at a level say so, naming both', () {
    final notes = layerDisagreementNotes([
      hole('BH-1', [
        [0.0, 6.0, SoilKind.clay],
        [6.0, 15.0, SoilKind.sand],
      ]),
      hole('BH-2', [
        [0.0, 5.0, SoilKind.clay],
        [5.0, 15.0, SoilKind.sand],
      ]),
    ]);
    expect(notes, isNotEmpty);
    expect(notes.first, contains('BH-1'));
    expect(notes.first, contains('BH-2'));
  });

  test('holes that agree say nothing', () {
    final notes = layerDisagreementNotes([
      hole('BH-1', [
        [0.0, 6.0, SoilKind.clay],
        [6.0, 15.0, SoilKind.sand],
      ]),
      hole('BH-2', [
        [0.0, 6.0, SoilKind.clay],
        [6.0, 15.0, SoilKind.sand],
      ]),
    ]);
    expect(notes, isEmpty);
  });

  test('one hole says nothing at all', () {
    expect(
      layerDisagreementNotes([
        hole('BH-1', [
          [0.0, 6.0, SoilKind.clay],
        ]),
      ]),
      isEmpty,
    );
  });
}
