import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

void _run(String label, ColumnsConfig cfg) {
  final c = convergeColumns(BuildingModel(), config: cfg);
  final g = c.design.groups;
  final over10 = g.where((x) => x.lambda > 10).length;
  final over15 = g.where((x) => x.lambda > 15).length;
  final lambdas = g.map((x) => x.lambda).toList()..sort();
  print(
    '$label lim=${cfg.lambdaLimit} lam ${lambdas.first.toStringAsFixed(1)}..'
    '${lambdas.last.toStringAsFixed(1)} >10=$over10 >15=$over15 '
    'steelT=${c.design.steelT.toStringAsFixed(2)} passes=${c.passes.length} '
    'held=${c.heldMm.length}',
  );
}

void main() {
  test('effective length factor sweep on his building', () {
    _run('k=1.2', const ColumnsConfig());
    _run('k=1.6', const ColumnsConfig(effectiveLengthFactor: 1.6));
    _run('k=2.2', const ColumnsConfig(effectiveLengthFactor: 2.2));
    // alpha_b: the app has no field for it; the equivalent moment is built from
    // mx/my directly. Measure the steel at the 4% cap question separately.
    final c = convergeColumns(BuildingModel());
    final atCap = c.design.groups
        .where((g) => g.bMm > 0)
        .map((g) {
          final as = g.steelKg;
          return '${g.code} b=${g.bMm.toStringAsFixed(0)} kg=${as.toStringAsFixed(1)}';
        })
        .take(3)
        .join(', ');
    print('SAMPLE $atCap');
  });
}
