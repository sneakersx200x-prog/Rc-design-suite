import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

void _run(String name, BuildingModel model) {
  final now = convergeColumns(model);
  final g0 = now.design.groups;
  final lambdas = g0.map((g) => g.lambda).toList()..sort();
  final over10 = g0.where((g) => g.lambda > 10).length;
  final over15 = g0.where((g) => g.lambda > 15).length;
  final over50 = g0.where((g) => g.lambda > 50).length;
  final braced = convergeColumns(
    model,
    config: const ColumnsConfig(braced: true, lambdaBraced: 50),
  );
  final byCode = {for (final g in braced.design.groups) g.code: g};
  var moved = 0;
  final examples = <String>[];
  for (final g in g0) {
    final b = byCode[g.code];
    if (b == null) continue;
    if (b.bMm != g.bMm || b.hMm != g.hMm) {
      moved++;
      if (examples.length < 3) {
        examples.add(
          '${g.code} ${g.bMm.toStringAsFixed(0)}x${g.hMm.toStringAsFixed(0)}'
          '->${b.bMm.toStringAsFixed(0)}x${b.hMm.toStringAsFixed(0)}',
        );
      }
    }
  }
  print(
    'SHAPE $name groups=${g0.length} lam ${lambdas.first.toStringAsFixed(1)}..'
    '${lambdas.last.toStringAsFixed(1)} >10=$over10 >15=$over15 >50=$over50 '
    'steelT ${now.design.steelT.toStringAsFixed(2)} -> '
    '${braced.design.steelT.toStringAsFixed(2)} moved=$moved ${examples.join(", ")}',
  );
}

// A harness, not a test: prints, does not assert. Run with
//   dart run tool/column_claims_probe.dart
void main() {
  test('column claims over the shapes', () {
    _run('demo', BuildingModel());
    _run('light 8', BuildingModel(designLoadKnm2: 8));
    _run('heavy 24', BuildingModel(designLoadKnm2: 24));
    _run('3 floors', BuildingModel(floors: 3));
    _run('8 floors', BuildingModel(floors: 8));
    _run(
      'narrow bays',
      BuildingModel(xSpans: const [3, 3, 3], ySpans: const [3, 3]),
    );
    _run(
      'wide bays',
      BuildingModel(xSpans: const [8, 8, 8], ySpans: const [7, 7]),
    );
    _run('tall storeys', BuildingModel(storeyHeightM: 4.5));
  });
}
