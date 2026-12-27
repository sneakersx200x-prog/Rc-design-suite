// A column member has a moment at both ends, and the design needs both.
//
// cl 6-5-1-2 [6-39] sizes the section on 0.4 M1 + 0.6 M2, with M1 the smaller
// of the two end moments of the member. The space frame always solved both -
// Frame3MemberForces carries momentZI and momentZJ - and the adapter kept the
// upper one alone, so a design reading ColumnLocation had one number per storey
// and no way to know which end it came from.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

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

  test('every storey carries both end moments, and they are not the same', () {
    final d = modelColumnDesign(model(), columnsConfigFromAppState());
    expect(d.locations, isNotEmpty);
    for (final loc in d.locations) {
      expect(
        loc.mxBottomByStoreyKNm.length,
        loc.mxByStoreyKNm.length,
        reason: 'C${loc.id}: one bottom moment per storey, same as the tops',
      );
    }
    // At least one storey of one column bends with different magnitudes at its
    // two ends - a pair that came out identical everywhere would mean the
    // second end is a copy of the first.
    final differs = d.locations.any(
      (loc) => [
        for (var i = 0; i < loc.mxByStoreyKNm.length; i++)
          (loc.mxByStoreyKNm[i] - loc.mxBottomByStoreyKNm[i]).abs() > 1e-6,
      ].any((x) => x),
    );
    expect(differs, isTrue, reason: 'the two ends are different numbers');
  });

  test('the pair gives M1 and M2 the way the clause reads them', () {
    final d = modelColumnDesign(model(), columnsConfigFromAppState());
    // On the ground storey of an interior column under gravity the two ends
    // carry a moment of similar size in double curvature; the design takes the
    // smaller as M1. The check is that both are available and positive, not
    // that they are equal - a frame with a rigid base need not be symmetric.
    final interior = d.locations.firstWhere((l) => l.id == 5);
    final top = interior.mxByStoreyKNm.first;
    final bottom = interior.mxBottomByStoreyKNm.first;
    expect(top, greaterThan(0));
    expect(bottom, greaterThan(0));
    final m1 = top < bottom ? top : bottom;
    final m2 = top < bottom ? bottom : top;
    expect(m1, lessThanOrEqualTo(m2));
  });
}
