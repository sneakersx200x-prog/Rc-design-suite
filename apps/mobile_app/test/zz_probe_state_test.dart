@Tags(['diagnostic'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/column_convergence.dart';

void main() {
  test('the ring after a section round trip', () {
    final model = BuildingModel();
    String show(String tag, ColumnConvergence c) {
      final g = c.design.groups.firstWhere((x) => x.code == 'C5-G1');
      return '$tag: ${g.bMm.round()}x${g.hMm.round()} ${g.barCount}Φ${g.barDiaMm} '
          'pd ${g.pdKN.toStringAsFixed(1)} steelMax ${g.steelMaxPct} '
          'asProv ${g.asProvidedMm2?.toStringAsFixed(0)}';
    }
    print(show('pristine', convergeColumns(model)));
    print(show('b=250', convergeColumns(model, overrides: {'C5-G1:b': 250.0})));
    print(show('b=500 after', convergeColumns(model, overrides: {'C5-G1:b': 500.0})));
  });
}
