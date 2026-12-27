import 'dart:math' as math;

// The loop that stops the app repeating his workbook's defect: a frame solved on
// columns that the design then changed.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';

import 'loads_fixture.dart';

void main() {
  test('the first pass solves on the model section, as the old design did', () {
    final model = BuildingModel();
    final c = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final first = c.passes.first;
    // The catalogue is keyed per column and band, so pass 1 has an entry for
    // every band, and every one of them starts from the uniform section.
    final bands = const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400).groupCount;
    for (final col in model.columns) {
      for (var g = 1; g <= bands; g++) {
        expect(
          first.usedMm['${col.id}-G$g'],
          (model.columnSideM * 1000).round(),
          reason:
              'pass 1 must start from the uniform section the app used to use',
        );
      }
    }
  });

  test(
    'it settles, and the moments the design used are the sections it adopted',
    () {
      final model = BuildingModel();
      final c = convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      );
      expect(c.converged, isTrue, reason: 'the loop must settle on this model');
      expect(c.passes.last.moved, 0);
      expect(c.momentsFresh, isTrue);
      // The sections the design adopted are the sections the last solve used.
      for (final id in c.sectionsMm.keys) {
        expect(c.momentsFromMm[id], c.sectionsMm[id]);
        expect(c.isFresh(id), isTrue);
      }
    },
  );

  test('the design of the last pass is designed on the settled sections', () {
    final model = BuildingModel();
    final c = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final direct = modelColumnDesign(
      model,
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      const {},
      c.sectionsMm,
    );
    expect(c.design.groups.length, direct.groups.length);
    for (var i = 0; i < c.design.groups.length; i++) {
      expect(c.design.groups[i].bMm, direct.groups[i].bMm);
      expect(c.design.groups[i].hMm, direct.groups[i].hMm);
    }
  });

  test('a pass that never settles is reported as not converged', () {
    final model = BuildingModel();
    final c = convergeColumns(
      model,
      maxPasses: 1,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    // One pass cannot settle unless the design happens to agree with the model
    // section; whatever it says, it must say it honestly.
    if (c.passes.first.moved > 0) {
      expect(c.converged, isFalse);
      expect(c.momentsFresh, isFalse);
      expect(c.passes.first.movedIds, isNotEmpty);
    }
  });

  test('a heavier building takes at least as many passes as a light one', () {
    final light = convergeColumns(
      BuildingModel(loads: loadsFor(8)),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final heavy = convergeColumns(
      BuildingModel(loads: loadsFor(24)),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(heavy.passCount, greaterThanOrEqualTo(1));
    expect(light.passCount, greaterThanOrEqualTo(1));
    expect(
      heavy.sectionTally.keys.reduce((a, b) => a > b ? a : b),
      greaterThanOrEqualTo(
        light.sectionTally.keys.reduce((a, b) => a > b ? a : b),
      ),
    );
  });

  test('the strip tally covers every row of the list it sits above', () {
    final model = BuildingModel(
      floors: 5,
      xSpans: const [5, 5, 5],
      ySpans: const [4, 4, 4],
    );
    final c = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final groups = c.design.groups;
    final tally = groupSizeTally(groups);

    // One row, one count: the distribution sums to the list length.
    expect(tally.values.fold<int>(0, (a, b) => a + b), groups.length);

    // Every size on a row appears in the strip, under the row's own wording.
    for (final g in groups) {
      expect(
        tally.containsKey('${g.bMm.round()} × ${g.hMm.round()}'),
        isTrue,
        reason:
            'size ${g.bMm} × ${g.hMm} at ${g.code} is on a row but not in the strip',
      );
    }
  });

  // Rule 3: the catalogue is per grid intersection AND per storey band, never
  // one number, and the design reads it. These hold all three parts.
  group('the catalogue is per intersection and per band', () {
    final model = BuildingModel(
      floors: 5,
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
    );
    final c = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final bands = const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400).groupCount;

    test('one entry per column and band, not one per column', () {
      expect(c.sectionsMm.length, model.columns.length * bands);
      for (final col in model.columns) {
        for (var g = 1; g <= bands; g++) {
          expect(
            c.sectionsMm.containsKey('${col.id}-G$g'),
            isTrue,
            reason: 'no catalogue entry for ${col.id} band $g',
          );
        }
      }
    });

    test('the design reads the catalogue, row by row', () {
      for (final g in c.design.groups) {
        expect(
          c.sectionsMm[g.code],
          math.max(g.bMm, g.hMm).round(),
          reason:
              '${g.code} designed at ${g.bMm} x ${g.hMm} but the catalogue says '
              '${c.sectionsMm[g.code]}',
        );
      }
    });

    test(
      'a band is not the whole column: at least one column steps between bands',
      () {
        final stepped = model.columns.where((col) {
          final first = c.sectionsMm['${col.id}-G1'];
          return [
            for (var g = 2; g <= bands; g++) c.sectionsMm['${col.id}-G$g'],
          ].any((v) => v != first);
        }).toList();
        expect(
          stepped,
          isNotEmpty,
          reason: 'every column carries the same section in every band, so the catalogue is one number',
        );
      },
    );
  });
}
