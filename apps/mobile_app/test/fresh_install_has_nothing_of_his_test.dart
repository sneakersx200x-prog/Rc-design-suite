import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/his_project.dart';
import 'package:astruct/project_store.dart';

// His building is his data. A build handed out in public must not carry it, so
// a fresh install comes up on an empty project of its own and nothing else.
void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-fresh');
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

  test('a fresh install seeds no project of his', () async {
    await AppState.instance.ensureLoaded();
    final list = await AppState.instance.store.list();
    final names = list.map((p) => p.name).toList();

    expect(
      names,
      isNot(contains(hisProjectName)),
      reason: 'his building must not be seeded: $names',
    );
    expect(names.length, 1, reason: 'one empty project, not a set: $names');

    final only = list.single;
    // Nothing on it says where his workbook is or which build it came from.
    expect(only.sourceBuild, isNull, reason: 'no workbook build stamp');
    expect(only.sourceSha, isNull, reason: 'no workbook sha stamp');
  });

  test('an existing copy of his building survives the update', () async {
    // What is on his phone now: the project the old build seeded.
    final store = AppState.instance.store;
    final his = await store.createWithGeometry(
      name: hisProjectName,
      xSpans: const [4.0, 6.5, 5.25],
      ySpans: const [7.0, 5.5],
      floors: 6,
      storeyHeightM: 3.2,
      designLoadKnm2: 12.853,
    );
    his.setValue('model', 'floors', 6);
    await store.save(his);

    await AppState.instance.ensureLoaded();
    final list = await AppState.instance.store.list();
    final kept = list.firstWhere((p) => p.name == hisProjectName);
    expect(kept.number('model', 'floors', 0), 6);
    expect(kept.numbers('model', 'xSpans', const []), [4.0, 6.5, 5.25]);
  });
}
