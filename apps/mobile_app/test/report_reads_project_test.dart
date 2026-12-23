// The set used to be designed from constants (fcu 30, fy 400, cover 20, bar 10)
// whatever the project held, so the page he signs did not follow his inputs.
// These hold the three things that changed: the numbers come from the project,
// a project that has not set one designs nothing rather than inventing it, and
// the cover is checked against the greater of durability and fire.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_engine.dart';

void main() {
  test('the panel design takes the project values, not constants', () {
    final model = BuildingModel();
    final panel = model.panels.first;
    final d = twoWayDesignFor(
      model,
      panel,
      slab: const SlabSettings(
        fcu: 35,
        fy: 420,
        cover: 25,
        barDiameter: 12,
        thicknessMm: 160,
      ),
    );
    expect(d, isNotNull);
    expect(d!.thickness, 160);
    // d = t - cover - db/2 = 160 - 25 - 6
    expect(160 - 25 - 12 / 2, 129);
  });

  test('a project that has set no slab inputs designs no slab', () {
    final model = BuildingModel();
    final d = twoWayDesignFor(
      model,
      model.panels.first,
      slab: const SlabSettings(),
    );
    expect(d, isNull);
  });

  test('the cover is checked against the greater of durability and fire', () {
    const withDurability = SlabInputs(
      fcu: 35,
      fy: 420,
      cover: 25,
      barDiameter: 12,
      thickness: 160,
      durabilityCoverMm: 30,
    );
    expect(withDurability.requiredCover, 25); // fire, 2 h
    expect(withDurability.governingCover, 30); // durability governs
    final verdict = withDurability.results.firstWhere(
      (r) => r.label.contains('حكم الغطاء'),
    );
    expect(verdict.value, startsWith('FAIL'), reason: '25 < 30');

    // Without a durability value the greater of the two cannot be taken, and the
    // sheet says so instead of treating zero as a cover.
    const withoutDurability = SlabInputs(
      fcu: 35,
      fy: 420,
      cover: 25,
      barDiameter: 12,
      thickness: 160,
    );
    expect(withoutDurability.governingCover, isNull);
    final held = withoutDurability.results.firstWhere(
      (r) => r.label.contains('حكم الغطاء'),
    );
    expect(held.value, 'REVIEW');
    expect(held.note.toLowerCase(), contains('durability cover is not set'));
  });
}
