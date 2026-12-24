import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

import 'app_frame.dart';

late Directory tmp;

Future<void> _openProject() async {
  tmp = await Directory.systemTemp.createTemp('materials');
  AppState.instance.store.dispose();
  AppState.instance.store = ProjectStore(root: tmp);
  AppState.instance.project = await AppState.instance.store.create('m');
}

void main() {
  setUp(() async {
    await _openProject();
  });

  tearDown(() {
    AppState.instance.store.dispose();
  });

  test('no project open: no grades at all, and the reader says demo', () {
    // This used to hand back the app's own 30/400 with demo: true, and a screen
    // that did not read the flag designed a column, a footing and a pile cap for
    // a building nobody had entered. A flag nobody reads is not a disclosure, so
    // the values are absent and both are named.
    //
    // The demo numbers still exist, and they are where they belong: DemoMaterials
    // is read by the slab screen for its own defaults, under a name that says
    // whose they are. They are not a project's grades and this reader does not
    // invent them.
    AppState.instance.project = null;
    final m = materialsFromAppState();
    expect(m.demo, isTrue);
    expect(m.fcu, isNull);
    expect(m.fy, isNull);
    expect(m.unset, <String>['f_cu', 'f_y']);
    expect(m.complete, isFalse);
  });

  test('a project that has set neither: f_cu and f_y are both named', () {
    final m = materialsFromAppState();
    expect(m.demo, isFalse);
    expect(m.fcu, isNull);
    expect(m.fy, isNull);
    expect(m.unset, containsAll(<String>['f_cu', 'f_y']));
    expect(m.complete, isFalse);
  });

  test('f_cu set, f_y not: only f_y is named', () {
    AppState.instance.project!.setValue('slab', 'fcu', 40);
    final m = materialsFromAppState();
    expect(m.fcu, 40);
    expect(m.fy, isNull);
    expect(m.unset, <String>['f_y']);
  });

  test('both set: nothing named, and the project value is what comes back', () {
    AppState.instance.project!.setValue('slab', 'fcu', 35);
    AppState.instance.project!.setValue('slab', 'fy', 420);
    final m = materialsFromAppState();
    expect(m.unset, isEmpty);
    expect(m.complete, isTrue);
    expect(m.fcu, 35);
    expect(m.fy, 420);
  });

  test(
    'a beam is designed on the project f_cu and f_y, not the engine 30/400',
    () {
      final p = AppState.instance.project!;
      // The design load is the loads' own factored result: a project with no
      // loads has none, and a beam with no design load is refused rather than
      // designed on the engine's number.
      enterLoads();
      p.setValue('model', 'xSpans', <double>[5, 5]);
      p.setValue('model', 'ySpans', <double>[6, 6]);
      p.setValue('model', 'floors', 2);
      p.setValue('model', 'storeyHeightM', 3.1);
      p.setValue('model', 'storeyHeights', <double>[3.1, 3.1]);
      p.setValue('model', 'columnSideM', 0.5);
      p.setValue('model', 'beamWidthM', 0.25);
      p.setValue('model', 'slabThicknessM', 0.16);
      p.setValue('slab', 'fcu', 40.0);
      p.setValue('slab', 'fy', 420.0);
      final model = AppState.instance.model;
      final design = designBeamLineWithLoads(model, model.beamLines.first)!;
      expect(design.inputs.fcu, 40.0);
      expect(design.inputs.fy, 420.0);
    },
  );

  test(
    'the haunch is the project value when set, the engine value when not',
    () {
      final p = AppState.instance.project!;
      expect(haunchFromAppState().singleFootingMm, isNull);
      expect(haunchFromAppState().demo, isFalse);
      p.setValue('footings', 'haunchSingle', 450.0);
      expect(haunchFromAppState().singleFootingMm, 450.0);
      expect(haunchFromAppState().combinedFootingMm, isNull);
      p.setValue('footings', 'haunchCombined', 320.0);
      expect(haunchFromAppState().unset, isEmpty);
    },
  );

  test('with no project the haunch is the engine own 400 and 300, and demo says so', () {
    AppState.instance.project = null;
    final h = haunchFromAppState();
    expect(h.demo, isTrue);
    expect(h.singleFootingMm, 400);
    expect(h.combinedFootingMm, 300);
    expect(h.unset, isEmpty);
  });
}
