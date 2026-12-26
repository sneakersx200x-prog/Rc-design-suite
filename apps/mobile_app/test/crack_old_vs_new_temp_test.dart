// TEMPORARY. Delete once the difference has been read.
//
// The pile cap's crack width used to be computed as the workbook's C180 to C189:
// the service moment taken as the ultimate one divided by 1.4, no
// (1 - beta1 beta2 (M_cr/M)^2) bracket, and a fixed 0.9 d lever arm. It now goes
// through lib/crack_width.dart. This file prints both on the same cap so the
// size of the change is a number rather than a claim.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/crack_width.dart';
import 'package:astruct/pile_cap_engine.dart';

/// The old formula, copied here on purpose: it is gone from the engine, and the
/// only way to see what it would have said is to keep it somewhere that cannot
/// be mistaken for the live path.
double _oldWk({
  required double ultimateMomentKnm,
  required double asProvidedMm2,
  required double depthMm,
  required double barMm,
  required double thicknessMm,
  required double coverMm,
}) {
  final ms = ultimateMomentKnm / 1.4;
  final a = 1.7 * ms * 1e6 / (200000 * 0.9 * depthMm);
  final acef = 1000 *
      (2.5 * (coverMm + barMm / 2) < (thicknessMm - coverMm) / 3
          ? 2.5 * (coverMm + barMm / 2)
          : (thicknessMm - coverMm) / 3);
  final rhoR = (asProvidedMm2 / 1.0) / acef;
  final sRm = 50 + 0.25 * 0.8 * 0.5 * barMm / rhoR;
  final fs = ms * 1e6 / (asProvidedMm2 * 0.9 * depthMm);
  return 1.7 * sRm * (fs / 200000);
}

void main() {
  test('the old crack width beside the new one, on one cap', () {
    const fcu = 30.0, fy = 400.0;
    const thickness = 1500.0, cover = 75.0, bar = 20.0;
    final input = PileCapInput(
      fcu: fcu,
      fy: fy,
      maxAggregateMm: 20,
      msXKnm: 800,
      crackSection: ExposureSection.first,
      ecMpa: 25000,
    );
    final d = designPileCap(input)!;
    final old = _oldWk(
      ultimateMomentKnm: input.mxKnm,
      asProvidedMm2: d.asProvidedX,
      depthMm: d.flexureDepth,
      barMm: bar,
      thicknessMm: thickness,
      coverMm: cover,
    );
    // ignore: avoid_print
    print('TEMPORARY crack comparison: new wk ${d.wk.toStringAsFixed(4)} mm, '
        'old wk ${old.toStringAsFixed(4)} mm, limit '
        '${d.i.exposureWmaxMm?.toStringAsFixed(2)} mm. '
        'Old line: ${d.crackLine}');
    expect(d.wk.isFinite, isTrue);
  });
}
