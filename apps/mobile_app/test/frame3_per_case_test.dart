// The envelope keeps every case, not only the maximum.
//
// A maximum is not a state. Reading the largest top moment and the largest
// bottom moment designs the pair they make, which the building never produces;
// cl 6-5-1-2 [6-39] reads 0.4 M1 + 0.6 M2 off one moment diagram under one
// case. The rows here are the per-case numbers, and the envelope's maxima are
// checked against them so the two can never drift apart.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    loads: AppState.instance.loads,
  );

  test('every case is kept, and the maxima come from them', () {
    final m = model();
    final e = frame3Envelope(m, fcuMpa: 30);
    expect(e.perCase, isNotEmpty);
    expect(e.casesSolved, isNotEmpty);

    // One row per case per column per storey, and nothing repeated.
    final keys = <String>{};
    for (final r in e.perCase) {
      expect(
        keys.add('${r.columnId}|${r.storey}|${r.caseName}'),
        isTrue,
        reason: 'a case/column/storey row appears twice',
      );
    }
    expect(
      e.perCase.length,
      e.casesSolved.length * e.moments.length,
      reason: 'one row for every case at every column and storey',
    );

    // The envelope's maxima are the maxima of these rows, per end.
    for (final em in e.moments) {
      final rows = e.perCase.where(
        (r) => r.columnId == em.columnId && r.storey == em.storey,
      );
      double top = 0, bottom = 0;
      for (final r in rows) {
        if (r.momentXTopKNm > top) top = r.momentXTopKNm;
        if (r.momentXBottomKNm > bottom) bottom = r.momentXBottomKNm;
      }
      expect(em.momentXKNm, closeTo(top, 1e-9));
      expect(em.momentXBottomKNm, closeTo(bottom, 1e-9));
    }
  });

  test('the axial travels with the case, not from another one', () {
    final m = model();
    final e = frame3Envelope(m, fcuMpa: 30);
    // Every row carries a non-zero axial: a column under gravity always carries
    // one, and a zero here would mean the case was solved without its loads.
    expect(e.perCase.every((r) => r.axialKN != 0), isTrue);
    // And two different cases at the same column do not share one axial.
    final first = e.perCase.first;
    final others = e.perCase.where(
      (r) =>
          r.columnId == first.columnId &&
          r.storey == first.storey &&
          r.caseName != first.caseName,
    );
    expect(others, isNotEmpty);
    expect(
      others.any((r) => (r.axialKN - first.axialKN).abs() > 1e-9),
      isTrue,
      reason: 'the axial moves with the case',
    );
  });
}
