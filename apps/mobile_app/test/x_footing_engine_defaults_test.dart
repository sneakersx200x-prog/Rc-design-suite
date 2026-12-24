import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// What the footing engine produces with nothing but its own defaults and a
// column load the app itself would carry. No file, no sample project: three
// columns - interior, edge, corner - on the default configuration.
void main() {
  test('the engine designs three columns from its own defaults', () {
    const config = FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
      fcu: 30,
      fy: 400,
      serviceRatio: 1.44496908375492,
    );
    final design = FootingsDesign(config, const [
      FootingInput(
        code: 'C1 interior',
        type: FootingType.interior,
        puKN: 1500,
        columnBMm: 400,
        columnHMm: 400,
        mxKNm: 30,
        myKNm: 30,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'C2 edge',
        type: FootingType.edge,
        puKN: 1100,
        columnBMm: 400,
        columnHMm: 400,
        mxKNm: 25,
        myKNm: 40,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'C3 corner',
        type: FootingType.corner,
        puKN: 800,
        columnBMm: 400,
        columnHMm: 400,
        mxKNm: 20,
        myKNm: 20,
        dowelCount: 6,
      ),
    ]);
    for (final r in design.results) {
      // ignore: avoid_print
      print(
        '${r.code}: ${r.sizeText} t=${r.thicknessMm.toStringAsFixed(0)} '
        'd=${r.dRequired.toStringAsFixed(0)} '
        'set by ${r.thicknessGoverns} '
        'punch ${r.depthPunchMm.toStringAsFixed(0)} '
        'shear ${r.depthShearMm.toStringAsFixed(0)} '
        'flex ${r.depthFlexureMm.toStringAsFixed(0)} '
        'anch ${r.anchorageMm.toStringAsFixed(0)} '
        'As=${r.asB.toStringAsFixed(0)}/${r.asL.toStringAsFixed(0)} '
        'util=${r.utilisation.toStringAsFixed(3)}',
      );
    }
    expect(design.results.length, 3);
  });
}
