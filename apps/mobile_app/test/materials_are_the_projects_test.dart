// The grades are the project's, and a project that has none has none.
//
// materialsFromAppState() used to answer 30/400 with demo: true when no project
// was open. A screen that did not read the flag designed a column, a footing and
// a pile cap for a building nobody had entered, and the numbers looked
// plausible. This holds the distribution point itself: no project means no
// grades and the two names, and a project without them means the same.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no project: no grades, and the two names', () {
    AppState.instance.project = null;
    final m = materialsFromAppState();
    expect(m.fcu, isNull);
    expect(m.fy, isNull);
    expect(m.complete, isFalse);
    expect(m.unset, containsAll(<String>['f_cu', 'f_y']));
    expect(m.demo, isTrue);
  });

  test('a project without grades: no grades, whatever else it holds', () async {
    final tmp = await Directory.systemTemp.createTemp('materials');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create(
      'materials',
    );
    final m = materialsFromAppState();
    expect(m.fcu, isNull);
    expect(m.fy, isNull);
    expect(m.demo, isFalse);
    expect(m.unset, containsAll(<String>['f_cu', 'f_y']));
  });

  test('a project with grades: its own, not the app\'s', () async {
    final tmp = await Directory.systemTemp.createTemp('materials');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    final p = await AppState.instance.store.create('materials');
    p.setValue('slab', 'fcu', 35);
    p.setValue('slab', 'fy', 420);
    AppState.instance.project = p;
    final m = materialsFromAppState();
    expect(m.fcu, 35);
    expect(m.fy, 420);
    expect(m.unset, isEmpty);
    expect(m.complete, isTrue);
  });
}
