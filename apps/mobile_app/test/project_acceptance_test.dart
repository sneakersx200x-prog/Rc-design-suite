import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// The acceptance test he was promised: create a project with a name, save,
// close the app, reopen, and find it in the list.

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-accept');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  test('a created project is in the list after a restart', () async {
    await AppState.instance.ensureLoaded();
    final created = await AppState.instance.createProject(
      name: 'عمارة الاختبار',
      xSpans: const [4, 4],
      ySpans: const [5],
      floors: 3,
      storeyHeightM: 3.0,
      designLoadKnm2: 12.0,
    );
    await AppState.instance.flush();
    expect(AppState.instance.projectName, 'عمارة الاختبار');

    // Close: everything in memory goes.
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    await AppState.instance.ensureLoaded();

    final list = await AppState.instance.store.list();
    final names = list.map((p) => p.name).toList();
    expect(
      names,
      contains('عمارة الاختبار'),
      reason: 'the project must be in the list after the close: $names',
    );
    expect(
      AppState.instance.projectName,
      'عمارة الاختبار',
      reason: 'and it must be the project the app opens on',
    );

    // Its geometry is its own, not the previous project's.
    expect(AppState.instance.model.xSpans, [4.0, 4.0]);
    expect(AppState.instance.model.floors, 3);
    expect(created.name, 'عمارة الاختبار');
  });

  test('a second project does not inherit the first one\'s numbers', () async {
    await AppState.instance.ensureLoaded();
    await AppState.instance.createProject(
      name: 'أ',
      xSpans: const [7, 7],
      ySpans: const [6],
      floors: 8,
      storeyHeightM: 3.4,
      designLoadKnm2: 14.0,
    );
    AppState.instance.touch('slab', 'fcu', 35.0);
    await AppState.instance.flush();

    await AppState.instance.createProject(
      name: 'ب',
      xSpans: const [4],
      ySpans: const [5],
      floors: 2,
      storeyHeightM: 3.0,
      designLoadKnm2: 10.0,
    );
    await AppState.instance.flush();

    expect(AppState.instance.model.xSpans, [4.0]);
    expect(AppState.instance.model.floors, 2);
    expect(
      AppState.instance.number('slab', 'fcu', 0),
      0.0,
      reason: 'the first project\'s fcu must not appear in the second',
    );
  });
}
