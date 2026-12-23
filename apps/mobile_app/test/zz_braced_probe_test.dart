import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

void main() {
  test('what the braced flag changes in light 8', () {
    final m = BuildingModel(designLoadKnm2: 8);
    for (final cfg in [
      ('default', const ColumnsConfig()),
      ('braced50', const ColumnsConfig(braced: true, lambdaBraced: 50)),
    ]) {
      final c = convergeColumns(m, config: cfg.$2);
      print(
        '${cfg.$1}: limit=${cfg.$2.lambdaLimit} converged=${c.converged} '
        'passes=${c.passes.length} held=${c.heldMm} cycles=${c.cycles}',
      );
      for (final p in c.passes) {
        final moved = p.movedIds;
        print('  pass ${p.number} moved=${p.moved} $moved');
      }
      for (final g in c.design.groups.where(
        (g) => g.code == 'C5-G2' || g.code == 'C8-G2',
      )) {
        print(
          '  ${g.code} b=${g.bMm.toStringAsFixed(0)} lam=${g.lambda.toStringAsFixed(2)} '
          'kg=${g.steelKg.toStringAsFixed(1)}',
        );
      }
    }
  });
}
