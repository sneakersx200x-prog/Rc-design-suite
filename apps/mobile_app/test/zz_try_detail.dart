import 'package:astruct/stair_space.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';

void main() {
  const si = StairSpaceInput();
  final space = StairSpaceSolver.solve(si);
  final det = StairDetailer.detail(
    spaceInput: si,
    base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
    space: space,
  );
  print(
    'ld=${det.ldMm.toStringAsFixed(0)} landing=${det.landingMm.toStringAsFixed(0)} mass=${det.totalMassKg.toStringAsFixed(1)} pass=${det.passes}',
  );
  print(
    'crank: ${det.crank.angleDeg.toStringAsFixed(1)} deg r=${det.crank.bendRadiusMm} proj=${det.crank.bendProjectionMm.toStringAsFixed(1)} need=${det.crank.depthNeededMm} have=${det.crank.depthAvailableMm} fits=${det.crank.fits}',
  );
  for (final f in det.flights) {
    print(
      'flight ${f.index}: risers=${f.risers} span=${f.spanMm.toStringAsFixed(0)} As=${f.design.asRequired.toStringAsFixed(0)} sp=${f.design.spacingMm.toStringAsFixed(0)} worst=${f.isWorst}',
    );
  }
  for (final m in det.marks) {
    print(
      '${m.mark} ${m.role}: phi${m.diameterMm}@${m.spacingMm} n=${m.count} cut=${m.cutLengthMm.toStringAsFixed(0)} area=${m.areaPerMetre.toStringAsFixed(0)} kg=${m.massKg.toStringAsFixed(1)}',
    );
  }
  for (final c in det.checks) {
    print('${c.passes ? "OK  " : "FAIL"} ${c.name}: ${c.detail} [${c.source}]');
  }
}
