import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';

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

  test('no project open: the demo values, and the reader says demo', () {
    AppState.instance.project = null;
    final m = materialsFromAppState();
    expect(m.demo, isTrue);
    expect(m.fcu, 30);
    expect(m.fy, 400);
    expect(m.unset, isEmpty);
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
    // The steel type is a third value the beam cannot be designed without:
    // cl ٤-٢-١-٢-٤-ج takes a different percentage for mild and for deformed, so
    // a project that has set the grades and not the steel is still incomplete.
    expect(m.unset, <String>['f_y', 'the steel type']);
    expect(m.mildSteel, isNull);
  });

  test(
    'both grades set and the steel not: the steel type is what is named',
    () {
      AppState.instance.project!.setValue('slab', 'fcu', 35);
      AppState.instance.project!.setValue('slab', 'fy', 420);
      final m = materialsFromAppState();
      expect(m.unset, <String>['the steel type']);
      expect(m.complete, isTrue);
      expect(m.fcu, 35);
      expect(m.fy, 420);
      expect(m.mildSteel, isNull);
    },
  );

  test(
    'all three set: nothing named, and the project values are what come back',
    () {
      AppState.instance.project!.setValue('slab', 'fcu', 35);
      AppState.instance.project!.setValue('slab', 'fy', 420);
      AppState.instance.project!.setValue('slab', 'mildSteel', false);
      final m = materialsFromAppState();
      expect(m.unset, isEmpty);
      expect(m.complete, isTrue);
      expect(m.fcu, 35);
      expect(m.fy, 420);
      expect(m.mildSteel, isFalse);
    },
  );

  test(
    'a beam is designed on the project f_cu and f_y, not the engine 30/400',
    () {
      final p = AppState.instance.project!;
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
      final design = designBeamLineWithLoads(
        model,
        model.beamLines.first,
        mildSteel: false,
      );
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
