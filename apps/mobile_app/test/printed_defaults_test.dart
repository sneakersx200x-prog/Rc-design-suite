import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/set_for_app.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_store.dart';

/// Seeding for a test: rows go in one at a time, through the only writer the
/// app has, so a test cannot set up a state the app could not reach.
void seedWalls(List<WallInput> walls) {
  for (final w in walls) {
    saveWallRow(w);
  }
}

// A default is what a screen opens on, not something a page prints as the
// project's. The four demo walls were printed as his walls on the schedule page,
// in the PDF set and in the DXF set; these tests hold the three shut.

void main() {
  tearDown(() => AppState.instance.project = null);

  test('a project with no walls schedules no walls, and does not print the demo rows', () {
    AppState.instance.project = Project(name: 'مشروع');
    final elements = scheduleElementsForTest();
    final walls = elements.where((e) => e.kind == 'Wall').toList();
    expect(walls.length, 1);
    expect(walls.single.code, 'W—0');
    // The demo rows carry W1..W4 and must not reach the page.
    for (final demo in ['W1', 'W2', 'W3', 'W4']) {
      expect(
        elements.any((e) => e.code == demo),
        isFalse,
        reason: '$demo is a demo row, not this project\'s wall',
      );
    }
  });

  test('the walls he typed are the ones scheduled', () {
    AppState.instance.project = Project(name: 'مشروع');
    seedWalls([
      const WallInput(
        id: 'W9',
        x0: 0,
        y0: 6,
        x1: 5,
        y1: 6,
        t: 200,
        length: 5000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 0.6,
        puKn: 800,
        m2Knm: 120,
        m1Knm: 60,
        k: 0.8,
      ),
    ]);
    final elements = scheduleElementsForTest();
    final walls = elements.where((e) => e.kind == 'Wall').toList();
    expect(walls.single.code, 'W9');
  });

  test('the PDF set carries no wall page for a project with no walls', () {
    AppState.instance.project = Project(name: 'مشروع');
    final set = appSet();
    final wallMembers = set.members
        .where((m) => m.title.toLowerCase().startsWith('wall'))
        .toList();
    expect(wallMembers, isEmpty);
  });

  test('the PDF set carries a page for the wall he typed', () {
    AppState.instance.project = Project(name: 'مشروع');
    seedWalls([
      const WallInput(
        id: 'W9',
        x0: 0,
        y0: 6,
        x1: 5,
        y1: 6,
        t: 200,
        length: 5000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 0.6,
        puKn: 800,
        m2Knm: 120,
        m1Knm: 60,
        k: 0.8,
      ),
    ]);
    final set = appSet();
    expect(set.members.any((m) => m.title == 'Walls'), isTrue);
  });
}
