import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

// One source for the bar diameter: the project when it holds one, the sheet's
// value when it does not. The design and the schedule both read it, because a
// card that designs at 16 and prints 12 is a page with two numbers on it.

void main() {
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() =>
      BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6]);

  test('no project entry: both read the sheet, 16 bottom and 12 top', () {
    AppState.instance.project = Project(name: 'empty', modules: {});
    expect(beamBottomBarMmFromAppState(), 16);
    expect(beamTopBarMmFromAppState(), 12);
    final d = designBeamLineWithLoads(
      model(),
      model().beamLines.first,
      columnWidthM: 0.5,
      fcu: 30,
      fy: 420,
    )!;
    expect(d.design.asPosMm2, greaterThan(0));
    final set = beamElementSchedules(
      model(),
      model().beamLines.first,
      d,
      nominalMaxAggMm: 20,
    ).first;
    final topRow = set.rows.firstWhere((r) => r.role.contains('top'));
    final bottomRow = set.rows.firstWhere((r) => r.role.contains('bottom'));
    expect(topRow.diameterMm, beamTopBarMmFromAppState());
    expect(bottomRow.diameterMm, beamBottomBarMmFromAppState());
  });

  test('a project that states 16 for the top gets 16 in both places', () {
    final p = Project(name: 'stated', modules: {});
    p.setValue('beam', 'beamTopBarMm', 16);
    p.setValue('beam', 'beamBottomBarMm', 20);
    AppState.instance.project = p;
    expect(beamTopBarMmFromAppState(), 16);
    expect(beamBottomBarMmFromAppState(), 20);
    final m = model();
    final d = designBeamLineWithLoads(
      m,
      m.beamLines.first,
      columnWidthM: 0.5,
      fcu: 30,
      fy: 420,
    )!;
    final set = beamElementSchedules(
      m,
      m.beamLines.first,
      d,
      nominalMaxAggMm: 20,
    ).first;
    final topRow = set.rows.firstWhere((r) => r.role.contains('top'));
    final bottomRow = set.rows.firstWhere((r) => r.role.contains('bottom'));
    expect(topRow.diameterMm, 16);
    expect(bottomRow.diameterMm, 20);
  });
}
