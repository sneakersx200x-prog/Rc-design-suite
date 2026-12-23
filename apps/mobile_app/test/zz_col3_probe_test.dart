import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

void main() {
  test('cap, bars, sections at k=2.2', () {
    final base = convergeColumns(BuildingModel());
    final byCode = {for (final g in base.design.groups) g.code: g};
    var maxRatio = 0.0;
    String maxCode = '';
    var maxBar = 0.0;
    for (final g in base.design.groups) {
      final area = g.bMm * g.hMm;
      final as = g.barCount * 3.141592653589793 * g.barDiaMm * g.barDiaMm / 4;
      final rho = as / area;
      if (rho > maxRatio) {
        maxRatio = rho;
        maxCode = g.code;
      }
      if (g.barDiaMm > maxBar) maxBar = g.barDiaMm;
    }
    print('MAXRHO ${(maxRatio * 100).toStringAsFixed(2)}% on $maxCode cap=4% '
        'maxBar=${maxBar.toStringAsFixed(0)}mm');

    final k22 = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(effectiveLengthFactor: 2.2),
    );
    final by2 = {for (final g in k22.design.groups) g.code: g};
    var moved = 0;
    final ex = <String>[];
    for (final g in base.design.groups) {
      final b = by2[g.code];
      if (b == null) continue;
      if (b.bMm != g.bMm || b.hMm != g.hMm) {
        moved++;
        if (ex.length < 4) {
          ex.add('${g.code} ${g.bMm.toStringAsFixed(0)}->${b.bMm.toStringAsFixed(0)}');
        }
      }
    }
    print('K22 sections moved $moved of ${base.design.groups.length}: ${ex.join(", ")}');
  });
}
