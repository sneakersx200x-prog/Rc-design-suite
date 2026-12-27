// The two column grades are the project's, and the module refuses without them.
//
// f_cu and f_y are not the app's to supply: As goes as 1/fy and the section's
// capacity with sqrt(fcu), so a column designed on a grade the project never
// entered is a column for a different building. This file holds both halves:
// with no grade the design is a refusal that names the grade, and with the
// project's grade the number reaches the engine unchanged.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

void main() {
  test('a project with no grade refuses, and names the grade it wants', () {
    const cfg = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, );
    expect(cfg.fcu, isNull);
    expect(cfg.fy, isNull);
    expect(cfg.missing, ['the concrete grade f_cu', 'the steel grade f_y']);
  });

  test('one grade entered still refuses, and names only the other', () {
    expect(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30).missing, ['the steel grade f_y']);
    expect(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fy: 400).missing, ['the concrete grade f_cu']);
  });

  test(
    'a design on a project with no grade is empty, not a design on 30/400',
    () {
      final design = modelColumnDesign(
        BuildingModel(),
        const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 1),
      );
      // [locations] is what the model handed in; [groups] is what the engine
      // computed from it. Nothing computed means nothing to print.
      expect(design.groups, isEmpty);
    },
  );

  test('the project\'s grade is the one the design carries, number for number', () {
    const cfg = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 40, fy: 500);
    final design = modelColumnDesign(BuildingModel(), cfg);
    expect(design.config.fcu, 40);
    expect(design.config.fy, 500);
    expect(design.groups, isNotEmpty);
    for (final g in design.groups) {
      // P = k1 fcu (A - As) + k2 fy As, with the project's 40 and 500. A design
      // still on the app's old 30/400 would close on a different number here.
      final area = g.bMm * g.hMm;
      final expected =
          (cfg.k1 * 40 * (area - g.asProvidedMm2) +
              cfg.k2 * 500 * g.asProvidedMm2) /
          1000;
      expect(
        g.pCapKN,
        closeTo(expected, 1e-6),
        reason: '${g.code}: the axial capacity is not on the project\'s grade',
      );
    }
  });

  test('two different grades give two different designs', () {
    final a = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final b = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 40, fy: 500),
    );
    final aSteel = a.groups.fold<double>(0, (s, g) => s + g.asProvidedMm2);
    final bSteel = b.groups.fold<double>(0, (s, g) => s + g.asProvidedMm2);
    expect(aSteel, isNot(closeTo(bSteel, 1e-9)));
  });
}
