import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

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
}
