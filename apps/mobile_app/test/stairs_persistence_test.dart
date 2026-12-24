// The stair survives the app being closed.
//
// Before this the stair lived in a static and was lost on every reload, which
// is the gap the caps and the combined footings still have. The shape that is
// written and the shape that is read are in one place, and this round-trips
// them through a project file without touching the disk.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/stairs_project.dart';

void main() {
  setUp(() {
    StairsProject.resetShared();
  });

  test('the space and the materials come back after a save and a reopen', () {
    final p = Project(name: 'stair test');
    StairsProject.shared.setSpace(
      const StairSpaceInput(
        openingLengthMm: 4200,
        openingWidthMm: 2800,
        floorHeightMm: 3300,
        unitsPerFloor: 3,
      ),
    );
    StairsProject.shared.setBase(
      const StairInput(fcu: 30, fy: 420, barMm: 12, coverMm: 25),
    );
    StairsProject.shared.writeInto(p);

    // Through the file and back, the way a reopen reads it.
    final reopened = Project.fromJson(p.toJson());
    StairsProject.resetShared();
    AppState.instance.project = reopened;
    AppState.instance.loadStairs();

    expect(StairsProject.shared.space.openingLengthMm, 4200);
    expect(StairsProject.shared.space.openingWidthMm, 2800);
    expect(StairsProject.shared.space.floorHeightMm, 3300);
    expect(StairsProject.shared.space.unitsPerFloor, 3);
    expect(StairsProject.shared.base.fcu, 30);
    expect(StairsProject.shared.base.fy, 420);
    expect(StairsProject.shared.base.coverMm, 25);
    // And the stair it designs is the same stair.
    expect(StairsProject.shared.layout.totalRisers, 20);
  });

  test('a project written before the stair existed opens with no stair', () {
    final p = Project(name: 'old');
    final reopened = Project.fromJson(p.toJson());
    StairsProject.resetShared();
    AppState.instance.project = reopened;
    AppState.instance.loadStairs();
    // The module's own defaults, not something invented from the file. The
    // grade is not among them any more: 25 was the number the stair carried
    // before it read the project's, and a stair that designs on a grade nobody
    // entered is a stair for another building.
    expect(StairsProject.shared.space.openingLengthMm, 3600);
    expect(StairsProject.shared.base.fcu, isNull);
  });

  test('one stair per project: the shared object is the project object', () {
    final a = StairsProject.shared;
    StairsProject.shared.setSpace(const StairSpaceInput(openingLengthMm: 5000));
    expect(a.space.openingLengthMm, 5000);
    expect(StairsProject.shared.layout.fits, isTrue);
  });
}
