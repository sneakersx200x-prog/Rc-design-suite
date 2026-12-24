import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/design/project_model.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

// A screen designs the project's building. Seven storeys at 3.5 m is seven
// storeys at 3.5 m on every screen that computes, not five at 3.1 m.

void project({
  int floors = 7,
  double height = 3.5,
  List<double> xSpans = const [6],
  List<double> ySpans = const [5, 5],
}) {
  final p = Project(name: 'مشروع');
  p.setValue('model', 'xSpans', xSpans);
  p.setValue('model', 'ySpans', ySpans);
  p.setValue('model', 'floors', floors);
  p.setValue('model', 'storeyHeightM', height);
  p.setValue('model', 'storeyHeights', List<double>.filled(floors, height));
  p.setValue('model', 'columnSideM', 0.40);
  p.setValue('model', 'beamWidthM', 0.20);
  p.setValue('model', 'slabThicknessM', 0.16);
  // No design load is stored any more: it is the loads' own factored result,
  // and a project that holds both is two answers to one question.
  // The grades the schedule designs from: without them the page prints no steel
  // at all, which is the point of the guard the schedule carries.
  p.setValue('slab', 'fcu', 30.0);
  p.setValue('slab', 'fy', 400.0);
  // And the loads: the schedule prints no steel without a design load, and this
  // project's design load is the loads' own result now.
  putHisLoads(p);
  AppState.instance.project = p;
}

void main() {
  tearDown(() => AppState.instance.project = null);

  test('the screen model is the project building: seven storeys at 3.5 m', () {
    project();
    final m = projectModelForScreen();
    expect(m.floors, 7);
    expect(m.storeyHeightM, 3.5);
    expect(m.heightsM.length, 7);
    expect(m.levelOf(7), closeTo(24.5, 1e-9));
    expect(m.xSpans, [6.0]);
    expect(m.ySpans, [5.0, 5.0]);
    expect(m.slabThicknessM, 0.16);
    // The design load is the loads' own factored result, not a number a screen
    // hands in: 00947690 took the parameter off the new-project form for the
    // same reason, and the function no longer takes one at all. What it must be
    // is what his loads produce.
    expect(m.designLoadKnm2, AppState.instance.loadsResult!.ultimate);
    expect(m.columnSideM, 0.40);
  });

  test('a different project is a different building on the same screen', () {
    project(floors: 3, height: 3.0, xSpans: const [4, 4, 4], ySpans: const [6]);
    final m = projectModelForScreen();
    expect(m.floors, 3);
    expect(m.storeyHeightM, 3.0);
    expect(m.xSpans, [4.0, 4.0, 4.0]);
    expect(m.ySpans, [6.0]);
    expect(m.panels.length, 3);
  });

  test('the bar schedule is the project building, not the default one', () {
    project();
    final elements = scheduleElementsForTest();
    final slabs = elements.where((e) => e.kind == 'Slab').toList();
    // 2026-12-24: identical panels are merged into one schedule whose row counts
    // are multiplied by the size of the group, so the schedule has fewer rows
    // than the building has panels. Two numbers, not one: the rows are the
    // distinct panels and the elements are how many the rows stand for. A test
    // that reads only the row count would call a correct merge a lost panel.
    final slabRows = slabs.length;
    final slabElements = slabs.fold<int>(0, (a, e) => a + e.elements);
    expect(slabRows, 1, reason: 'the two panels are the same schedule');
    expect(slabElements, 2, reason: 'and they are still two panels');
    // The guard: the schedules must add up to the building's own panels. If a
    // merge ever drops a group instead of folding it in, this is the line that
    // says so, with the difference.
    expect(
      slabElements,
      2,
      reason:
          'merged schedules account for ${2 - slabElements} panel(s) less '
          'than the building has',
    );
    final beams = elements.where((e) => e.kind == 'Beam').toList();
    expect(beams, isNotEmpty);
    // The default building has three bays by two; a project with two panels
    // cannot produce its six.
    expect(slabs.length, isNot(6));
  });
}
