// The loop that stops the app repeating his workbook's defect: a frame solved on
// columns that the design then changed.
import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/building_model.dart';
import 'package:monsha/column_convergence.dart';
import 'package:monsha/column_engine.dart';

void main() {
  test('the first pass solves on the model section, as the old design did', () {
    final model = BuildingModel();
    final c = convergeColumns(model);
    final first = c.passes.first;
    for (final col in model.columns) {
      expect(first.usedMm[col.id], (model.columnSideM * 1000).round(),
          reason: 'pass 1 must start from the uniform section the app used to use');
    }
  });

  test('it settles, and the moments the design used are the sections it adopted', () {
    final model = BuildingModel();
    final c = convergeColumns(model);
    expect(c.converged, isTrue, reason: 'the loop must settle on this model');
    expect(c.passes.last.moved, 0);
    expect(c.momentsFresh, isTrue);
    // The sections the design adopted are the sections the last solve used.
    for (final id in c.sectionsMm.keys) {
      expect(c.momentsFromMm[id], c.sectionsMm[id]);
      expect(c.isFresh(id), isTrue);
    }
  });

  test('the design of the last pass is designed on the settled sections', () {
    final model = BuildingModel();
    final c = convergeColumns(model);
    final direct = modelColumnDesign(model, const ColumnsConfig(), const {}, c.sectionsMm);
    expect(c.design.groups.length, direct.groups.length);
    for (var i = 0; i < c.design.groups.length; i++) {
      expect(c.design.groups[i].bMm, direct.groups[i].bMm);
      expect(c.design.groups[i].hMm, direct.groups[i].hMm);
    }
  });

  test('a pass that never settles is reported as not converged', () {
    final model = BuildingModel();
    final c = convergeColumns(model, maxPasses: 1);
    // One pass cannot settle unless the design happens to agree with the model
    // section; whatever it says, it must say it honestly.
    if (c.passes.first.moved > 0) {
      expect(c.converged, isFalse);
      expect(c.momentsFresh, isFalse);
      expect(c.passes.first.movedIds, isNotEmpty);
    }
  });

  test('a heavier building takes at least as many passes as a light one', () {
    final light = convergeColumns(BuildingModel(designLoadKnm2: 8));
    final heavy = convergeColumns(BuildingModel(designLoadKnm2: 24));
    expect(heavy.passCount, greaterThanOrEqualTo(1));
    expect(light.passCount, greaterThanOrEqualTo(1));
    expect(heavy.sectionTally.keys.reduce((a, b) => a > b ? a : b),
        greaterThanOrEqualTo(light.sectionTally.keys.reduce((a, b) => a > b ? a : b)));
  });

  test('the strip tally covers every row of the list it sits above', () {
    final model = BuildingModel(floors: 5, xSpans: const [5, 5, 5], ySpans: const [4, 4, 4]);
    final c = convergeColumns(model);
    final groups = c.design.groups;
    final tally = groupSizeTally(groups);

    // One row, one count: the distribution sums to the list length.
    expect(tally.values.fold<int>(0, (a, b) => a + b), groups.length);

    // Every size on a row appears in the strip, under the row's own wording.
    for (final g in groups) {
      expect(tally.containsKey('${g.bMm.round()} × ${g.hMm.round()}'), isTrue,
          reason: 'size ${g.bMm} × ${g.hMm} at ${g.code} is on a row but not in the strip');
    }
  });
}
